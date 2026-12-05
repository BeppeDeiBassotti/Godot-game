extends TestCase
## "Chiedi di…" (sim/dialogue/ask_about.gd): l'abitante risponde su persone, posti e
## voci con quello che pensa e ricorda davvero, e il carattere decide cosa tace.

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
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	ctx.places[&"piazzetta"] = PlaceInfo.create(&"piazzetta", Vector3.ZERO)
	ctx.places[&"osteria"] = PlaceInfo.create(&"osteria", Vector3.ZERO, [], 11.0, 23.0)
	ctx.places[&"miniera"] = PlaceInfo.create(&"miniera", Vector3.ZERO)
	ctx.places[&"casa_rosa"] = PlaceInfo.create(&"casa_rosa", Vector3.ZERO, [], 0.0, 24.0, &"rosa")
	ctx.player_place = &"piazzetta"
	knowledge = PlayerKnowledge.new()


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


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float, source := Memory.Source.SEEN) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.source = source
	m.game_time = ctx.total_hours()
	return m


func _warm(m: NpcMind, amount: float = 40.0) -> void:
	m.relationship_with(ME).adjust_lasting(amount, amount)


# --- Righe ------------------------------------------------------------------------

func test_ask_menu_opens_people_and_places() -> void:
	var s := _start(_mind("giulia"))
	var kinds: Array = s.options().map(func(o: DialogueOption) -> int: return o.kind)
	assert_true(kinds.has(DialogueOption.Kind.OPEN_ASK), "c'è Chiedi di…")
	s.choose_option(DialogueOption.make(DialogueOption.Kind.OPEN_ASK, ""), ctx, rng)
	kinds = s.options().map(func(o: DialogueOption) -> int: return o.kind)
	assert_true(kinds.has(DialogueOption.Kind.OPEN_PEOPLE) and kinds.has(DialogueOption.Kind.OPEN_PLACES))
	assert_false(kinds.has(DialogueOption.Kind.OPEN_VERIFY), "senza voci sentite non c'è niente da farsi confermare")
	assert_eq(s.askable_places.size(), 3, "solo i posti con un nome che esistono qui")


func test_too_many_questions_wear_patience() -> void:
	var ernesto := _mind("ernesto")
	var s := _start(ernesto)
	var limit := AskAbout.patience(ernesto.personality)
	assert_true(limit < AskAbout.patience(_mind("rosa").personality), "il riservato ne sopporta meno")
	var before := s.suspicion()
	for i in limit:
		AskAbout.place(s, &"miniera", ctx, rng)
		assert_true(s.last_situation != &"chiedi_basta")
	assert_false(AskAbout.willing(s))
	AskAbout.place(s, &"miniera", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_basta")
	assert_true(s.suspicion() > before, "fa troppe domande")


# --- Persone ----------------------------------------------------------------------

func test_where_is_someone() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	ctx.npc_places[&"rosa"] = &"piazzetta"
	AskAbout.where(s, &"rosa", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_dove_qui")
	ctx.npc_places[&"rosa"] = &"casa_rosa"
	AskAbout.where(s, &"rosa", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_dove_casa")
	ctx.npc_places[&"rosa"] = &"osteria"
	var line := AskAbout.where(s, &"rosa", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_dove_posto")
	assert_true(line.contains("all'osteria"), line)
	assert_true(s.pending_facts.any(func(m: Memory) -> bool: return m.verb == &"asked_about" and m.object == &"rosa"))


func test_where_is_refused_to_armed_or_disliked() -> void:
	var giulia := _mind("giulia")
	ctx.npc_places[&"rosa"] = &"osteria"
	var s := _start(giulia)
	s.armed_stance = ArmedRules.Stance.WARY
	AskAbout.where(s, &"rosa", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_dove_tace", "a uno armato non dice dove trovare la gente")
	s.armed_stance = -1
	giulia.relationship_with(ME).adjust_lasting(-60.0, -60.0)
	AskAbout.where(s, &"rosa", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_rifiuto")


func test_bond_tells_the_real_bond() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	AskAbout.bond(s, &"bruno", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_legame_niente")
	giulia.relationship_with(&"ottavio").adjust_lasting(60.0, 40.0)
	AskAbout.bond(s, &"ottavio", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_legame_amico")
	giulia.relationship_with(&"ottavio").add_tag(Bonds.TAG_COUPLE)
	AskAbout.bond(s, &"ottavio", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_legame_coppia")


func test_crush_is_confided_only_to_a_friend() -> void:
	var giulia := _mind("giulia")
	giulia.relationship_with(&"ottavio").attraction = Bonds.CRUSH + 5.0
	var s := _start(giulia)
	AskAbout.bond(s, &"ottavio", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_legame_niente", "a un estraneo non lo dice")
	assert_eq(knowledge.rumors.memories.size(), 0)
	_warm(giulia)
	AskAbout.bond(s, &"ottavio", ctx, rng)
	if CharacterTraits.is_reserved(giulia.personality) or CharacterTraits.masks_feelings(giulia.personality):
		assert_eq(s.last_situation, &"chiedi_legame_niente")
	else:
		assert_eq(s.last_situation, &"chiedi_legame_cotta")
		assert_true(knowledge.rumors.knows("giulia|fancies|ottavio"), "adesso il giocatore lo sa")


func test_grudge_gives_the_reason_unless_reserved() -> void:
	var rosa := _mind("rosa")
	rosa.personality.traits = []
	rosa.personality.sociability = 70.0
	rosa.memory.add(_fact(&"bruno", &"insulted", &"rosa", -80.0))
	assert_true(rosa.regard_for(&"bruno") < MindMemory.GRUDGE)
	var s := _start(rosa)
	AskAbout.bond(s, &"bruno", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_legame_rancore")
	assert_true(knowledge.rumors.knows("bruno|insulted|rosa"), "il motivo è una voce che ora conosci")
	rosa.personality.traits = [&"riservato"]
	s = _start(rosa)
	AskAbout.bond(s, &"bruno", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_legame_tace", "chi è riservato certe cose se le tiene")


# --- Posti ------------------------------------------------------------------------

func test_place_answers_from_hours_fear_and_agenda() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	var line := AskAbout.place(s, &"osteria", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_posto_chiuso")
	assert_true(line.contains("11:00"), line)
	s.asked = 0
	ctx.hour = 12.0
	giulia.agenda.add(&"pranzo", "Pranzo all'osteria", [&"x"], ctx.total_hours() + 1.0, 1.0)
	giulia.agenda.entries[0]["place"] = "osteria"
	line = AskAbout.place(s, &"osteria", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_posto_vado")
	assert_true(line.contains("13:00"), line)
	var bad := _fact(&"ottavio", &"hit", &"giulia", -80.0)
	bad.place = &"miniera"
	giulia.memory.add(bad)
	AskAbout.place(s, &"miniera", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_posto_paura")


func test_place_tells_who_is_there() -> void:
	var giulia := _mind("giulia")
	ctx.npc_places[&"rosa"] = &"piazzetta"
	var s := _start(giulia)
	var line := AskAbout.place(s, &"piazzetta", ctx, rng)
	assert_eq(s.last_situation, &"chiedi_posto_chi")
	assert_true(line.contains("Rosa"), line)


# --- È vero che…? -----------------------------------------------------------------

func test_verify_confirms_what_was_seen() -> void:
	var rosa := _mind("rosa")
	rosa.memory.add(_fact(&"ottavio", &"stole", &"giulia", -40.0))
	var heard := _fact(&"ottavio", &"stole", &"giulia", -40.0, Memory.Source.HEARD)
	heard.reliability = 0.5
	heard.heard_from = &"giulia"
	knowledge.hear(heard)
	var s := _start(rosa)
	_warm(rosa)
	assert_eq(AskAbout.checkable(s).size(), 1)
	AskAbout.verify(s, heard, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_visto")
	assert_eq(knowledge.confirmed_by(heard.key()), [&"rosa"] as Array[StringName])
	assert_true(heard.reliability >= PlayerKnowledge.CONFIRMED_SEEN, "una voce confermata vale di più")
	assert_eq(AskAbout.checkable(s).size(), 0, "una volta per conversazione")
	var again := PlayerKnowledge.from_dict(knowledge.to_dict())
	assert_eq(again.confirmed_by(heard.key()).size(), 1, "le conferme si salvano")


func test_verify_puts_the_place_right() -> void:
	# la voce ha sbagliato posto (RumorDistortion): chi c'era lo corregge
	var rosa := _mind("rosa")
	var saw := _fact(&"ottavio", &"stole", &"giulia", -40.0)
	saw.place = &"osteria"
	rosa.memory.add(saw)
	var heard := _fact(&"ottavio", &"stole", &"giulia", -40.0, Memory.Source.HEARD)
	heard.place = &"miniera"
	heard.distorted.append(RumorDistortion.PLACE)
	heard.heard_from = &"giulia"
	knowledge.hear(heard)
	var s := _start(rosa)
	_warm(rosa)
	AskAbout.verify(s, heard, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_visto_altrove")
	assert_eq(heard.place, &"osteria")
	assert_eq(knowledge.confirmed_by(heard.key()), [&"rosa"] as Array[StringName])


func test_verify_names_the_real_culprit() -> void:
	# la voce dà la colpa alla persona sbagliata: chi ha visto dice chi è stato
	var rosa := _mind("rosa")
	rosa.memory.add(_fact(&"ottavio", &"stole", &"giulia", -40.0))
	var heard := _fact(&"don_livio", &"stole", &"giulia", -40.0, Memory.Source.HEARD)
	heard.reliability = 0.6
	heard.is_true = false
	heard.heard_from = &"giulia"
	knowledge.hear(heard)
	var s := _start(rosa)
	_warm(rosa)
	AskAbout.verify(s, heard, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_altro")
	assert_true(heard.reliability < 0.3, "la versione sbagliata regge molto meno")
	assert_true(knowledge.rumors.knows("ottavio|stole|giulia"), "adesso sai chi è stato")
	assert_eq(knowledge.confirmed_by("ottavio|stole|giulia"), [&"rosa"] as Array[StringName])


func test_verify_does_not_deny_another_theft_from_the_same_person() -> void:
	# Rosa ha visto Ottavio rubare a Giulia la settimana scorsa; la voce dice che ieri
	# è stato Don Livio: sono due fatti, lei non sa niente del secondo
	var rosa := _mind("rosa")
	var old := _fact(&"ottavio", &"stole", &"giulia", -40.0)
	old.game_time = 5.0
	rosa.memory.add(old)
	var heard := _fact(&"don_livio", &"stole", &"giulia", -40.0, Memory.Source.HEARD)
	heard.game_time = 150.0
	heard.reliability = 0.6
	heard.heard_from = &"giulia"
	knowledge.hear(heard)
	var s := _start(rosa)
	_warm(rosa)
	AskAbout.verify(s, heard, ctx, rng)
	assert_true(s.last_situation != &"chiedi_vero_altro", "non smentisce: %s" % s.last_situation)
	assert_almost(heard.reliability, 0.6, 0.001, "la voce vera non perde credito")


func test_verify_unknown_plants_a_doubt_in_the_curious() -> void:
	var heard := _fact(&"bruno", &"stole", &"carla", -40.0, Memory.Source.HEARD)
	knowledge.hear(heard)
	var ernesto := _mind("ernesto")
	ernesto.personality.curiosity = 20.0
	var s := _start(ernesto)
	AskAbout.verify(s, heard, ctx, rng)
	if s.last_situation == &"chiedi_vero_boh":
		assert_false(ernesto.memory.knows(heard.key()))
	var giulia := _mind("giulia")
	giulia.personality.curiosity = 80.0
	s = _start(giulia)
	AskAbout.verify(s, heard, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_pulce")
	assert_true(giulia.memory.knows(heard.key()), "una domanda è già mezza voce")
	assert_true(giulia.memory.find_by_key(heard.key()).reliability < heard.reliability)


func test_verify_defends_a_friend() -> void:
	var rosa := _mind("rosa")
	rosa.relationship_with(&"giulia").adjust_lasting(60.0, 40.0)
	var heard := _fact(&"giulia", &"stole", &"ottavio", -40.0, Memory.Source.HEARD)
	knowledge.hear(heard)
	var s := _start(rosa)
	AskAbout.verify(s, heard, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_difende")
	assert_false(rosa.memory.knows(heard.key()))


func test_verify_about_himself_admits_or_lies() -> void:
	var ottavio := _mind("ottavio")
	ottavio.personality.morality = 30.0
	var heard := _fact(&"ottavio", &"stole", &"rosa", -40.0, Memory.Source.HEARD)
	knowledge.hear(heard)
	var s := _start(ottavio)
	var o := DialogueOption.make(DialogueOption.Kind.VERIFY, "")
	o.memory = heard
	s.choose_option(o, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_nega")
	assert_true(s.suspicion() > 0.0, "si chiede come fai a saperlo")
	assert_eq(knowledge.confirmed_by(heard.key()).size(), 0)
	s = _start(ottavio)
	_warm(ottavio, 80.0)
	AskAbout.verify(s, heard, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_ammette", "a chi si fida lo ammette")
	var lie := _fact(&"ottavio", &"stole", &"giulia", -40.0, Memory.Source.HEARD)
	lie.is_true = false
	AskAbout.verify(s, lie, ctx, rng)
	assert_eq(s.last_situation, &"chiedi_vero_bugia")
