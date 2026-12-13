extends TestCase
## Indizi nel mondo (scheda 18, S3): gli eventi che il giocatore vive già diventano
## indizi (ClueBook), la testimonianza con "Chiedi di…" (SecretSlip), la pagina
## "Segreti" del taccuino.

const S := preload("res://tools/segreti/_base.gd")
const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia"}

var ctx: WorldContext
var rng: RandomNumberGenerator
var knowledge: PlayerKnowledge
var catalog: SecretCatalog
var secret: Secret


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	ctx.places[&"piazzetta"] = PlaceInfo.create(&"piazzetta", Vector3.ZERO)
	ctx.player_place = &"piazzetta"
	secret = S.secret(&"contrabbando", &"ernesto", {
		"title": "Ernesto porta fuori i cristalli", "vague_title": "Ernesto di notte va alla miniera",
		"fact_verb": &"cooks_drugs", "fact_object": &"cristalli",
		"vague_as": ["{chi} di notte traffica qualcosa su alla miniera"],
	}, [
		S.item(&"registro", &"lettera_ines", 40.0, "Una lettera che parla di quella notte.", true),
		S.place(&"lanterna", &"lanterna@miniera", &"miniera", 30.0, "Una lanterna accesa all'imbocco.", {"hours": Vector2(22.0, 5.0)}),
		S.testimony(&"dice_rosa", &"rosa", 35.0, "Rosa dice che Ernesto di notte sale alla miniera."),
	])
	catalog = SecretCatalog.new()
	catalog.add(secret)
	knowledge = PlayerKnowledge.new()
	knowledge.catalog = catalog


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _knows(m: NpcMind) -> void:
	m.memory.add(secret.fact_memory(1.0).retold(&"giulia", 0.0, rng))


func test_found_item_is_a_clue_once() -> void:
	assert_true(knowledge.found_item(&"lettera_ines", 5.0))
	assert_true(knowledge.has_clue(&"registro"))
	assert_eq(knowledge.fresh_clues, [&"registro"] as Array[StringName], "pronto per l'avviso a schermo")
	knowledge.fresh_clues.clear()
	knowledge.found_item(&"lettera_ines", 6.0)
	assert_eq(knowledge.fresh_clues.size(), 0, "la seconda volta non è nuovo")
	knowledge.found_item(&"patata", 6.0)
	assert_eq(knowledge.clues.size(), 1, "un oggetto qualunque non è un indizio")


func test_place_clue_only_in_its_hours() -> void:
	knowledge.see(&"lanterna@miniera", 2 * 24.0 + 12.0)
	assert_false(knowledge.has_clue(&"lanterna"), "di giorno la lanterna è spenta")
	knowledge.see(&"lanterna@miniera", 2 * 24.0 + 23.0)
	assert_true(knowledge.has_clue(&"lanterna"), "di notte sì, anche se il posto l'aveva già visto")
	assert_eq(SecretRules.level(knowledge, secret), SecretRules.Level.SUSPECT)


## Esaminare l'oggetto (world/indizio.gd, tasto E): di giorno la pagina non dice niente,
## di notte dice l'indizio e lo segna nel taccuino, la seconda volta "già nel taccuino".
## L'indizio appena trovato non fa anche l'avviso: lo dice già la pagina.
func test_examining_the_object_shows_the_clue_page() -> void:
	var day := ClueBook.examine(knowledge, &"lanterna@miniera", 2 * 24.0 + 12.0)
	assert_false(knowledge.has_clue(&"lanterna"))
	assert_eq(String(day["footer"]), "", "niente da segnare")
	var night := ClueBook.examine(knowledge, &"lanterna@miniera", 2 * 24.0 + 23.0)
	assert_true(knowledge.has_clue(&"lanterna"))
	assert_eq((night["rows"] as Array).size(), 1)
	assert_eq(String(night["rows"][0]), catalog.clue(&"lanterna").note, "la riga del taccuino")
	assert_true(String(night["footer"]).begins_with("Segnato"))
	assert_eq(knowledge.fresh_clues.size(), 0, "niente avviso doppio")
	var again := ClueBook.examine(knowledge, &"lanterna@miniera", 2 * 24.0 + 23.5)
	assert_true(String(again["footer"]).begins_with("È già"))


func test_hearing_the_fact_is_a_suspicion() -> void:
	knowledge.hear(secret.fact_memory(3.0).retold(&"rosa", 0.0, rng))
	assert_true(knowledge.has_clue(Clue.heard_id(secret.id)))
	assert_eq(SecretRules.level(knowledge, secret), SecretRules.Level.SUSPECT, "sentito dire: un sospetto")
	var other := Memory.new()
	other.subject = &"rosa"
	other.verb = &"stole"
	other.object = &"patata"
	knowledge.hear(other)
	assert_eq(knowledge.clues.size(), 1)


func test_who_knows_may_let_it_slip() -> void:
	var rosa := _mind("rosa")
	assert_true(SecretSlip.pick(rosa, &"ernesto", knowledge, catalog) == null, "non ne sa niente")
	_knows(rosa)
	rosa.relationship_with(&"ernesto").affection = -10.0
	rosa.relationship_with(ME).affection = 50.0
	assert_eq(SecretSlip.pick(rosa, &"ernesto", knowledge, catalog), secret)
	assert_true(SecretSlip.pick(rosa, &"giulia", knowledge, catalog) == null, "solo chiedendo di lui")
	# a chi non stima non dice niente
	rosa.relationship_with(ME).affection = -30.0
	assert_true(SecretSlip.pick(rosa, &"ernesto", knowledge, catalog) == null)
	# un amico di Ernesto lo copre, a meno di volerti proprio bene o di aver bevuto
	rosa.relationship_with(ME).affection = 25.0
	rosa.relationship_with(&"ernesto").affection = 60.0
	assert_true(SecretSlip.pick(rosa, &"ernesto", knowledge, catalog) == null, "lo copre")
	rosa.relationship_with(ME).affection = 50.0
	assert_eq(SecretSlip.pick(rosa, &"ernesto", knowledge, catalog), secret, "ma è una pettegola: a chi stima lo dice lo stesso")
	rosa.relationship_with(ME).affection = 25.0
	for i in 3:
		SubstanceRules.take(rosa.agent.condition, &"grappa", 0.0)
	assert_eq(SecretSlip.pick(rosa, &"ernesto", knowledge, catalog), secret, "il vino scioglie la lingua")
	# chi c'è dentro non parla mai
	var ernesto := _mind("ernesto")
	ernesto.relationship_with(ME).affection = 90.0
	assert_true(SecretSlip.pick(ernesto, &"ernesto", knowledge, catalog) == null)


func test_ask_about_gives_the_testimony() -> void:
	var rosa := _mind("rosa")
	_knows(rosa)
	rosa.relationship_with(&"ernesto").affection = -10.0
	rosa.relationship_with(ME).adjust_lasting(60.0, 60.0)
	var s := DialogueSession.start(rosa, ctx, [rosa.phrase_book, BASE], MENU, rng, NAMES, null, knowledge)
	var text := AskAbout.bond(s, &"ernesto", ctx, rng)
	assert_eq(s.last_situation, SecretSlip.SITUATION)
	assert_true(text.contains("traffica qualcosa"), text)
	assert_true(knowledge.has_clue(&"dice_rosa"), "l'indizio scritto per lei")
	assert_false(text.contains("{") or text.contains("<<"), text)
	# la seconda volta non lo ripete
	AskAbout.bond(s, &"ernesto", ctx, rng)
	assert_true(s.last_situation != SecretSlip.SITUATION)


func test_notebook_secrets_page() -> void:
	assert_eq(Notebook.secrets(knowledge, catalog, NAMES).size(), 0, "niente finché non sospetti")
	knowledge.see(&"lanterna@miniera", 23.0)
	var rows := Notebook.secrets(knowledge, catalog, NAMES)
	assert_eq(rows.size(), 1)
	assert_eq(String(rows[0]["title"]), "Ernesto di notte va alla miniera", "titolo vago finché è un sospetto")
	assert_eq(String(rows[0]["level_name"]), "sospetto")
	assert_eq((rows[0]["clues"] as Array).size(), 1)
	knowledge.found_item(&"lettera_ines", 30.0)
	knowledge.find_clue(Clue.confessed_id(secret.id), 31.0)
	var carried: Array[StringName] = [&"lettera_ines"]
	rows = Notebook.secrets(knowledge, catalog, NAMES, carried)
	assert_eq(String(rows[0]["title"]), "Ernesto porta fuori i cristalli")
	assert_eq(int(rows[0]["level"]), SecretRules.Level.PROOF)
	var notes := rows[0]["clues"] as Array
	assert_eq(notes.size(), 3)
	assert_true(String(notes[0]["note"]).contains("Ernesto"), "la più recente in cima: gliel'ha detto lui")
	assert_true(notes.any(func(c: Dictionary) -> bool: return bool(c["proof"])))


func test_real_catalog_item_clue() -> void:
	var k := PlayerKnowledge.new()
	k.found_item(&"lettera_licenziamento", 1.0)
	assert_true(k.has_clue(&"lettera_licenziamento@promozione_finta"), "la lettera è un indizio su Giulia")
	var rows := Notebook.secrets(k, SecretCatalog.shared(), NAMES)
	assert_eq(rows.size(), 1)
	assert_eq(String(rows[0]["title"]), "Il lavoro di Giulia")
