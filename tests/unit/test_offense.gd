extends TestCase
## La gravità di quello che uno combina e cosa ne segue (sim/perception/offense.gd,
## sim/property/yard_rules.gd, sim/dialogue/explain_talk.gd, sim/combat/law_rules.gd,
## sim/world/building_zones.gd): una sedia spostata non è un furto, attorno a casa si
## può passare, prima di chiudere la porta si chiede conto, chi è arrabbiato lo dice a
## chi ha vicino, un morto si va a denunciare.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const MELA: ItemDefinition = preload("res://data/items/mela.tres")
const P := AgentState.PLAYER_ID

var ctx: WorldContext
var rng: RandomNumberGenerator


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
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


func _saw(mind: NpcMind, verb: StringName, object: StringName, weight: float, subject: StringName = P) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.game_time = ctx.total_hours()
	mind.memory.add(m)
	return m


func _start(mind: NpcMind) -> DialogueSession:
	var s := DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, rng, {&"don_livio": "Don Livio", &"ernesto": "Ernesto"})
	s.player_inventory = ctx.player.inventory
	return s


func _explain(s: DialogueSession, move: ExplainTalk.Move) -> DialogueOption:
	for o in s.options():
		if o.kind == DialogueOption.Kind.EXPLAIN and o.move == move:
			return o
	return null


# --- La scala -----------------------------------------------------------------------

func test_a_moved_chair_is_odd_not_theft() -> void:
	var ernesto := _mind("ernesto")
	_saw(ernesto, Offense.VERB_MOVED, &"don_livio", Offense.WEIGHT_MOVED)
	assert_eq(Offense.grade(ernesto, P), Offense.Grade.ODD)
	assert_eq(Offense.label(ernesto, P), "un tipo strambo")
	_saw(ernesto, Offense.VERB_TOOK_AWAY, &"don_livio", Offense.WEIGHT_TOOK_AWAY)
	assert_eq(Offense.grade(ernesto, P), Offense.Grade.NUISANCE)
	assert_eq(Offense.label(ernesto, P), "un teppista")
	_saw(ernesto, &"stole_from", &"don_livio", -50.0)
	assert_eq(Offense.label(ernesto, P), "un ladro")
	assert_false(Offense.shuns(ernesto, P), "con un ladro si parla ancora")


func test_meddling_only_makes_him_wary_and_putting_it_back_calms_him() -> void:
	var ernesto := _mind("ernesto")
	ernesto.relationships.erase(&"don_livio")  # qui Don Livio non gli è caro
	Offense.on_meddling(ernesto, P)
	assert_true(Hostility.rank(ernesto.hostility_toward(P)) < Hostility.rank(Hostility.Level.WARNING), "per una sedia in mano non avverte nessuno")
	assert_false(ernesto.relationship_with(P).has_tag(&"thief"))
	assert_eq(Offense.on_carried_off(ernesto, P, &"don_livio"), Hostility.Level.SUSPICIOUS, "roba di un altro portata via: lo tiene d'occhio")
	assert_eq(Offense.on_carried_off(_mind("don_livio"), P, &"don_livio"), Hostility.Level.WARNING, "il padrone avverte")
	_saw(ernesto, Offense.VERB_TOOK_AWAY, &"don_livio", Offense.WEIGHT_TOOK_AWAY)
	var before := ernesto.regard_for(P)
	Offense.on_returned(ernesto, P)
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.NONE, "rimessa a posto: gli passa")
	assert_true(ernesto.regard_for(P) > before, "e il ricordo pesa meno")


func test_who_is_wronged_decides_the_words() -> void:
	var ernesto := _mind("ernesto")
	_saw(ernesto, &"stole_from", &"don_livio", -50.0)
	assert_false(Offense.wronged_me(ernesto, P), "non era roba sua: non dice 'ridammelo'")
	assert_eq(Offense.victim_of_theft(ernesto, P), &"don_livio")
	_saw(ernesto, &"stole_from", &"ernesto", -50.0)
	assert_true(Offense.wronged_me(ernesto, P))
	for id: StringName in Offense.LINES:
		assert_true(String(Offense.LINES[id]) != "", "battuta vuota: %s" % id)
	var line: String = LineGrammar.variants(Offense.LINES[&"roba_posa"], ernesto, rng)
	assert_false(line.contains("[["), line)


func test_first_time_caught_is_a_warning_and_the_second_is_not() -> void:
	var giulia := _mind("giulia")
	var first := TheftRules.caught(giulia, P)
	assert_true(Hostility.rank(first) <= Hostility.rank(Hostility.Level.WARNING), "la prima volta c'è ancora modo di parlarsi")
	assert_eq(TheftRules.caught(giulia, P), Hostility.Level.HOSTILE, "da recidivo no")


func test_carried_off_under_his_eyes_becomes_theft_only_if_not_brought_back() -> void:
	var livio := _mind("don_livio")
	var item := ctx.items.create(MELA, &"don_livio")
	HomeTheft.record(livio, item, 10.0, P)
	assert_true(HomeTheft.newly_noticed(livio, 10.5, false, {}).is_empty(), "gli dà il tempo di riportarla")
	assert_false(livio.relationship_with(P).has_tag(&"thief"))
	var found := HomeTheft.newly_noticed(livio, 10.0 + HomeTheft.CARRIED_GRACE_HOURS + 0.1, false, {})
	assert_eq(found.size(), 1)
	assert_eq(found[0]["suspect"], P, "sa benissimo chi è stato")
	assert_true(livio.relationship_with(P).has_tag(&"thief"))
	var other := _mind("don_livio")
	HomeTheft.record(other, item, 10.0, P)
	assert_true(HomeTheft.newly_noticed(other, 12.0, false, {item.uid: true}).is_empty(), "riportata: niente furto")
	assert_false(other.relationship_with(P).has_tag(&"thief"))


func test_meddling_distance() -> void:
	assert_false(GrabRules.is_meddling(Vector3.ZERO, Vector3(0.2, 0.2, 0.0)), "appena toccata")
	assert_true(GrabRules.is_meddling(Vector3.ZERO, Vector3(1.0, 0.0, 0.0)))


# --- Attorno a casa ------------------------------------------------------------------

func _aware(owner: NpcMind) -> Awareness:
	var aw := owner.awareness_of(P)
	aw.detected = true
	return aw


func test_passing_by_the_garden_is_nothing() -> void:
	var ernesto := _mind("ernesto")
	var aw := _aware(ernesto)
	assert_eq(YardRules.step(ernesto, aw, true, 0.1, 10.0), YardRules.Event.NONE, "pochi minuti: niente")
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.NONE)
	assert_eq(YardRules.step(ernesto, aw, false, 0.1, 10.1), YardRules.Event.NONE)
	assert_eq(YardRules.step(ernesto, aw, false, 0.1, 10.2 + YardRules.FORGET_HOURS), YardRules.Event.NONE)
	assert_eq(aw.loiter_hours, 0.0, "dopo un po' che non lo vede lì, si riparte da zero")


func test_lingering_gets_a_question_then_sent_away_then_a_warning() -> void:
	var ernesto := _mind("ernesto")
	var aw := _aware(ernesto)
	var events: Array[int] = []
	var now := 10.0
	for i in 30:
		var e := YardRules.step(ernesto, aw, true, 0.05, now)
		now += 0.05
		if e != YardRules.Event.NONE:
			events.append(e)
	assert_eq(events, [YardRules.Event.ASK, YardRules.Event.SEND_AWAY, YardRules.Event.WARN] as Array[int])
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.WARNING)
	var copy := Awareness.from_dict(JSON.parse_string(JSON.stringify(aw.to_dict())))
	assert_eq(copy.loiter_stage, aw.loiter_stage, "si salva")
	assert_true(is_equal_approx(copy.loiter_hours, aw.loiter_hours))


func test_a_friend_in_the_garden_gets_a_hello() -> void:
	var ernesto := _mind("ernesto")
	ernesto.relationship_with(P).adjust_lasting(30.0, 10.0)
	var aw := _aware(ernesto)
	var events: Array[int] = []
	for i in 30:
		var e := YardRules.step(ernesto, aw, true, 0.05, 10.0 + i * 0.05)
		if e != YardRules.Event.NONE:
			events.append(e)
	assert_eq(events, [YardRules.Event.GREET] as Array[int], "ehi, ciao, come va? e basta")
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.NONE)


func test_building_footprint_and_yard() -> void:
	var z := BuildingZones.new()
	assert_true(z.is_empty())
	z.add(&"casa_ernesto", Transform3D(Basis.IDENTITY, Vector3(100.0, 0.0, 50.0)), AABB(Vector3(-5.0, 0.0, -4.0), Vector3(10.0, 6.0, 8.0)))
	assert_eq(z.building_at(Vector3(100.0, 1.0, 50.0)), &"casa_ernesto")
	assert_eq(z.building_at(Vector3(104.8, 1.0, 50.0)), &"", "sotto la gronda non è in casa")
	assert_eq(z.building_at(Vector3(110.0, 1.0, 50.0)), &"")
	assert_eq(z.yard_at(Vector3(106.0, 0.0, 50.0)), &"casa_ernesto", "a ridosso del muro è il suo cortile")
	assert_eq(z.yard_at(Vector3(112.0, 0.0, 50.0)), &"", "più in là è strada")
	assert_eq(z.yard_at(Vector3(100.0, 0.0, 50.0)), &"", "dentro non è cortile")
	z.add_spot(&"orto_ernesto", Vector3(120.0, 0.0, 50.0))
	assert_eq(z.yard_at(Vector3(121.0, 0.0, 50.5)), &"orto_ernesto", "in mezzo all'orto")
	assert_eq(z.yard_at(Vector3(124.0, 0.0, 50.0)), &"", "appena fuori dall'orto no")


# --- Spiegarsi -----------------------------------------------------------------------

func test_an_alarmed_villager_asks_before_shutting_up() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.grudge = 50.0  # rancore come tutti: qui si prova la regola
	ernesto.personality.traits.erase(&"testardo")
	_saw(ernesto, Offense.VERB_TOOK_AWAY, &"don_livio", Offense.WEIGHT_TOOK_AWAY)
	Offense.on_carried_off(ernesto, P, &"don_livio")
	assert_not_null(ExplainTalk.pending(ernesto, P))
	var s := _start(ernesto)
	assert_false(s.explain.is_empty(), "gli chiede conto")
	assert_true(s.npc_line.contains("roba di Don Livio"), s.npc_line)
	assert_not_null(_explain(s, ExplainTalk.Move.MISTAKE), "si può dire che è stato uno sbaglio")
	for o in s.options():
		assert_eq(o.kind, DialogueOption.Kind.EXPLAIN, "finché non risponde non si parla d'altro")
	s.choose_option(_explain(s, ExplainTalk.Move.MISTAKE), ctx, rng)
	assert_eq(s.last_situation, &"spiega_accetta", s.npc_line)
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.NONE)
	assert_false(s.over, "e poi si parla normalmente")
	assert_true(ExplainTalk.pending(ernesto, P) == null, "una volta per torto")


func test_a_fresh_wrong_seen_is_brought_up_even_without_alarm() -> void:
	var gigi := _mind("ernesto")
	var seen := _saw(gigi, &"hurt_animal", &"don_livio", -30.0)
	assert_eq(gigi.hostility_toward(P), Hostility.Level.NONE, "non è in allarme")
	assert_true(ExplainTalk.pending(gigi, P) == seen, "ma una bestia ferita davanti ai suoi occhi te la dice")
	var s := _start(gigi)
	assert_false(s.explain.is_empty(), "gli chiede conto: %s" % s.npc_line)
	seen.salience = 0.3
	assert_true(ExplainTalk.pending(gigi, P) == null, "passati i giorni non la tira più fuori da sé")


func test_a_small_oddity_seen_is_not_brought_up_without_alarm() -> void:
	var m := _mind("ernesto")
	_saw(m, Offense.VERB_MOVED, &"don_livio", Offense.WEIGHT_MOVED)
	assert_true(ExplainTalk.pending(m, P) == null)


func test_denying_what_he_saw_is_a_lie() -> void:
	var ernesto := _mind("ernesto")
	_saw(ernesto, &"stole_from", &"ernesto", -50.0)
	TheftRules.caught(ernesto, P)
	var trust := ernesto.trust_for(P)
	var s := _start(ernesto)
	assert_true(s.npc_line.to_lower().contains("rubato"), s.npc_line)
	s.choose_option(_explain(s, ExplainTalk.Move.DENY), ctx, rng)
	assert_eq(s.last_situation, &"spiega_bugia")
	assert_true(s.over)
	assert_true(ernesto.trust_for(P) < trust)


func test_excuses_run_out() -> void:
	var ernesto := _mind("ernesto")
	for i in ExplainTalk.MAX_CHANCES:
		_saw(ernesto, Offense.VERB_TOOK_AWAY, StringName("vittima_%d" % i), Offense.WEIGHT_TOOK_AWAY).apologized = true
	_saw(ernesto, &"stole_from", &"ernesto", -50.0)
	Hostility.raise(ernesto.relationship_with(P), Hostility.Level.HOSTILE)
	assert_true(ExplainTalk.pending(ernesto, P) == null, "di scuse ne ha già sentite troppe")


func test_mercy_follows_gravity_and_character() -> void:
	var ernesto := _mind("ernesto")
	var chair := _saw(ernesto, Offense.VERB_TOOK_AWAY, &"don_livio", Offense.WEIGHT_TOOK_AWAY)
	var punch := _saw(ernesto, &"hit", &"don_livio", -50.0)
	assert_true(ExplainTalk.mercy(ernesto, P, chair, ExplainTalk.Move.MISTAKE, false) > ExplainTalk.mercy(ernesto, P, punch, ExplainTalk.Move.SORRY, false))
	assert_true(ExplainTalk.mercy(ernesto, P, chair, ExplainTalk.Move.SORRY, true) > ExplainTalk.mercy(ernesto, P, chair, ExplainTalk.Move.SORRY, false), "ridare la roba conta")


# --- Fatti gravi ----------------------------------------------------------------------

# --- "È vero che…?": le risposte rispondono (segnalazione dell'utente del 15/12/2026) ---

func _heard_hit(mind: NpcMind) -> Memory:
	var m := _saw(mind, &"hit", &"pina", -40.0)
	m.source = Memory.Source.HEARD
	m.heard_from = &"giulia"
	m.reliability = 0.6
	Hostility.raise(mind.relationship_with(P), Hostility.Level.SUSPICIOUS)
	return m


func test_a_rumor_question_gets_answers_that_answer_it() -> void:
	var ines := _mind("ines")
	_heard_hit(ines)
	var s := _start(ines)
	assert_eq(s.last_situation, &"spiega_chiede_sentito")
	assert_true(_explain(s, ExplainTalk.Move.MISTAKE) == null, "botte sentite dire: niente \"non volevo, rimetto a posto\"")
	for move: ExplainTalk.Move in [ExplainTalk.Move.SORRY, ExplainTalk.Move.PROUD, ExplainTalk.Move.DENY, ExplainTalk.Move.DEFY]:
		assert_not_null(_explain(s, move), "c'è la risposta %s" % ExplainTalk.Move.keys()[move])
	assert_true(_explain(s, ExplainTalk.Move.SORRY).label.begins_with("Sì, sono stato io"), "le scuse vanno con l'ammissione")
	assert_true(_explain(s, ExplainTalk.Move.PROUD).label.contains("rifarei"))


func test_admitting_a_rumor_makes_it_certain_and_counts_as_honest() -> void:
	var ines := _mind("ines")
	var m := _heard_hit(ines)
	var seen := _saw(_mind("ines"), &"hit", &"pina", -40.0)
	assert_true(ExplainTalk.mercy(ines, P, m, ExplainTalk.Move.SORRY, false) > ExplainTalk.mercy(ines, P, seen, ExplainTalk.Move.SORRY, false) - 0.01, "ammettere una voce non costa più che ammettere una cosa vista")
	var s := _start(ines)
	s.choose_option(_explain(s, ExplainTalk.Move.SORRY), ctx, rng)
	assert_eq(m.reliability, 1.0, "adesso lo sa per certo")
	assert_true(m.apologized)
	assert_true(ExplainTalk.pending(ines, P) == null, "una volta per torto")


func test_saying_you_would_do_it_again_has_a_price() -> void:
	var ines := _mind("ines")
	ines.personality.courage = 70.0
	var m := _heard_hit(ines)
	var affection := ines.affection_for(P)
	var s := _start(ines)
	s.choose_option(_explain(s, ExplainTalk.Move.PROUD), ctx, rng)
	assert_eq(s.last_situation, &"spiega_fiero")
	assert_true(s.over)
	assert_eq(m.reliability, 1.0, "la voce è confermata e passa come vera")
	assert_true(ines.affection_for(P) < affection)
	assert_eq(ines.hostility_toward(P), Hostility.Level.HOSTILE)


func test_a_timid_one_is_scared_by_who_boasts_of_violence() -> void:
	var ines := _mind("ines")
	ines.personality.courage = 10.0
	_heard_hit(ines)
	var s := _start(ines)
	s.choose_option(_explain(s, ExplainTalk.Move.PROUD), ctx, rng)
	assert_eq(ines.hostility_toward(P), Hostility.Level.FLEEING)


func test_a_killer_is_shunned_each_in_their_own_way() -> void:
	var stances := {}
	for id: String in ["ernesto", "rosa", "giulia", "don_livio", "ottavio"]:
		var m := _mind(id)
		assert_eq(Offense.stance(m, P), Offense.Stance.NONE)
		_saw(m, &"killed", &"rosa" if id != "rosa" else &"ernesto", -100.0)
		assert_true(Offense.shuns(m, P), id)
		assert_true(ExplainTalk.pending(m, P) == null, "non c'è niente da spiegare")
		var st := Offense.stance(m, P)
		assert_true(st != Offense.Stance.NONE, id)
		stances[st] = true
		assert_true(String(Offense.LINES[Offense.stance_situation(st)]) != "")
	assert_true(stances.size() >= 2, "non reagiscono tutti uguale: %s" % [stances.keys()])


func test_a_killed_animal_is_grave_for_its_owner() -> void:
	var ottavio := _mind("ottavio")
	var rosa := _mind("rosa")
	_saw(ottavio, &"killed_animal", &"ottavio", -80.0)
	_saw(rosa, &"killed_animal", &"ottavio", -80.0)
	assert_true(Offense.shuns(ottavio, P), "era sua")
	assert_false(Offense.shuns(rosa, P), "per gli altri è una violenza, non un morto")
	assert_eq(Offense.grade(rosa, P), Offense.Grade.VIOLENCE)


# --- Convincere gli altri -------------------------------------------------------------

func test_the_graver_and_closer_the_more_he_wants_to_tell() -> void:
	var ernesto := _mind("ernesto")
	ernesto.relationship_with(&"rosa").adjust_lasting(60.0, 40.0)
	var odd := _saw(ernesto, Offense.VERB_MOVED, &"don_livio", Offense.WEIGHT_MOVED)
	var home := _saw(ernesto, &"entered_home", &"ernesto", -40.0)
	var theft := _saw(ernesto, &"stole_from", &"ernesto", -50.0)
	var dear := _saw(ernesto, &"hit", &"rosa", -60.0)
	var u_odd := Offense.spread_urge(ernesto, odd)
	var u_home := Offense.spread_urge(ernesto, home)
	var u_theft := Offense.spread_urge(ernesto, theft)
	var u_dear := Offense.spread_urge(ernesto, dear)
	assert_true(u_odd < u_home and u_home < u_theft and u_theft <= u_dear, "%.2f %.2f %.2f %.2f" % [u_odd, u_home, u_theft, u_dear])
	assert_true(u_odd < Offense.DENOUNCE_AT, "per una sedia non fa il giro del paese")
	var giulia := _mind("giulia")
	assert_not_null(Offense.to_tell(ernesto, giulia, P))


func test_who_esteems_the_accuser_is_convinced_a_stranger_only_wary() -> void:
	var ernesto := _mind("ernesto")
	var theft := _saw(ernesto, &"stole_from", &"ernesto", -50.0)
	var friend := _mind("giulia")
	friend.relationship_with(&"ernesto").adjust_lasting(50.0, 50.0)
	var res := Offense.denounce(ernesto, friend, theft, rng)
	assert_eq(res["verdict"], Offense.Verdict.CONVINCED)
	assert_true(friend.trust_for(P) < 0.0)
	assert_true(friend.hostility_toward(P) != Hostility.Level.NONE, "non gli sorride più")
	assert_eq(Offense.label(friend, P), "un ladro")
	var cool := _mind("giulia")
	cool.relationship_with(&"ernesto").adjust_lasting(-20.0, -20.0)
	cool.relationship_with(P).adjust_lasting(40.0, 40.0)
	var res2 := Offense.denounce(ernesto, cool, theft, rng)
	assert_eq(res2["verdict"], Offense.Verdict.REJECTS, "a un amico suo, detto da uno che non stima, non ci crede")
	assert_eq(cool.hostility_toward(P), Hostility.Level.NONE)
	var unsure := _mind("giulia")
	unsure.relationships.erase(&"ernesto")
	var res3 := Offense.denounce(ernesto, unsure, theft, rng)
	assert_true(res3["verdict"] != Offense.Verdict.REJECTS, "di un forestiero un sospetto le viene")
	assert_true(unsure.relationship_with(P).suspicion > 0.0 or unsure.trust_for(P) < 0.0)
	for v: int in [Offense.Verdict.CONVINCED, Offense.Verdict.WARY, Offense.Verdict.REJECTS]:
		assert_true(Offense.LINES.has(Offense.verdict_situation(v)))


func test_a_crime_is_told_in_ordinary_chatter_too() -> void:
	var ernesto := _mind("ernesto")
	_saw(ernesto, &"stole_from", &"ernesto", -50.0)
	var rosa := _mind("rosa")
	var told := 0
	for i in 20:
		var m := RumorExchange.tell(ernesto, rosa, rng, ctx.total_hours())
		if m != null and m.verb == &"stole_from":
			told += 1
			break
	assert_true(told > 0, "prima o poi lo dice")


# --- Droghe ----------------------------------------------------------------------------

func test_offering_cocaine_costs_esteem_with_a_moral_villager() -> void:
	var giulia := _mind("giulia")
	giulia.agent.condition.update(ctx.total_hours())
	var before := giulia.regard_for(P)
	var item := ctx.items.create(ItemDefinition.find(&"cocaina"), P)
	Inventory.transfer(item, null, ctx.player.inventory, P, 0.0)
	var s := _start(giulia)
	var row: DialogueOption = null
	for o in s.options():
		if o.kind == DialogueOption.Kind.OFFER and o.item == item:
			row = o
	assert_not_null(row, "manca la riga Offri")
	if row == null:
		return
	s.choose_option(row, ctx, rng)
	for m: Memory in s.take_facts():
		giulia.memory.add(m)
	assert_true(giulia.regard_for(P) < before - 5.0, "la stima scende: %.1f -> %.1f" % [before, giulia.regard_for(P)])


# --- Un morto ---------------------------------------------------------------------------

func test_who_finds_a_body_goes_to_tell_unless_already_told() -> void:
	var minds := {}
	for id: String in ["ernesto", "rosa", "giulia"]:
		minds[StringName(id)] = _mind(id)
	var chief: NpcMind = minds[&"rosa"]
	chief.workplaces[&"municipio"] = true
	assert_eq(LawRules.authority(minds), &"rosa")
	var ernesto: NpcMind = minds[&"ernesto"]
	var giulia: NpcMind = minds[&"giulia"]
	assert_false(LawRules.wants_to_report(ernesto, &"ottavio", P, &"rosa"), "non ha visto niente")
	_saw(ernesto, Mortality.VERB_KILLED, &"ottavio", -100.0)
	_saw(giulia, Mortality.VERB_DIED, &"", -80.0, &"ottavio")
	assert_true(LawRules.wants_to_report(ernesto, &"ottavio", P, &"rosa"))
	assert_eq(LawRules.next_report(giulia, {&"ottavio": P}, &"rosa"), &"ottavio")
	assert_false(LawRules.wants_to_report(ernesto, &"ottavio", &"ernesto", &"rosa"), "chi l'ha ammazzato non corre a dirlo")
	var res := LawRules.on_reported(ernesto, chief, &"ottavio", rng)
	assert_eq(res["culprit"], P, "l'ha visto: fa il nome")
	assert_true(LawRules.knows_reported(chief, &"ottavio") and LawRules.knows_reported(ernesto, &"ottavio"))
	assert_false(LawRules.wants_to_report(ernesto, &"ottavio", P, &"rosa"), "già fatto")
	assert_true(chief.trust_for(P) < -20.0)
	assert_true(LawRules.wants_to_report(giulia, &"ottavio", P, &"rosa"), "lei non lo sa ancora")
	var told: Memory = null
	for m: Memory in ernesto.memory.memories:
		if m.verb == Mortality.VERB_KILLED:
			told = m
	LawRules.share_report(ernesto, giulia, told)
	assert_false(LawRules.wants_to_report(giulia, &"ottavio", P, &"rosa"), "le hanno detto che è già stato avvertito")
	for id: StringName in LawRules.LINES:
		assert_true(String(LawRules.LINES[id]) != "")


func test_new_mind_state_is_saved() -> void:
	var ernesto := _mind("ernesto")
	ernesto.rebukes[12] = 30.5
	ernesto.reporting = &"ottavio"
	var d: Dictionary = JSON.parse_string(JSON.stringify(MindSave.to_dict(ernesto)))
	var copy := _mind("ernesto")
	MindSave.load_dict(copy, d)
	assert_eq(copy.reporting, &"ottavio")
	assert_eq(copy.rebukes.get(12), 30.5)


func test_variants_can_hold_register_and_gender() -> void:
	assert_eq(LineGrammar.split_options("a <<Lei|tu>>|b ((o|a))|c"), ["a <<Lei|tu>>", "b ((o|a))", "c"])
	var ernesto := _mind("ernesto")
	for i in 10:
		var line: String = LineGrammar.variants("[[<<L'ho vista|Ti ho visto>>!|Ehi, <<lei|tu>>!]]", ernesto, rng)
		assert_true(line == "<<L'ho vista|Ti ho visto>>!" or line == "Ehi, <<lei|tu>>!", line)


func test_nobody_defends_a_stranger() -> void:
	var ernesto := _mind("ernesto")
	var theft := _saw(ernesto, &"stole_from", &"ernesto", -50.0)
	var giulia := _mind("giulia")
	giulia.relationship_with(&"ernesto").adjust_lasting(-40.0, -40.0)
	giulia.relationships.erase(P)
	assert_eq(Offense.denounce(ernesto, giulia, theft, rng)["verdict"], Offense.Verdict.WARY, "anche se chi parla non le piace")
	assert_true(giulia.relationship_with(P).suspicion > 0.0)


func test_walking_past_several_times_does_not_add_up() -> void:
	var ernesto := _mind("ernesto")
	var aw := _aware(ernesto)
	var now := 10.0
	for lap in 8:
		# dieci minuti di gioco davanti a casa, poi altrettanti lontano
		for i in 3:
			assert_eq(YardRules.step(ernesto, aw, true, 0.05, now), YardRules.Event.NONE, "giro %d" % lap)
			now += 0.05
		for i in 3:
			YardRules.step(ernesto, aw, false, 0.05, now)
			now += 0.05
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.NONE)


func test_who_just_knocked_waits_at_the_door_in_peace() -> void:
	var ernesto := _mind("ernesto")
	var aw := _aware(ernesto)
	VisitRules.knock(ernesto, P, 10.0)
	for i in 10:
		assert_eq(YardRules.step(ernesto, aw, true, 0.05, 10.0 + i * 0.05), YardRules.Event.NONE)
	assert_eq(aw.loiter_hours, 0.0)
