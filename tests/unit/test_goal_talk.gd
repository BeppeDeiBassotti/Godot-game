extends TestCase
## Gli obiettivi nel dialogo (sim/dialogue/goal_talk.gd): cosa racconta un NPC di
## quello che ha in ballo, l'oggetto che gli si porta, i favori, lo scopo di vita.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")

var mind: NpcMind
var ctx: WorldContext
var bag: Inventory
var items := ItemRegistry.new()


func _init() -> void:
	mind = NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	mind.voice = null  # qui si prova la logica, non la voce (test_voices.gd)
	mind.satisfaction = 70.0
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0
	ctx.items = items
	bag = Inventory.create(AgentState.PLAYER_ID, 20.0, 8)


func _start() -> DialogueSession:
	var s := DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, ctx.rng, {&"rosa": "Rosa"})
	s.player_inventory = bag
	return s


func _option(s: DialogueSession, kind: DialogueOption.Kind) -> DialogueOption:
	for o in s.options():
		if o.kind == kind:
			return o
	return null


func _befriend(trust: float) -> void:
	mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(0.0, trust)


func _ask_what_doing(s: DialogueSession) -> String:
	for c in s.available_choices():
		if c.id == &"cosa_fai":
			return s.choose(c, ctx, ctx.rng)
	return ""


func _wood() -> ItemInstance:
	return items.create(load("res://data/items/legna.tres"), AgentState.PLAYER_ID)


func test_what_are_you_doing_tells_the_goal() -> void:
	var s := _start()
	assert_false(_ask_what_doing(s).contains("legna per l'inverno"), "senza obiettivi risponde come sempre")
	mind.goals.start(&"legna_inverno", 1)
	s = _start()
	var line := _ask_what_doing(s)
	assert_true(line.contains("legna per l'inverno") and line.contains("far legna nel bosco"), line)


func test_reserved_keeps_troubles_to_himself_unless_he_trusts_you() -> void:
	assert_true(GoalTalk.is_reserved(mind), "Ernesto è riservato")
	var g := mind.goals.start(&"legna_inverno", 1)
	g.step = 1  # spaccarla: gli servono due ciocchi e non li ha
	var line := _ask_what_doing(_start())
	assert_false(line.contains("procurarmi"), "a uno sconosciuto non dice cosa gli manca: %s" % line)
	_befriend(60.0)
	line = _ask_what_doing(_start())
	assert_true(line.contains("legna"), "a chi si fida sì: %s" % line)
	assert_true(line.contains("procurarmi"), line)


func test_failure_is_told_by_the_talkative_and_hidden_by_the_reserved() -> void:
	var failed := Memory.new()
	failed.id = &"f"
	failed.subject = &"ernesto"
	failed.verb = &"gave_up_on"
	failed.object = &"legna_inverno"
	failed.game_time = ctx.total_hours()
	mind.memory.add(failed)
	assert_false(_ask_what_doing(_start()).contains("Non ce l'ho fatta"), "Ernesto se lo tiene")
	assert_true(GoalTalk.is_private_trouble(mind, failed), "e non lo va a raccontare in giro")
	mind.personality.sociability = 80.0
	mind.personality.traits.erase(&"riservato")  # riservato lo dice il tratto (CharacterTraits)
	assert_true(_ask_what_doing(_start()).contains("Non ce l'ho fatta"), "uno socievole lo racconta")
	assert_false(GoalTalk.is_private_trouble(mind, failed))


func test_rumors_skip_the_private_troubles_of_the_reserved() -> void:
	var failed := Memory.new()
	failed.id = &"f"
	failed.subject = &"ernesto"
	failed.verb = &"gave_up_on"
	failed.object = &"legna_inverno"
	failed.emotional_weight = -90.0
	mind.memory.memories.clear()
	mind.memory.add(failed)
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	var rng := seeded_rng()
	for i in 40:
		RumorExchange.tell(mind, rosa, rng)
	assert_false(rosa.memory.knows(failed.key()), "Ernesto non racconta di aver lasciato perdere")
	mind.personality.sociability = 90.0
	mind.personality.traits.erase(&"riservato")
	for i in 40:
		RumorExchange.tell(mind, rosa, rng)
	assert_true(rosa.memory.knows(failed.key()), "fosse un chiacchierone lo saprebbe tutto il paese")


func test_bringing_the_missing_item_helps_and_is_remembered() -> void:
	var g := mind.goals.start(&"legna_inverno", 1)
	g.step = 1
	Inventory.transfer(_wood(), null, mind.agent.inventory, &"ernesto", 0.0)
	mind.goals.plan(mind.agenda, mind.agent.inventory, ctx.total_hours())
	assert_eq(mind.agenda.entries[-1]["label"], "Tornare nel bosco per altra legna")
	assert_true(_option(_start(), DialogueOption.Kind.GIVE_ITEM) == null, "a mani vuote non c'è niente da portare")
	Inventory.transfer(_wood(), null, bag, AgentState.PLAYER_ID, 0.0)
	var s := _start()
	var give := _option(s, DialogueOption.Kind.GIVE_ITEM)
	assert_not_null(give, "con la legna in tasca compare la riga")
	var before := mind.trust_for(AgentState.PLAYER_ID)
	s.choose_option(give, ctx, ctx.rng)
	assert_eq(bag.count(&"legna"), 0)
	assert_eq(mind.agent.inventory.count(&"legna"), 2, "adesso ne ha due:")
	assert_true(mind.trust_for(AgentState.PLAYER_ID) > before, "si fida un po' di più")
	assert_true(s.take_facts().any(func(m: Memory) -> bool: return m.verb == &"gave"), "resta il fatto del regalo")
	assert_false(mind.agenda.entries.any(func(e: Dictionary) -> bool: return e["label"] == "Tornare nel bosco per altra legna"), "non deve più tornare nel bosco")
	mind.goals.plan(mind.agenda, mind.agent.inventory, ctx.total_hours())
	assert_eq(mind.agenda.entries[-1]["label"], "Spaccarla e accatastarla")


func test_favour_needs_rapport_then_becomes_a_goal_and_is_collected() -> void:
	var s := _start()
	s.view = DialogueSession.View.CHAT
	var ask := _option(s, DialogueOption.Kind.ASK_FAVOUR)
	assert_not_null(ask, "tra le chiacchiere si può chiedere il favore")
	s.choose_option(ask, ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GoalTalk.LINES[&"favore_no"], false), "a uno sconosciuto dice di no:")
	assert_true(mind.goals.open_goals().is_empty())
	_befriend(40.0)
	s = _start()
	s.view = DialogueSession.View.CHAT
	s.choose_option(_option(s, DialogueOption.Kind.ASK_FAVOUR), ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GoalTalk.LINES[&"favore_si"], false))
	var g := mind.goals.find(&"favore_verdura")
	assert_not_null(g, "il favore è diventato un suo obiettivo")
	assert_eq(g.about, AgentState.PLAYER_ID)
	s.view = DialogueSession.View.CHAT
	assert_true(_option(s, DialogueOption.Kind.ASK_FAVOUR) == null, "non glielo si chiede due volte")
	# lo fa: la voce d'agenda si chiude e i cavoli gli restano in tasca
	mind.goals.plan(mind.agenda, mind.agent.inventory, ctx.total_hours())
	var entry: Dictionary = mind.agenda.entries[-1]
	mind.agenda.note_progress(&"orto", float(entry["start"]), 1.0)
	for e in mind.agenda.resolve(Agenda.deadline(entry) + 0.1):
		mind.goals.on_resolved(e, mind.agent.inventory, items, 0.0)
	assert_eq(mind.agent.inventory.count(&"cavolo"), 2)
	s = _start()
	var collect := _option(s, DialogueOption.Kind.COLLECT_FAVOUR)
	assert_not_null(collect, "a favore finito compare la riga per ritirarlo")
	s.choose_option(collect, ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GoalTalk.LINES[&"favore_pronto"], false))
	assert_eq(bag.count(&"cavolo"), 2, "i cavoli passano al giocatore:")
	assert_true(_option(_start(), DialogueOption.Kind.COLLECT_FAVOUR) == null, "una volta sola")


func test_failed_favour_is_admitted() -> void:
	_befriend(40.0)
	var g := mind.give_goal(mind.favours[0], 1)
	g.about = AgentState.PLAYER_ID
	g.state = Goal.State.FAILED
	var s := _start()
	s.choose_option(_option(s, DialogueOption.Kind.COLLECT_FAVOUR), ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GoalTalk.LINES[&"favore_fallito"], false))
	assert_true(g.delivered)


func test_closed_favour_waits_for_the_player_then_leaves_the_book() -> void:
	_befriend(40.0)
	var g := mind.give_goal(mind.favours[0], 1)
	g.about = AgentState.PLAYER_ID
	g.state = Goal.State.FAILED
	var later := float(GoalBook.KEEP_CLOSED_DAYS + 20) * 24.0
	mind.goals.plan(mind.agenda, mind.agent.inventory, later)
	assert_true(mind.goals.goals.has(g), "un favore non ritirato non scade")
	ctx.day = GoalBook.KEEP_CLOSED_DAYS + 21
	var s := _start()
	assert_not_null(_option(s, DialogueOption.Kind.COLLECT_FAVOUR), "settimane dopo si può ancora passare a chiedere")
	g.delivered = true
	mind.goals.plan(mind.agenda, mind.agent.inventory, later + 24.0)
	assert_false(mind.goals.goals.has(g), "una volta ritirato esce dal libro come gli altri")


func test_life_goal_needs_more_rapport_from_the_reserved() -> void:
	var s := _start()
	s.view = DialogueSession.View.CHAT
	s.choose_option(_option(s, DialogueOption.Kind.LIFE_GOAL), ctx, ctx.rng)
	assert_eq(s.npc_line, LineGrammar.register(GoalTalk.LINES[&"scopo_vita_no"], false), "a uno sconosciuto non lo dice:")
	s.view = DialogueSession.View.CHAT
	assert_true(_option(s, DialogueOption.Kind.LIFE_GOAL) == null, "e nella stessa chiacchierata non si insiste")
	_befriend(60.0)
	s = _start()
	s.view = DialogueSession.View.CHAT
	s.choose_option(_option(s, DialogueOption.Kind.LIFE_GOAL), ctx, ctx.rng)
	assert_true(s.npc_line.contains("arrivare in fondo"), s.npc_line)
	assert_true(s.learned.has(&"scopo_ernesto"), "e il giocatore lo impara")
