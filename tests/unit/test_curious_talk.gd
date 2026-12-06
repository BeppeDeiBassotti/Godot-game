extends TestCase
## Gli abitanti fanno domande al giocatore (CuriousTalk, PlayerStory, StoryHeard): la
## prima risposta diventa la verità, le domande personali vogliono confidenza, le
## risposte girano come voci e chi sente un'altra versione ne chiede conto.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio", &"michele": "Michele"}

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
	knowledge = PlayerKnowledge.new()  # conosce già tutti: niente presentazioni


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	m.intentions = IntentionBook.new()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES, null, knowledge)
	s.curious = {}
	s.curious_count = 0
	s.name_question = &""
	s.challenge = {}
	return s


## `m` chiede `q` (su `about`) in una conversazione nuova.
func _asked(m: NpcMind, q: StringName, about: StringName = &"") -> DialogueSession:
	var s := _start(m)
	s.npc_line = CuriousTalk.ask(s, {"q": q, "key": PlayerStory.key(q, about), "about": about}, ctx, rng)
	assert_true(s.is_asked() and s.can_type(), "è una domanda precisa: si può scrivere")
	return s


func _row(s: DialogueSession, answer: StringName) -> DialogueOption:
	for o in s.options():
		if o.kind == DialogueOption.Kind.CURIOUS and o.answer == answer:
			return o
	return null


func _answer(s: DialogueSession, answer: StringName) -> void:
	var o := _row(s, answer)
	assert_not_null(o, "c'è la riga %s" % answer)
	s.choose_option(o, ctx, rng)


# --- la verità ----------------------------------------------------------------------

func test_first_answer_becomes_the_truth_and_then_a_different_one_is_a_lie() -> void:
	var rosa := _mind("rosa")
	var s := _asked(rosa, &"origine")
	_answer(s, &"torino")
	assert_eq(String(knowledge.story[&"origine"]), "torino", "la prima risposta è la verità")
	assert_false(bool(rosa.story.told[&"origine"]["lie"]))
	var giulia := _mind("giulia")
	var s2 := _asked(giulia, &"origine")
	assert_true(_row(s2, &"torino").label.contains("la verità"), "la riga vera si riconosce")
	_answer(s2, &"milano")
	assert_true(bool(giulia.story.told[&"origine"]["lie"]), "a Giulia ha mentito")


func test_the_aunts_house_is_the_fixed_truth() -> void:
	var rosa := _mind("rosa")
	var s := _asked(rosa, &"motivo")
	assert_true(_row(s, &"zia").label.contains("la verità"))
	_answer(s, &"passaggio")
	assert_true(bool(rosa.story.told[&"motivo"]["lie"]), "dire di essere di passaggio è una bugia")


# --- confidenza e carattere ---------------------------------------------------------

func test_personal_questions_need_rapport() -> void:
	var rosa := _mind("rosa")
	rosa.story.told[&"motivo"] = {"a": "zia", "h": 0.0, "lie": false}
	var cold := _start(rosa)
	var r := rosa.relationship_with(ME)
	r.trust = -20.0
	r.affection = 0.0
	for c in CuriousTalk.candidates(cold, ctx.total_hours()):
		assert_eq(int(PlayerStory.question(c["q"])["step"]), 0, "da forestiero solo domande di superficie: %s" % c["q"])
	r.trust = 80.0
	r.affection = 60.0
	var qs := CuriousTalk.candidates(_start(rosa), ctx.total_hours()).map(func(c: Dictionary) -> StringName: return c["q"])
	assert_true(qs.has(&"famiglia") and qs.has(&"paura"), "in confidenza anche le domande personali: %s" % [qs])


func test_answers_matching_his_values_please_him() -> void:
	var livio := _mind("don_livio")
	livio.personality.values[&"fede"] = 95.0
	var before := livio.affection_for(ME)
	_answer(_asked(livio, &"fede"), &"si")
	var liked := livio.affection_for(ME) - before
	var livio2 := _mind("don_livio")
	livio2.personality.values[&"fede"] = 95.0
	var before2 := livio2.affection_for(ME)
	_answer(_asked(livio2, &"fede"), &"no")
	assert_true(liked > 0.0, "a messa ogni domenica: gli piace (%.1f)" % liked)
	assert_true(livio2.affection_for(ME) < before2, "non credente: gli dispiace")


func test_michele_never_asks() -> void:
	var michele := _mind("michele")
	var s := _start(michele)
	assert_eq(CuriousTalk.opening(s, ctx, rng), "")


func test_refusing_is_remembered_and_not_asked_again_soon() -> void:
	var rosa := _mind("rosa")
	_answer(_asked(rosa, &"origine"), CuriousTalk.MOVE_REFUSE)
	assert_true(rosa.story.told.has(&"origine") and not rosa.story.has_answer(&"origine"))
	var qs := CuriousTalk.candidates(_start(rosa), ctx.total_hours()).map(func(c: Dictionary) -> StringName: return c["q"])
	assert_false(qs.has(&"origine"), "non lo richiede subito")


# --- in mano ------------------------------------------------------------------------

func test_only_odd_things_in_hand_make_them_curious() -> void:
	assert_false(CuriousTalk.is_odd(ItemDefinition.find(&"mela")), "della mela non si chiede")
	assert_true(CuriousTalk.is_odd(ItemDefinition.find(&"accetta")), "dell'accetta sì")
	var axe := ctx.items.create(ItemDefinition.find(&"accetta"), ME)
	Inventory.transfer(axe, null, ctx.player.inventory, ME, 0.0)
	ctx.player.equip(axe, AgentState.SLOT_MAIN)
	var s := _start(_mind("ernesto"))
	s.armed_stance = -1
	var qs := CuriousTalk.candidates(s, ctx.total_hours()).map(func(c: Dictionary) -> StringName: return c["q"])
	assert_true(qs.has(&"in_mano"), "chiede dell'accetta: %s" % [qs])


func test_each_villager_has_his_own_interest_in_things() -> void:
	var flower := ItemDefinition.find(&"genziana")
	var apple := ItemDefinition.find(&"mela")
	assert_true(CuriousTalk.item_interest(_mind("rosa"), flower) >= CuriousTalk.INTEREST_FROM, "i fiori interessano a Rosa")
	assert_true(CuriousTalk.item_interest(_mind("ottavio"), flower) < CuriousTalk.INTEREST_FROM, "a Ottavio no")
	for id: String in ["rosa", "ernesto", "ottavio"]:
		assert_true(CuriousTalk.item_interest(_mind(id), apple) < CuriousTalk.INTEREST_FROM, "la mela non interessa a %s" % id)
	var g := ctx.items.create(flower, ME)
	Inventory.transfer(g, null, ctx.player.inventory, ME, 0.0)
	ctx.player.equip(g, AgentState.SLOT_MAIN)
	var s := _asked(_mind("rosa"), &"in_mano", &"genziana")
	assert_not_null(_row(s, &"regalo"), "per un fiore: un regalo?")
	assert_true(_row(s, &"difesa") == null, "un fiore non serve a difendersi")


# --- gusti --------------------------------------------------------------------------

func test_taste_questions_come_from_his_tastes_and_move_affection() -> void:
	var toni := _mind("toni")
	toni.story.told[&"motivo"] = {"a": "zia", "h": 0.0, "lie": false}
	var qs := CuriousTalk.candidates(_start(toni), ctx.total_hours()).map(func(c: Dictionary) -> StringName: return c["q"])
	assert_true(qs.has(&"formaggio") and qs.has(&"erba"), "Tóni chiede del formaggio e della roba che si fuma: %s" % [qs])
	var before := toni.affection_for(ME)
	_answer(_asked(toni, &"formaggio"), &"si")
	assert_true(toni.affection_for(ME) > before, "la pensate uguale: gli piaci di più")
	var toni2 := _mind("toni")
	var before2 := toni2.affection_for(ME)
	_answer(_asked(toni2, &"formaggio"), &"no")
	assert_true(toni2.affection_for(ME) < before2, "il formaggio non ti piace: scende")
	assert_eq(String(knowledge.story[&"formaggio"]), "si", "anche i gusti: la prima risposta è la verità")


func test_deep_questions_come_after_a_reflection() -> void:
	var livio := _mind("don_livio")
	var s := _asked(livio, &"paura")
	assert_true(s.npc_line.length() > String(PlayerStory.question(&"paura")["ask"]).length(), "prima una riflessione: " + s.npc_line)


# --- scrivere -----------------------------------------------------------------------

func test_written_answers_are_understood() -> void:
	var rosa := _mind("rosa")
	var s := _asked(rosa, &"origine")
	s.say_text("Vengo da Torino", ctx, rng)
	assert_eq(rosa.story.answer(&"origine"), "torino")
	rosa.relationship_with(ME).trust = 60.0
	var s2 := _asked(rosa, &"lavoro")
	s2.say_text("Faccio il falegname", ctx, rng)
	assert_eq(rosa.story.answer(&"lavoro"), "=il falegname", "una risposta libera resta com'è")
	assert_eq(PlayerStory.read_answer(&"opinione", "non mi piace per niente"), "male", "'non mi piace' non è 'piace'")
	assert_eq(PlayerStory.read_answer(&"fede", "sistemo la casa"), "", "'si' vale solo intero")


# --- voci ---------------------------------------------------------------------------

func test_answers_spread_and_contradictions_are_noticed() -> void:
	var rosa := _mind("rosa")
	var s := _asked(rosa, &"lavoro")
	_answer(s, &"cuoco")
	var said: Memory = null
	for m in s.take_facts():
		if m.verb == PlayerStory.VERB:
			said = m
	assert_not_null(said, "la risposta diventa un fatto che gira")
	assert_eq(MemoryText.describe(said, NAMES), "il forestiero dice di fare il cuoco")
	var giulia := _mind("giulia")
	giulia.story.told[&"lavoro"] = {"a": "artista", "h": 0.0, "lie": true}
	assert_true(PlayerStory.on_heard(giulia, said, 0.0), "a Giulia aveva detto un'altra cosa")
	assert_true(giulia.story.doubts.has(&"lavoro"))
	var s2 := _start(giulia)
	giulia.story.last_asked = -1.0
	var line := CuriousTalk.opening(s2, ctx, rng)
	assert_true(line.contains("cuoco") and line.contains("artista"), line)
	_answer(s2, CuriousTalk.DOUBT_ADMIT)
	assert_eq(giulia.story.answer(&"lavoro"), "cuoco", "ammette: adesso sa la versione che gira")
	assert_true(giulia.story.doubts.is_empty())


func test_who_heard_it_asks_if_it_is_true() -> void:
	var ottavio := _mind("ottavio")
	ottavio.story.heard[&"origine"] = "genova"
	var s := _asked(ottavio, &"origine")
	assert_true(s.npc_line.contains("Genova"), s.npc_line)


func test_badmouthing_someone_becomes_a_rumor() -> void:
	var rosa := _mind("rosa")
	var s := _asked(rosa, &"opinione", &"ernesto")
	_answer(s, &"male")
	var verbs := s.take_facts().map(func(m: Memory) -> StringName: return m.verb)
	assert_true(verbs.has(&"badmouthed"), "parlare male di Ernesto gira: %s" % [verbs])


# --- salvataggio --------------------------------------------------------------------

func test_story_survives_a_save() -> void:
	var rosa := _mind("rosa")
	_answer(_asked(rosa, &"origine"), &"torino")
	rosa.story.heard[&"lavoro"] = "cuoco"
	rosa.story.doubts.append(&"lavoro")
	var back := StoryHeard.from_dict(JSON.parse_string(JSON.stringify(rosa.story.to_dict())))
	assert_eq(back.answer(&"origine"), "torino")
	assert_eq(String(back.heard[&"lavoro"]), "cuoco")
	assert_true(back.doubts.has(&"lavoro"))
	var pk := PlayerKnowledge.from_dict(JSON.parse_string(JSON.stringify(knowledge.to_dict())))
	assert_eq(String(pk.story[&"origine"]), "torino")
