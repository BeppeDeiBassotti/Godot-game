extends TestCase
## "Cosa ci fai qui?" (sim/dialogue/trespass_talk.gd): trovato in una stanza o nel
## cortile d'altri, il giocatore risponde, e la risposta decide quanto tempo gli resta.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const P := AgentState.PLAYER_ID
const M := TrespassTalk.Move
const V := RoomRules.Verdict

var ctx: WorldContext
var rng: RandomNumberGenerator


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 12.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(P)


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.voice = null
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	return m


func _room(access: RoomInfo.Access, kind := &"cucina") -> RoomInfo:
	return RoomInfo.create(&"prova", &"casa_ernesto", kind, access, AABB(Vector3.ZERO, Vector3.ONE), &"ernesto", &"casa_ernesto")


func _start(mind: NpcMind, about: Dictionary) -> DialogueSession:
	return DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, rng, {}, null, null, false, about)


func _row(s: DialogueSession, move: M) -> DialogueOption:
	for o in s.options():
		if o.kind == DialogueOption.Kind.TRESPASS and o.move == move:
			return o
	return null


func _left(mind: NpcMind, v: V, room: RoomInfo) -> float:
	return RoomRules.thresholds(v, room, ctx.hour, RoomRules.patience(mind, P))[3] - mind.awareness_of(P).room_watch.hours


func test_only_a_question_opens_the_dialogue() -> void:
	assert_true(TrespassTalk.asks(RoomRules.Event.ASK, V.INTRUDER))
	assert_true(TrespassTalk.asks(RoomRules.Event.ORDER_OUT, V.INTRUDER))
	assert_false(TrespassTalk.asks(RoomRules.Event.REDIRECT, V.OUT_OF_BOUNDS))
	assert_false(TrespassTalk.asks(RoomRules.Event.OFFENSE, V.INTRUDER))
	assert_false(TrespassTalk.asks(RoomRules.Event.ORDER_OUT, V.FORBIDDEN), "nella stanza proibita si grida e basta")


func test_guest_room_offers_all_the_rows() -> void:
	var e := _mind("ernesto")
	var s := _start(e, TrespassTalk.in_room(_room(RoomInfo.Access.GUESTS), V.INTRUDER, false))
	assert_eq(s.last_situation, &"intruso")
	assert_true(CallOut.pending(s))
	assert_eq(s.options().size(), 6)
	var rows := s.options()
	Persuasion.annotate(rows, s, ctx)
	for o in rows:
		assert_eq(o.kind, DialogueOption.Kind.TRESPASS, "finché non risponde non si parla d'altro")
		assert_eq(o.chance >= 0, o.move in [M.EXCUSE, M.STAY], "percentuale solo sulle prove")


func test_private_room_is_stricter() -> void:
	var e := _mind("ernesto")
	e.relationships.erase(P)
	var s := _start(e, TrespassTalk.in_room(_room(RoomInfo.Access.PRIVATE, &"camera"), V.INTRUDER, true))
	assert_eq(s.last_situation, &"stanza_fuori")
	assert_true(_row(s, M.STAY) == null, "in camera un estraneo non chiede di restare")
	assert_true(_row(s, M.SEEK) == null)
	assert_true(_row(s, M.EXCUSE).label.contains("bagno"), "la scusa è adatta alla stanza")


func test_the_answer_decides_the_time_left() -> void:
	var room := _room(RoomInfo.Access.GUESTS)
	var left := {}
	for move: M in [M.SORRY, M.DEFY, M.IGNORE]:
		var e := _mind("ernesto")
		var s := _start(e, TrespassTalk.in_room(room, V.INTRUDER, false))
		s.choose_option(_row(s, move), ctx, rng)
		assert_true(s.over)
		assert_false(CallOut.pending(s))
		assert_eq(e.awareness_of(P).room_watch.stage, RoomRules.Stage.ORDERED as int)
		left[move] = _left(e, V.INTRUDER, room)
	assert_almost(left[M.SORRY], TrespassTalk.GRACE_SORRY, 0.001)
	assert_true(left[M.SORRY] > left[M.DEFY] and left[M.DEFY] > left[M.IGNORE])


func test_who_stays_after_sorry_is_an_intruder() -> void:
	var e := _mind("ernesto")
	var room := _room(RoomInfo.Access.GUESTS)
	var s := _start(e, TrespassTalk.in_room(room, V.INTRUDER, false))
	s.choose_option(_row(s, M.SORRY), ctx, rng)
	var w := e.awareness_of(P).room_watch
	var events: Array = []
	for i in 30:
		var ev := RoomRules.step(e, P, w, V.INTRUDER, room, true, 0.01, 84.0 + i * 0.01)
		if ev != RoomRules.Event.NONE:
			events.append([ev, i])
	assert_eq(events.size(), 1, "niente seconda domanda")
	assert_eq(events[0][0], RoomRules.Event.OFFENSE)
	assert_true(events[0][1] >= 12, "ma ha avuto il tempo di uscire")


func test_seeking_him_goes_on_talking() -> void:
	var e := _mind("ernesto")
	var s := _start(e, TrespassTalk.in_room(_room(RoomInfo.Access.GUESTS), V.INTRUDER, false))
	s.choose_option(_row(s, M.SEEK), ctx, rng)
	assert_false(s.over)
	assert_true(s.options().size() > 1)
	assert_true(s.options()[0].kind != DialogueOption.Kind.TRESPASS)


func test_friend_may_stay() -> void:
	var e := _mind("ernesto")
	e.relationship_with(P).adjust(50.0, 58.0)
	var s := _start(e, TrespassTalk.in_room(_room(RoomInfo.Access.GUESTS), V.INTRUDER, false))
	s.choose_option(_row(s, M.STAY), ctx, rng)
	assert_eq(s.last_situation, &"fuoriposto_resta")
	assert_true(VisitRules.is_guest(e, P, ctx.total_hours()))


func test_second_excuse_is_another_and_weaker() -> void:
	var e := _mind("ernesto")
	var about := TrespassTalk.in_room(_room(RoomInfo.Access.GUESTS), V.INTRUDER, false)
	var first := TrespassTalk.excuse_label(e, about)
	var chance := TrespassTalk.excuse_chance(e, about)
	var s := _start(e, about)
	s.choose_option(_row(s, M.EXCUSE), ctx, rng)
	assert_true(s.last_situation in [&"fuoriposto_creduta", &"fuoriposto_smascherata"])
	assert_true(TrespassTalk.excuse_label(e, about) != first)
	assert_true(TrespassTalk.excuse_chance(e, about) < chance)


func test_the_rest_of_the_family_does_not_ask_again() -> void:
	var e := _mind("ernesto")
	var i := _mind("ines")
	var home := Household.new()
	home.members = [&"ernesto", &"ines"] as Array[StringName]
	ctx.households = {&"casa_ernesto": home}
	ctx.minds = {&"ernesto": e, &"ines": i}
	i.awareness_of(P)
	var room := _room(RoomInfo.Access.GUESTS)
	var s := _start(e, TrespassTalk.in_room(room, V.INTRUDER, false))
	s.choose_option(_row(s, M.SORRY), ctx, rng)
	assert_eq(i.awareness_of(P).room_watch.stage, RoomRules.Stage.ORDERED as int)
	assert_almost(_left(i, V.INTRUDER, room), TrespassTalk.GRACE_SORRY, 0.001)


func test_yard_answer_moves_the_count() -> void:
	var e := _mind("ernesto")
	var s := _start(e, TrespassTalk.in_yard())
	assert_eq(s.last_situation, &"cortile_chiede")
	s.choose_option(_row(s, M.SORRY), ctx, rng)
	var aw := e.awareness_of(P)
	assert_eq(aw.loiter_stage, YardRules.Stage.ASKED as int)
	assert_almost(aw.loiter_hours, 0.0, 0.001)
	s = _start(e, TrespassTalk.in_yard())
	s.choose_option(_row(s, M.IGNORE), ctx, rng)
	assert_true(aw.loiter_hours > 0.7)


func test_leaving_the_window_is_ignoring() -> void:
	var e := _mind("ernesto")
	var s := _start(e, TrespassTalk.in_yard())
	assert_eq(CallOut.walked_off(s, ctx), &"fuoriposto_ignorata")
	assert_true(CallOut.fallback(&"fuoriposto_ignorata") != "Ehi!")


func test_extra_time_survives_leaving_the_room() -> void:
	var w := RoomWatch.new()
	w.hours = -0.05
	w.cool(0.02)
	assert_almost(w.hours, -0.05, 0.0001)
	w.hours = 0.01
	w.cool(0.02)
	assert_almost(w.hours, 0.0, 0.0001)
	assert_almost(RoomWatch.from_dict({"hours": -0.05}).hours, -0.05, 0.0001)
