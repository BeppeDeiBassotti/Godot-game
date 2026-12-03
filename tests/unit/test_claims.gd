extends TestCase
## Le risposte con i particolari (sim/dialogue/claim.gd, keyword_reader.gd,
## claim_judge.gd): una frase scritta a mano diventa un Claim, e l'abitante la pesa con
## quello che sa. Dopo "dove? quando?" le righe sono i particolari della storia.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var player: AgentState
var rng: RandomNumberGenerator
var lex: PhraseReader.Lexicon
var reader := KeywordReader.new()


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 15.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	for id: StringName in [&"piazzetta", &"osteria", &"chiesa", &"bosco"]:
		ctx.places[id] = PlaceInfo.new()
	ctx.player_place = &"piazzetta"
	lex = PhraseReader.Lexicon.new()
	lex.names = NAMES
	lex.owner = &"don_livio"
	lex.listener = &"giulia"
	lex.hour = 15.0


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _give(owner: StringName) -> ItemInstance:
	var item := ctx.items.create(ItemDefinition.find(&"foto_nonno"), owner)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	player.equip(item, AgentState.SLOT_MAIN)
	return item


func _start(m: NpcMind) -> DialogueSession:
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES)
	s.player_inventory = player.inventory
	return s


## Giulia ha visto il furto: non crede a nessuna storia (credibilità zero).
func _saw_theft(m: NpcMind, owner: StringName) -> void:
	var seen := Memory.new()
	seen.subject = ME
	seen.verb = &"stole_from"
	seen.object = owner
	seen.emotional_weight = -40.0
	m.memory.add(seen)


func _state(item: ItemInstance, probed: bool = false) -> Dictionary:
	return {"item": item, "refused": 0, "probed": probed, "moves": []}


# --- Il lettore --------------------------------------------------------------------

func test_reader_understands_what_where_when() -> void:
	var c := reader.read("L'ho trovata per terra in piazza, ieri sera.", lex)
	assert_eq(c.move, Challenge.Move.FOUND)
	assert_eq(c.place, &"piazzetta")
	assert_true(c.has_when() and c.when_text == "ieri sera", c.when_text)
	assert_almost(c.hours_ago, 18.0, 0.01)
	c = reader.read("me l'ha regalato Rosa tre giorni fa all'osteria", lex)
	assert_eq(c.move, Challenge.Move.GIVEN)
	assert_eq(c.who, &"rosa")
	assert_eq(c.place, &"osteria")
	assert_almost(c.hours_ago, 72.0, 0.01)
	c = reader.read("Me l'ha dato il parroco stamattina", lex)
	assert_eq(c.who, &"don_livio")
	assert_eq(c.move, Challenge.Move.GIVEN)
	c = reader.read("È MIO, l'ho comprato anni fa!", lex)
	assert_eq(c.move, Challenge.Move.MINE)
	assert_almost(c.hours_ago, Claim.LONG_AGO, 0.01)


func test_reader_understands_the_other_moves() -> void:
	assert_eq(reader.read("Ha ragione, glielo riporto subito", lex).move, Challenge.Move.RETURN)
	assert_eq(reader.read("non sono affari suoi", lex).move, Challenge.Move.REFUSE)
	assert_eq(reader.read("me l'ha dato mio nonno", lex).move, Challenge.Move.GIVEN, "chi dà vince su 'mio'")
	var c := reader.read("me l'ha dato lei, non ricorda?", lex)
	assert_eq(c.who, &"giulia", "'lei' è chi ascolta")
	c = reader.read("era sul comodino", lex)
	assert_eq(c.place, &"casa_don_livio", "il comodino è quello del padrone")
	assert_true(reader.read("boh, non ricordo", lex).forgot)


func test_reader_gives_an_empty_claim_for_nonsense() -> void:
	assert_true(reader.read("patate e cipolle", lex).is_empty())
	assert_true(reader.read("   ", lex).is_empty())
	assert_true(PhraseReader.new().read("l'ho trovato", lex).is_empty(), "il lettore base non capisce niente")


func test_summary_says_how_it_was_read() -> void:
	var c := reader.read("l'ho trovato in piazza ieri", lex)
	assert_eq(c.summary(NAMES), "trovato · in piazza · ieri")


# --- Il giudizio -------------------------------------------------------------------

func test_details_help_and_vagueness_after_probing_hurts() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	var plain: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND), ctx, NAMES)
	var full: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND, &"osteria", 40.0, "ieri"), ctx, NAMES)
	assert_almost(float(plain["factor"]), 1.0)
	assert_true(float(full["factor"]) > 1.3, "dove e quando: più credibile")
	var vague: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item, true), Claim.make(Challenge.Move.FOUND), ctx, NAMES)
	assert_true(float(vague["factor"]) < 0.6)
	assert_eq(vague["why"], &"sfida_vago")


func test_found_in_the_owners_home_is_an_admission() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	var v: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND, &"casa_don_livio"), ctx, NAMES)
	assert_true(v["caught"])
	assert_eq(v["why"], &"sfida_colto_casa")


func test_cannot_say_the_listener_gave_it() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	var v: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.GIVEN, &"", -1.0, "", &"giulia"), ctx, NAMES)
	assert_true(v["caught"])
	assert_eq(v["why"], &"sfida_colto_io")


func test_blaming_someone_the_listener_esteems_is_hard() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	giulia.relationship_with(&"rosa").affection = 70.0
	var friend: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.GIVEN, &"", -1.0, "", &"rosa"), ctx, NAMES)
	assert_true(float(friend["factor"]) < 0.6)
	assert_eq(friend["why"], &"sfida_non_ci_credo_su")
	assert_eq(friend["values"]["chi"], "Rosa")
	giulia.relationship_with(&"rosa").affection = -60.0
	var foe: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.GIVEN, &"", -1.0, "", &"rosa"), ctx, NAMES)
	assert_true(float(foe["factor"]) > 1.0, "di chi non stima lo crede volentieri")


func test_listener_who_was_there_does_not_buy_it() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	giulia.current_elapsed = 2.0
	var v: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND, &"piazzetta", 1.0, "un'ora fa"), ctx, NAMES)
	assert_true(float(v["factor"]) < 0.4)
	assert_eq(v["why"], &"sfida_colto_cero")
	assert_eq(v["values"]["luogo"], "In piazza")
	v = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND, &"piazzetta", 30.0, "ieri"), ctx, NAMES)
	assert_true(float(v["factor"]) > 1.0, "ieri lei non c'era")


func test_a_different_version_is_caught() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	ClaimJudge.note(giulia, ME, item, Claim.make(Challenge.Move.FOUND, &"osteria"), true, ctx.total_hours())
	var same: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND, &"osteria", 20.0, "ieri"), ctx, NAMES)
	assert_false(same["caught"], "la stessa storia con un particolare in più va bene")
	var place: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND, &"chiesa"), ctx, NAMES)
	assert_true(place["caught"], "un altro posto")
	var story: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.MINE), ctx, NAMES)
	assert_true(story["caught"], "un'altra storia")
	assert_eq(story["why"], &"sfida_colto_contraddice")


func test_versions_told_to_others_travel_and_clash() -> void:
	var giulia := _mind("giulia")
	var rosa := _mind("rosa")
	var item := _give(&"don_livio")
	ClaimJudge.note(rosa, ME, item, Claim.make(Challenge.Move.GIVEN), false, ctx.total_hours())
	var told := ClaimJudge.statements(rosa, ME, item)[0]
	assert_true(MemoryText.VERBS.has(told.verb), "si può raccontare")
	giulia.memory.add(told.retold(&"rosa", 0.0, rng))
	var v: Dictionary = ClaimJudge.weigh(giulia, ME, _state(item), Claim.make(Challenge.Move.FOUND), ctx, NAMES)
	assert_true(v["caught"])
	assert_eq(v["why"], &"sfida_colto_versione")
	assert_eq(v["values"]["chi"], "Rosa")


func test_a_believed_name_leaves_a_rumor_on_that_person() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	ClaimJudge.note(giulia, ME, item, Claim.make(Challenge.Move.GIVEN, &"", -1.0, "", &"rosa"), true, ctx.total_hours())
	var m := giulia.memory.find_by_key("rosa|passed_on|don_livio")
	assert_not_null(m)
	assert_eq(m.source, Memory.Source.HEARD)
	assert_false(m.is_true, "non è andata così")
	assert_true(MemoryText.VERBS.has(m.verb) and MindMemory.JUDGED.has(m.verb))


func test_owner_can_be_told_someone_else_gave_it() -> void:
	var livio := _mind("don_livio")
	var item := _give(&"don_livio")
	assert_almost(Challenge.credibility(livio, ME, item, Challenge.Move.GIVEN), 0.0)
	assert_true(Challenge.credibility(livio, ME, item, Challenge.Move.GIVEN, &"rosa") > 0.0)


# --- Nel dialogo -------------------------------------------------------------------

func test_after_where_and_when_the_rows_are_details_of_that_story() -> void:
	var giulia := _mind("giulia")
	_give(&"don_livio")
	_saw_theft(giulia, &"don_livio")
	var s := _start(giulia)
	assert_false(s.challenge.is_empty(), "Giulia chiede conto")
	for o in s.options():
		if o.move == Challenge.Move.FOUND:
			s.choose_option(o, ctx, rng)
			break
	assert_eq(s.last_situation, &"sfida_indaga")
	var with_place := 0
	var moves: Array[int] = []
	for o in s.options():
		assert_eq(o.kind, DialogueOption.Kind.CHALLENGE)
		moves.append(o.move)
		if o.claim != null and o.claim.has_where() and o.claim.has_when():
			with_place += 1
			assert_eq(o.move, Challenge.Move.FOUND)
	assert_true(with_place >= 3, "righe con dove e quando")
	assert_false(moves.has(Challenge.Move.GIVEN) or moves.has(Challenge.Move.MINE), "non le altre storie")
	assert_true(moves.has(Challenge.Move.RETURN) and moves.has(Challenge.Move.REFUSE))
	assert_eq(s.options()[0].claim.place, &"piazzetta", "'qui' è dove si parla")
	s.choose_option(s.options()[0], ctx, rng)
	assert_true(s.challenge.is_empty(), "dopo i particolari la sfida si chiude")


func test_typed_answer_goes_through_the_same_rules() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	var s := _start(giulia)
	assert_true(s.can_type())
	assert_true(s.say_text("L'ho trovato all'osteria ieri sera, era per terra", ctx, rng))
	assert_eq(s.last_claim.move, Challenge.Move.FOUND)
	var said := ClaimJudge.statements(giulia, ME, item)
	assert_eq(said.size(), 1)
	assert_eq(said[0].verb, &"said_found")
	assert_eq(said[0].place, &"osteria")
	assert_false(s.last_situation == &"sfida_indaga", "ha già detto dove e quando: non lo richiede")


func test_changing_story_the_next_day_is_caught() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	ClaimJudge.note(giulia, ME, item, Claim.make(Challenge.Move.FOUND, &"osteria"), true, ctx.total_hours())
	var before := giulia.trust_for(ME)
	var s := _start(giulia)
	s.say_text("Me l'ha dato Don Livio", ctx, rng)
	assert_true(s.npc_line.contains("un'altra storia"), s.npc_line)
	assert_true(giulia.trust_for(ME) < before, "e la fiducia scende")
	assert_true(s.challenge.is_empty(), "non fa altre domande")


func test_what_is_not_understood_is_asked_again_then_taken_as_a_refusal() -> void:
	var giulia := _mind("giulia")
	_give(&"don_livio")
	var s := _start(giulia)
	s.say_text("patate e cipolle", ctx, rng)
	assert_eq(s.last_situation, &"sfida_non_capisce")
	assert_false(s.challenge.is_empty(), "la domanda resta aperta")
	s.say_text("cipolle e patate", ctx, rng)
	assert_eq(int(s.challenge.get("refused", 1)), 1, "la seconda volta è un rifiuto")


func test_details_alone_continue_the_probed_story() -> void:
	var giulia := _mind("giulia")
	var item := _give(&"don_livio")
	_saw_theft(giulia, &"don_livio")
	var s := _start(giulia)
	s.say_text("l'ho trovato", ctx, rng)
	assert_eq(s.last_situation, &"sfida_indaga")
	s.say_text("in chiesa, stamattina", ctx, rng)
	assert_eq(s.last_claim.move, Challenge.Move.FOUND, "la storia è quella di prima")
	assert_eq(ClaimJudge.statements(giulia, ME, item)[0].place, &"chiesa")


func test_every_new_line_has_a_fallback() -> void:
	for why: StringName in [&"sfida_colto_contraddice", &"sfida_colto_versione", &"sfida_colto_io", &"sfida_colto_casa", &"sfida_colto_cero", &"sfida_non_ci_credo_su", &"sfida_vago", &"sfida_non_capisce"]:
		assert_true(ClaimJudge.LINES.has(why), String(why))


## Revisione 0.7: la Pina si chiama Pina (NpcDefinition.short_name), e una frase scritta
## che la nomina così, o "la bottegaia", o Giuseppina, parla di lei.
func test_pina_is_called_pina() -> void:
	var pina := NpcMind.from_definition(load("res://data/npcs/pina.tres"))
	assert_eq(pina.first_name(), "Pina")
	assert_eq(NpcMind.from_definition(load("res://data/npcs/rosa.tres")).first_name(), "Rosa")
	var l := PhraseReader.Lexicon.new()
	l.names = {&"rosa": "Rosa", &"pina": pina.first_name()}
	l.hour = 15.0
	for text: String in ["me l'ha data la Pina stamattina", "L'ho comprata da Pina", "me l'ha venduta Giuseppina", "me l'ha data la bottegaia"]:
		assert_eq(reader.read(text, l).who, &"pina", text)
	l.names = {&"rosa": "Rosa", &"pina": "Giuseppina"}
	assert_eq(reader.read("me l'ha data la Pina", l).who, &"pina", "anche con il nome lungo nel lessico")
	assert_eq(reader.read("una spina nel fianco, quella di Rosa", l).who, &"rosa", "'spina' non è la Pina")


## I nuovi della 0.7 (N5): il sindaco è "Aldo", non "Cav.", e si capisce "il sindaco".
func test_the_mayor_is_called_aldo() -> void:
	var aldo := NpcMind.from_definition(load("res://data/npcs/aldo.tres"))
	assert_eq(aldo.first_name(), "Aldo")
	assert_eq(NpcMind.from_definition(load("res://data/npcs/chiara.tres")).first_name(), "Chiara")
	var l := PhraseReader.Lexicon.new()
	l.names = {&"aldo": aldo.first_name(), &"chiara": "Chiara"}
	l.hour = 15.0
	assert_eq(reader.read("me l'ha dato il sindaco", l).who, &"aldo")
	assert_eq(reader.read("me l'ha data la maestra ieri", l).who, &"chiara")
	# per ogni scheda il nome corto è una parola vera, non un titolo
	for file in DirAccess.get_files_at("res://data/npcs/"):
		if file.ends_with(".tres"):
			var m := NpcMind.from_definition(load("res://data/npcs/" + file))
			assert_false(m.first_name().ends_with("."), "%s: %s" % [file, m.first_name()])
