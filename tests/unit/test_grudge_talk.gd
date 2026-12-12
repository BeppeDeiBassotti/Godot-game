extends TestCase
## I rancori nel dialogo (sim/dialogue/grudge_talk.gd): scuse, motivo dei rifiuti,
## favori e porta che leggono la stima.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")

var mind: NpcMind
var ctx: WorldContext


func _init() -> void:
	mind = NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	mind.voice = null  # qui si prova la logica, non la voce (test_voices.gd)
	mind.satisfaction = 70.0
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()


func _start(at_door := false) -> DialogueSession:
	var s := DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, ctx.rng, {&"rosa": "Rosa"})
	s.player_inventory = Inventory.create(AgentState.PLAYER_ID, 20.0, 8)
	s.at_door = at_door
	return s


func _option(s: DialogueSession, kind: DialogueOption.Kind) -> DialogueOption:
	for o in s.options():
		if o.kind == kind:
			return o
	return null


func _wrong(verb: StringName, weight: float) -> Memory:
	var m := Memory.new()
	m.subject = AgentState.PLAYER_ID
	m.verb = verb
	m.object = mind.npc_id
	m.emotional_weight = weight
	mind.memory.add(m)
	return m


func test_no_apology_to_offer_without_a_wrong() -> void:
	assert_true(_option(_start(), DialogueOption.Kind.APOLOGIZE) == null)


func test_apology_for_a_small_wrong_works_once() -> void:
	mind.personality.grudge = 50.0  # rancore come tutti: qui si prova la regola delle scuse
	_wrong(&"insulted", -40.0)
	var before := mind.regard_for(AgentState.PLAYER_ID)
	var s := _start()
	var sorry := _option(s, DialogueOption.Kind.APOLOGIZE)
	assert_not_null(sorry, "c'è un torto: si può chiedere scusa")
	s.choose_option(sorry, ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GrudgeTalk.LINES[&"scuse_accettate"], false))
	var after := mind.regard_for(AgentState.PLAYER_ID)
	assert_true(after > before + 5.0 and after < 0.0, "va meglio ma non è tutto a posto: %.1f -> %.1f" % [before, after])
	assert_true(_option(_start(), DialogueOption.Kind.APOLOGIZE) == null, "per lo stesso torto non ci si scusa due volte")
	_wrong(&"insulted", -40.0)
	assert_not_null(_option(_start(), DialogueOption.Kind.APOLOGIZE), "se lo rifai, c'è di nuovo da scusarsi")


func test_apology_for_a_grave_wrong_is_worth_little() -> void:
	var m := _wrong(&"stole_from", -60.0)
	var s := _start()
	s.choose_option(_option(s, DialogueOption.Kind.APOLOGIZE), ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GrudgeTalk.LINES[&"scuse_fredde"], false))
	assert_true(m.salience > 0.6, "un furto non si cancella con due parole: %.2f" % m.salience)


func test_a_grudge_refuses_the_favour_and_says_why() -> void:
	mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(0.0, 20.0)
	var s := _start()
	s.view = DialogueSession.View.CHAT
	var ask := _option(s, DialogueOption.Kind.ASK_FAVOUR)
	assert_true(s.rapport() >= ask.favour.min_rapport, "senza torti glielo farebbe")
	_wrong(&"insulted", -40.0)
	assert_true(s.rapport() < ask.favour.min_rapport, "il torto abbassa l'intesa")
	s.choose_option(ask, ctx, ctx.rng)
	assert_true(s.npc_line.contains("mi ha insultato"), s.npc_line)
	assert_true(mind.goals.find(ask.favour.id) == null)


func test_a_stranger_is_refused_without_a_grudge_line() -> void:
	var s := _start()
	s.view = DialogueSession.View.CHAT
	s.choose_option(_option(s, DialogueOption.Kind.ASK_FAVOUR), ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GoalTalk.LINES[&"favore_no"], false))


func test_the_door_stays_shut_and_he_says_why() -> void:
	mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(20.0, 20.0)
	assert_eq(VisitRules.decide(mind, AgentState.PLAYER_ID, 10.0), VisitRules.Answer.LET_IN, "a un amico apre")
	_wrong(&"stole_from", -60.0)
	_wrong(&"entered_home", -60.0)
	assert_eq(VisitRules.decide(mind, AgentState.PLAYER_ID, 10.0), VisitRules.Answer.REFUSE, "dopo quello che ha fatto, no")
	var s := _start(true)
	s.choose_option(_option(s, DialogueOption.Kind.ASK_ENTER), ctx, ctx.rng)
	assert_true(s.npc_line.contains("mi ha derubato") or s.npc_line.contains("mi è entrato in casa"), s.npc_line)


## Le scuse si offrono solo quando sono dovute: un torto vero, fatto a lui.
func test_no_apology_for_what_was_not_a_wrong_to_him() -> void:
	# un'arma vista addosso, troppe domande, un sospetto: non sono torti da farsi perdonare
	_wrong(&"came_armed", -40.0)
	_wrong(&"asked_about", -30.0)
	_wrong(&"missing_item", -40.0)
	# un pugno a Rosa l'ha visto, ma le scuse le deve a lei, non a lui
	var to_rosa := _wrong(&"hit", -60.0)
	to_rosa.object = &"rosa"
	# una voce falsa su di lui: il giocatore non l'ha fatto davvero
	var rumor := _wrong(&"stole_from", -60.0)
	rumor.source = Memory.Source.HEARD
	rumor.is_true = false
	mind.memory.version += 1
	assert_true(mind.regard_for(AgentState.PLAYER_ID) < MindMemory.GRUDGE, "ce l'ha col giocatore, eppure...")
	assert_true(_option(_start(), DialogueOption.Kind.APOLOGIZE) == null, "...non c'è niente di cui scusarsi con lui")


func test_apology_is_owed_for_a_break_in_at_his_home() -> void:
	var m := _wrong(&"picked_lock", -15.0)
	m.object = &"casa_ernesto"
	m.place = mind.home_place
	assert_not_null(_option(_start(), DialogueOption.Kind.APOLOGIZE), "ha armeggiato con la serratura di casa sua")


func test_apology_is_owed_for_a_true_wrong_he_heard_about() -> void:
	var m := _wrong(&"stole_from", -60.0)
	m.source = Memory.Source.HEARD
	m.heard_from = &"rosa"
	assert_not_null(_option(_start(), DialogueOption.Kind.APOLOGIZE), "lo sa da Rosa, ed è vero: le scuse sono dovute")
	var s := _start()
	s.choose_option(_option(s, DialogueOption.Kind.APOLOGIZE), ctx, ctx.rng)
	assert_true(m.apologized, "le scuse vanno a quel torto")


## Ogni torto che si può farsi perdonare (e gli altri torti del giocatore che pesano) ha
## le sue parole: niente "ha fatto quello che ha fatto" quando il motivo c'è (revisione 0.7).
func test_every_wrong_has_words() -> void:
	for verb: StringName in MindMemory.APOLOGY_VERBS:
		assert_true(GrudgeTalk.TO_YOUR_FACE.has(verb), "manca il motivo per %s" % verb)
	# e i torti del giocatore che non si scusano ma pesano lo stesso
	for verb: StringName in [&"came_armed", &"shots_fired", &"carries_item_of", &"opened_window", &"suspected",
			&"told_off", &"turned_down", &"let_down", &"flirted_with", &"made_jealous", &"passed_on", &"killed"]:
		assert_true(GrudgeTalk.TO_YOUR_FACE.has(verb), "manca il motivo per %s" % verb)
