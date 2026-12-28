extends TestCase
## Chi conosce il giocatore (Acquaintance, PlayerKnowledge.people): all'inizio
## nessuno; ci si presenta al primo dialogo, e di un altro si può chiedere solo dopo
## averlo conosciuto o averne sentito fare il nome.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var rng: RandomNumberGenerator
var knowledge: PlayerKnowledge


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 15.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	for id: StringName in [&"piazzetta", &"osteria"]:
		ctx.places[id] = PlaceInfo.new()
	ctx.player_place = &"piazzetta"
	knowledge = PlayerKnowledge.new()
	knowledge.knows_everyone = false  # come nella partita vera


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES, null, knowledge)


func _kinds(s: DialogueSession) -> Array:
	return s.options().map(func(o: DialogueOption) -> int: return o.kind)


func test_at_the_start_the_player_knows_nobody() -> void:
	for id: StringName in NAMES:
		assert_false(knowledge.knows_person(id))
		assert_false(knowledge.has_met(id))
	assert_eq(Acquaintance.shown_name(knowledge, &"rosa", "Rosa Ferraris"), Acquaintance.STRANGER)
	assert_eq(Acquaintance.STRANGER, "???", "chi non si è presentato è ??? sopra la testa")
	assert_true(PlayerKnowledge.new().knows_person(&"rosa"), "senza dirlo vale come prima: conosce tutti")


func test_first_talk_is_an_introduction_and_only_the_first() -> void:
	var rosa := _mind("rosa")
	var s := _start(rosa)
	assert_true(s.npc_line.contains(rosa.display_name), s.npc_line)
	assert_true(knowledge.has_met(&"rosa"))
	assert_eq(Acquaintance.shown_name(knowledge, &"rosa", rosa.display_name), rosa.display_name)
	assert_eq(Acquaintance.introduce(_start(rosa), ctx, rng), "", "la seconda volta non si presenta più")


func test_someone_who_resents_you_does_not_give_a_name() -> void:
	var ernesto := _mind("ernesto")
	ernesto.relationship_with(ME).adjust_lasting(-70.0, -30.0)
	var s := _start(ernesto)
	assert_false(knowledge.has_met(&"ernesto"))
	assert_false(s.npc_line.contains(ernesto.display_name), s.npc_line)


func test_cannot_ask_about_people_never_heard_of() -> void:
	var rosa := _mind("rosa")
	var s := _start(rosa)
	knowledge.people.erase(&"ernesto")  # qualunque cosa abbia detto nel saluto
	knowledge.people.erase(&"giulia")
	assert_false(s.people().has(&"ernesto"))
	knowledge.hear_of(&"ernesto", &"rosa", ctx.total_hours())
	assert_true(s.people().has(&"ernesto"))
	assert_false(s.people().has(&"giulia"))
	assert_false(knowledge.has_met(&"ernesto"), "sentito nominare non è conosciuto di persona")


func test_with_nobody_known_there_is_no_people_menu() -> void:
	var ottavio := _mind("ottavio")
	var s := _start(ottavio)
	for id: StringName in NAMES:
		if id != &"ottavio":
			knowledge.people.erase(id)
	assert_true(s.people().is_empty())
	for o in AskAbout.kinds(s):
		assert_true(o.kind != DialogueOption.Kind.OPEN_PEOPLE)
	assert_false(_kinds(s).has(DialogueOption.Kind.OPEN_INVENT))


func test_a_name_in_a_line_is_someone_heard_of() -> void:
	var rosa := _mind("rosa")
	var s := _start(rosa)
	knowledge.people.erase(&"ernesto")
	var fresh := Acquaintance.listen(s, "Chieda a Ernesto, lui c'era. E dica a rosa che il rosa non mi dona.", ctx.total_hours())
	assert_eq(fresh, [&"ernesto"] as Array[StringName])
	assert_true(knowledge.knows_person(&"ernesto"))
	assert_eq(String((knowledge.people[&"ernesto"] as Dictionary)["from"]), "rosa")
	assert_true(s.heard_of.has(&"ernesto"))
	assert_eq(Acquaintance.mentioned("Don Livio, dicevo.", NAMES), [&"don_livio"] as Array[StringName])


func test_a_rumor_heard_names_its_people() -> void:
	var m := Memory.new()
	m.subject = &"ottavio"
	m.verb = &"debts"
	m.object = &"rosa"
	m.heard_from = &"giulia"
	knowledge.hear(m)
	assert_true(knowledge.knows_person(&"ottavio") and knowledge.knows_person(&"rosa"))
	assert_false(knowledge.knows_person(&"giulia"), "chi la racconta lo conosci solo se si è presentato")


func test_typed_question_about_a_stranger_is_turned_down() -> void:
	var rosa := _mind("rosa")
	var s := _start(rosa)
	knowledge.people.erase(&"ernesto")
	s.say_text("dov'è Ernesto?", ctx, rng)
	assert_eq(s.last_situation, &"scritto_non_conosci")
	assert_false(knowledge.knows_person(&"ernesto"), "la risposta non gli regala il nome")
	knowledge.hear_of(&"ernesto", &"giulia", ctx.total_hours())
	s.last_situation = &""
	s.say_text("cosa pensi di Ernesto?", ctx, rng)
	assert_true(s.last_situation != &"scritto_non_conosci")


func test_notebook_lists_only_known_people() -> void:
	knowledge.meet(&"rosa", 10.0)
	knowledge.hear_of(&"ernesto", &"rosa", 11.0)
	var rows := Notebook.people(knowledge, NAMES)
	assert_eq(rows.size(), 2)
	for r in rows:
		assert_eq(bool(r["met"]), r["id"] == &"rosa")


func test_people_survive_saving() -> void:
	knowledge.meet(&"rosa", 10.0)
	knowledge.hear_of(&"ernesto", &"rosa", 11.0)
	var back := PlayerKnowledge.from_dict(knowledge.to_dict())
	assert_false(back.knows_everyone)
	assert_true(back.has_met(&"rosa"))
	assert_true(back.knows_person(&"ernesto") and not back.has_met(&"ernesto"))
	assert_false(back.knows_person(&"giulia"))
	assert_true(PlayerKnowledge.from_dict({}).knows_person(&"giulia"), "un salvataggio di prima conosce tutti")


func test_lines_have_fallbacks() -> void:
	for id: StringName in Acquaintance.LINES:
		assert_true(String(Acquaintance.LINES[id]) != "")


func test_overheard_text_names_only_who_the_player_has_met() -> void:
	var what := "Ernesto ha rubato"
	assert_eq(Acquaintance.overheard_text(knowledge, &"rosa", "Rosa", &"gigi", "Gigi", what),
		"Hai sentito uno sconosciuto dire a uno sconosciuto: Ernesto ha rubato")
	knowledge.meet(&"rosa", 10.0)
	assert_eq(Acquaintance.overheard_text(knowledge, &"rosa", "Rosa", &"gigi", "Gigi", what),
		"Hai sentito Rosa dire a uno sconosciuto: Ernesto ha rubato")
	knowledge.meet(&"gigi", 11.0)
	assert_eq(Acquaintance.overheard_text(knowledge, &"rosa", "Rosa", &"gigi", "Gigi", what),
		"Hai sentito Rosa dire a Gigi: Ernesto ha rubato")
	assert_eq(Acquaintance.overheard_text(knowledge, &"rosa", "Rosa", &"", "", what),
		"Hai sentito Rosa dire: Ernesto ha rubato")
