extends TestCase
## Chi risponde quando si bussa (sim/property/visit_rules.gd: who_answers, whereabouts,
## hold_over) e cosa dice chi apre al posto del padrone (sim/dialogue/door_talk.gd).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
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


func _person(id: StringName, inside: bool, distance: float, awake := true) -> Dictionary:
	return {"id": id, "inside": inside, "distance": distance, "awake": awake}


func test_owner_inside_opens_the_door() -> void:
	var a := VisitRules.who_answers([_person(&"ernesto", true, 3.0), _person(&"ines", true, 2.0)])
	assert_eq(a["id"], &"ernesto")
	assert_eq(a["reply"], VisitRules.Reply.OPENS)


func test_owner_in_the_garden_calls_out_without_going_in() -> void:
	var a := VisitRules.who_answers([_person(&"ernesto", false, 9.0)])
	assert_eq(a["id"], &"ernesto")
	assert_eq(a["reply"], VisitRules.Reply.CALLS)


func test_relative_inside_opens_when_owner_is_in_the_garden() -> void:
	var a := VisitRules.who_answers([_person(&"ernesto", false, 9.0), _person(&"michele", true, 4.0)])
	assert_eq(a["id"], &"michele")
	assert_eq(a["reply"], VisitRules.Reply.OPENS)


func test_sleepers_do_not_answer_and_far_ones_do_not_hear() -> void:
	var a := VisitRules.who_answers([_person(&"ernesto", true, 3.0, false), _person(&"ines", false, VisitRules.CALL_METERS + 5.0)])
	assert_eq(a["reply"], VisitRules.Reply.NOBODY)
	# con il padrone che dorme, risponde chi è sveglio qua fuori
	a = VisitRules.who_answers([_person(&"ernesto", true, 3.0, false), _person(&"ines", false, 6.0)])
	assert_eq(a["id"], &"ines")
	assert_eq(a["reply"], VisitRules.Reply.CALLS)


func test_nearest_outside_answers() -> void:
	var a := VisitRules.who_answers([_person(&"ernesto", false, 15.0), _person(&"ines", false, 6.0)])
	assert_eq(a["id"], &"ines")


func test_whereabouts() -> void:
	assert_eq(VisitRules.whereabouts(true, true, 2.0), VisitRules.Whereabouts.ASLEEP)
	assert_eq(VisitRules.whereabouts(true, false, 2.0), VisitRules.Whereabouts.HERE)
	assert_eq(VisitRules.whereabouts(false, false, 8.0), VisitRules.Whereabouts.OUTSIDE)
	assert_eq(VisitRules.whereabouts(false, false, 90.0), VisitRules.Whereabouts.AWAY)


func test_door_is_held_until_the_guest_is_in() -> void:
	assert_false(VisitRules.hold_over(-1.5, 1.5, 40.0), "ancora fuori davanti alla porta")
	assert_false(VisitRules.hold_over(0.4, 0.4, 40.0), "sulla soglia")
	assert_true(VisitRules.hold_over(VisitRules.ENTERED_METERS + 0.2, 1.6, 40.0), "entrato")
	assert_true(VisitRules.hold_over(-14.0, 14.0, 40.0), "se n'è andato")
	assert_true(VisitRules.hold_over(-1.5, 1.5, 0.0), "tempo scaduto")


func test_child_says_dad_is_outside() -> void:
	var michele := _mind("michele")
	var ernesto := _mind("ernesto")
	var said := DoorTalk.pick(michele, ernesto, VisitRules.Whereabouts.OUTSIDE, ctx, {})
	assert_eq(said["situation"], &"porta_altro_fuori")
	assert_eq(said["values"]["chi"], "Papà")


func test_wife_says_husband_and_where_he_is() -> void:
	var ines := _mind("ines")
	var ernesto := _mind("ernesto")
	ctx.npc_places[&"ernesto"] = &"osteria"
	var said := DoorTalk.pick(ines, ernesto, VisitRules.Whereabouts.AWAY, ctx, {})
	assert_eq(said["situation"], &"porta_altro_posto")
	assert_eq(said["values"]["chi"], "Mio marito")
	assert_eq(said["values"]["luogo"], "all'osteria")
	assert_true(DoorTalk.pick(ines, ernesto, VisitRules.Whereabouts.HERE, ctx, {}).is_empty())


func test_opening_line_tells_where_the_owner_is() -> void:
	var ines := _mind("ines")
	var ernesto := _mind("ernesto")
	var books: Array[PhraseBook] = [BASE]
	var s := DialogueSession.start(ines, ctx, books, MENU, rng, {})
	s.at_door = true
	var greeting := s.npc_line
	if s.busy or s.over:
		return
	assert_true(DoorTalk.tell(s, ernesto, VisitRules.Whereabouts.ASLEEP, ctx, rng))
	assert_true(s.npc_line.begins_with(greeting))
	assert_true(s.npc_line.contains("dorme"), s.npc_line)
