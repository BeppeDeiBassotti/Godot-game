extends TestCase
## Coerenza dei dialoghi con quello che succede: come un abitante dice quello che fa
## (ActionTalk), le domande sull'attività in corso (ActivityTalk), le domande già fatte,
## le cose viste da vicino, le voci che tornano indietro a chi le ha dette.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const TOPICS: TopicBook = preload("res://data/dialogue/argomenti/ernesto.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}
const VILLAGERS := ["ernesto", "rosa", "don_livio", "giulia", "ottavio", "ines", "michele", "gigi", "pina", "nino", "aldo", "chiara", "ettore"]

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


func _do(m: NpcMind, action_id: StringName, arrived := true) -> void:
	for a in m.actions:
		if a.id == action_id:
			m.current = a
			m.current_target = a.target_place
			m.current_elapsed = 0.2 if arrived else 0.0
			return
	assert_true(false, "%s non ha l'azione %s" % [m.npc_id, action_id])


func _start(m: NpcMind, topics: TopicBook = null) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.voice.book, m.phrase_book, BASE], MENU, rng, NAMES, topics, knowledge)


func _row(s: DialogueSession, kind: DialogueOption.Kind) -> DialogueOption:
	for o in s.options():
		if o.kind == kind:
			return o
	return null


# --- Dirlo in prima persona ---------------------------------------------------------

func test_every_action_is_said_in_first_person() -> void:
	for id: String in VILLAGERS:
		var m := _mind(id)
		for a in m.actions:
			m.current = a
			m.current_target = &""
			m.current_elapsed = 0.2
			var clause := ActionTalk.clause(m)
			assert_false(clause.contains("("), "%s %s: %s" % [id, a.id, clause])
			assert_false(clause.begins_with("sto stare") or clause.contains("sto stando"), "%s %s: %s" % [id, a.id, clause])
			# niente terza persona in bocca a lui ("cucinare per lei e Nino")
			assert_false(clause.contains(" lei ") or clause.contains("farsi "), "%s %s: %s" % [id, a.id, clause])
			assert_true(ActionTalk.name(m) != "", "%s %s" % [id, a.id])


func test_on_the_way_is_not_doing_it_yet() -> void:
	var m := _mind("ernesto")
	_do(m, &"osteria", false)
	assert_eq(ActionTalk.clause(m), "sto andando all'osteria")
	m.current_elapsed = 0.3
	assert_eq(ActionTalk.clause(m), "sto bevendo un bicchiere")


func test_private_things_are_said_with_tact() -> void:
	var m := _mind("rosa")
	_do(m, &"gabinetto", false)
	m.current_target = &"casa_rosa"
	assert_eq(ActionTalk.clause(m), ActionTalk.ON_THE_WAY)
	m.current_elapsed = 0.1
	assert_true(ActionTalk.is_private(m))
	assert_false(ActionTalk.clause(m).contains("gabinetto"))


func test_at_mass_nobody_chats() -> void:
	var m := _mind("ernesto")
	_do(m, &"messa")
	assert_true(PlayerTalk.is_busy(m), "a messa si tace")
	m.current_elapsed = 0.0
	assert_false(PlayerTalk.is_busy(m), "per strada verso la chiesa si può parlare")


func test_greeting_is_never_goodnight() -> void:
	for hour: float in [0.5, 3.0, 22.0, 23.5]:
		assert_eq(PlayerTalk.greeting_for_hour(hour), "Buonasera", "alle %s" % hour)
	assert_eq(PlayerTalk.greeting_for_hour(9.0), "Buongiorno")


# --- Domande sull'attività ------------------------------------------------------------

func test_question_about_what_he_is_doing_now() -> void:
	var m := _mind("ernesto")
	_do(m, &"orto")
	var s := _start(m)
	var o := _row(s, DialogueOption.Kind.ACTIVITY)
	assert_true(o != null, "chi zappa si sente chiedere dell'orto")
	assert_eq(o.label, "Come va l'orto?")
	assert_false(o.asked)
	s.choose_option(o, ctx, rng)
	assert_eq(s.last_situation, &"attivita_orto")
	assert_true(_row(s, DialogueOption.Kind.ACTIVITY).asked, "dopo resta in grigio")
	s.choose_option(_row(s, DialogueOption.Kind.ACTIVITY), ctx, rng)
	assert_eq(s.last_situation, &"ripetuto", "chiesta due volte: gliel'ha già detto")


func test_no_activity_question_on_the_way_or_for_private_things() -> void:
	var m := _mind("ernesto")
	_do(m, &"orto", false)
	assert_true(_row(_start(m), DialogueOption.Kind.ACTIVITY) == null, "non è ancora nell'orto")
	_do(m, &"lavarsi")
	assert_true(_row(_start(m), DialogueOption.Kind.ACTIVITY) == null)


func test_every_activity_question_has_question_and_answer() -> void:
	for action: String in ActivityTalk.QUESTIONS:
		var row: Array = ActivityTalk.QUESTIONS[action]
		assert_eq(row.size(), 2, action)
		assert_true(String(row[0]).ends_with("?"), action)


# --- La domanda sull'intaglio ---------------------------------------------------------

func _has_topic(s: DialogueSession, id: StringName) -> bool:
	for t in s.available_topics():
		if t.id == id:
			return true
	return false


func test_carving_question_needs_carving_or_having_seen_the_bench() -> void:
	var m := _mind("ernesto")
	_do(m, &"orto")
	assert_false(_has_topic(_start(m, TOPICS), &"e_legno"), "zappa, e il banco il giocatore non l'ha mai visto")
	_do(m, &"intagliare")
	var s := _start(m, TOPICS)
	assert_true(_has_topic(s, &"e_legno"), "sta intagliando: si vede")
	assert_true(_row(s, DialogueOption.Kind.ACTIVITY) == null, "la domanda scritta a mano vale per quella generica")
	_do(m, &"orto")
	knowledge.see(PlayerKnowledge.thing_id(&"intagliare", &"casa_ernesto"), 10.0)
	assert_true(_has_topic(_start(m, TOPICS), &"e_legno"), "ha visto il banco da vicino")


func test_seen_things_survive_a_save() -> void:
	assert_true(knowledge.see(&"intagliare@casa_ernesto", 12.0))
	assert_false(knowledge.see(&"intagliare@casa_ernesto", 13.0), "la seconda volta non è nuova")
	var back := PlayerKnowledge.from_dict(JSON.parse_string(JSON.stringify(knowledge.to_dict())))
	assert_true(back.has_seen_any([&"intagliare@casa_ernesto"]))


# --- Domande già fatte ----------------------------------------------------------------

func test_asked_topics_are_marked_and_go_last() -> void:
	var m := _mind("ernesto")
	var s := _start(m, TOPICS)
	var first := _row(s, DialogueOption.Kind.TOPIC)
	assert_false(first.asked)
	s.choose_option(first, ctx, rng)
	s.view = DialogueSession.View.ROOT
	var rows: Array[DialogueOption] = []
	for o in s.options():
		if o.kind == DialogueOption.Kind.TOPIC:
			rows.append(o)
	var seen_asked := false
	for o in rows:
		if o.asked:
			seen_asked = true
		else:
			assert_false(seen_asked, "le domande nuove vengono prima di quelle già fatte")
	for o in rows:
		if o.topic == first.topic:
			assert_true(o.asked, "la domanda fatta resta, in grigio")


# --- Voci che tornano indietro ----------------------------------------------------------

func _rumor() -> Memory:
	var m := Memory.new()
	m.subject = &"ottavio"
	m.verb = &"stole"
	m.object = &"giulia"
	m.emotional_weight = -40.0
	m.source = Memory.Source.HEARD
	m.heard_from = &"giulia"
	m.game_time = ctx.total_hours()
	return m


func test_no_circular_confirmation_of_what_the_player_said() -> void:
	var m := _mind("rosa")
	m.relationship_with(ME).adjust_lasting(60.0, 60.0)
	var rumor := _rumor()
	knowledge.hear(rumor)
	var s := _start(m)
	# gliela racconta finché ci crede (il seme è fisso)
	m.memory.add(rumor.retold(ME, 0.0, rng))
	for c in AskAbout.checkable(s):
		assert_true(c.key() != rumor.key(), "non può confermare quello che sa solo dal giocatore")
	assert_eq(s.hear_rumor(rumor, ctx, rng) != "", true)
	assert_eq(s.last_situation, &"voce_da_te", "gliel'ha già detto lui: non 'lo sapevo già'")


# --- Frasi sue prima di quelle comuni -----------------------------------------------------

func test_own_voice_comes_before_common_lines_without_repeating() -> void:
	var m := _mind("nino")
	var said := {}
	var previous := ""
	for i in 12:
		var line := PhraseBook.pick([m.voice.book, m.phrase_book, BASE], &"chiacchiera", m, 10.0, rng)
		assert_true(line != null)
		assert_eq(line.npc_id, &"nino", "un bambino non dice le frasi del paesano qualunque: %s" % line.text)
		assert_true(line.text != previous, "due volte di fila: %s" % line.text)
		previous = line.text
		said[line.text] = true
		m.recent_lines.append(StringName(line.text))
		if m.recent_lines.size() > PlayerTalk.MEMORY_OF_LINES:
			m.recent_lines.pop_front()
	assert_true(said.size() >= 2)
