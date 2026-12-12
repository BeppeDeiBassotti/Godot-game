extends TestCase
## Le missioni (sim/quests, QuestTalk, docs/sistemi/missioni.md) con la prima, i porcini
## di Tóni: la propone solo con affetto +5, si accetta o si lascia stare, i passi si
## vedono fatti o da fare, i falsi porcini non valgono, la consegna dà la toma, il
## registro si salva. E senza la guida della biblioteca i funghi non hanno nome.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const P := AgentState.PLAYER_ID
const QUEST := &"porcini_toni"

var ctx: WorldContext
var player: AgentState
var knowledge: PlayerKnowledge
var toni: NpcMind


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(P)
	ctx.player = player
	ctx.ordinances = OrdinanceBook.new()
	ctx.ordinances.post(load("res://data/ordinanze/%s.tres" % Ordinances.PERMIT))
	ctx.quests = QuestLog.new()
	ctx.quest_defs = QuestRules.load_all()
	knowledge = PlayerKnowledge.new()
	knowledge.meet(&"toni", 0.0)
	toni = NpcMind.from_definition(load("res://data/npcs/toni.tres"))
	toni.voice = null


func _def() -> QuestDefinition:
	return ctx.quest_defs[QUEST]


func _talk() -> DialogueSession:
	var s := DialogueSession.start(toni, ctx, [toni.phrase_book, BASE], MENU, ctx.rng, {}, null, knowledge)
	s.name_question = &""
	return s


func _row(s: DialogueSession, kind: DialogueOption.Kind) -> DialogueOption:
	for o in s.options():
		if o.kind == kind:
			return o
	return null


func _give(id: StringName, n := 1) -> void:
	for i in n:
		Inventory.transfer(ctx.items.create(ItemDefinition.find(id), P), null, player.inventory, P, 0.0)


func _fond(points: float) -> void:
	toni.relationship_with(P).affection = points


func test_the_quest_is_data() -> void:
	var def := _def()
	assert_not_null(def, "data/missioni/porcini_toni.tres")
	assert_eq(def.giver, &"toni")
	assert_almost(def.min_affection, 5.0)
	assert_eq(def.reward_items.size(), 1)
	assert_not_null(ItemDefinition.find(&"toma_margaro"), "la ricompensa esiste")
	assert_not_null(ItemDefinition.find(MushroomLore.GUIDE_ITEM), "la guida della biblioteca esiste")
	assert_true(def.objective(&"patentino").optional, "il patentino è facoltativo: senza si rischia la multa")


func test_offered_only_with_affection_five() -> void:
	_fond(4.0)
	assert_true(null == _row(_talk(), DialogueOption.Kind.QUEST_ASK), "a +4 ancora niente")
	_fond(5.0)
	assert_not_null(_row(_talk(), DialogueOption.Kind.QUEST_ASK), "a +5 te la propone")
	var stranger := PlayerKnowledge.new()
	stranger.knows_everyone = false
	assert_false(QuestRules.can_offer(_def(), toni, ctx.quests, stranger), "chi non conosci non ti chiede niente")


func test_accept_or_refuse() -> void:
	_fond(20.0)
	var s := _talk()
	s.choose_option(_row(s, DialogueOption.Kind.QUEST_ASK), ctx, ctx.rng)
	assert_true(s.npc_line.contains("porcini"), "spiega cosa gli serve: " + s.npc_line)
	assert_not_null(_row(s, DialogueOption.Kind.QUEST_NO))
	s.choose_option(_row(s, DialogueOption.Kind.QUEST_NO), ctx, ctx.rng)
	assert_eq(ctx.quests.state(QUEST), QuestLog.State.NONE, "lasciata stare: si può richiedere")
	s = _talk()
	s.choose_option(_row(s, DialogueOption.Kind.QUEST_ASK), ctx, ctx.rng)
	s.choose_option(_row(s, DialogueOption.Kind.QUEST_YES), ctx, ctx.rng)
	assert_true(ctx.quests.is_active(QUEST))
	var again := _talk()
	assert_true(null == _row(again, DialogueOption.Kind.QUEST_ASK), "non la ripropone")
	assert_not_null(_row(again, DialogueOption.Kind.QUEST_TURN_IN), "ma ci si torna sopra")


func test_steps_and_turn_in() -> void:
	_fond(20.0)
	ctx.quests.start(QUEST, 0.0)
	var now := ctx.total_hours()
	var rows := QuestRules.progress(_def(), ctx.quests, player, knowledge, ctx.ordinances, now)
	assert_eq(rows.size(), 4)
	for r in rows:
		assert_false(bool(r["done"]), "all'inizio niente è fatto: " + String(r["text"]))
	# senza la guida e con un porcino solo: ti ricorda cosa manca
	_give(&"porcino")
	var s := _talk()
	s.choose_option(_row(s, DialogueOption.Kind.QUEST_TURN_IN), ctx, ctx.rng)
	assert_true(ctx.quests.is_active(QUEST), "non è pronta")
	# un falso porcino: lo riconosce
	_give(&"porcino_malefico")
	s = _talk()
	s.choose_option(_row(s, DialogueOption.Kind.QUEST_TURN_IN), ctx, ctx.rng)
	assert_true(s.npc_line.to_lower().contains("porcino malefico"), "lo chiama col suo nome: " + s.npc_line)
	# la guida (presa in mano una volta) e altri due porcini di tipo diverso
	knowledge.found_item(MushroomLore.GUIDE_ITEM, 1.0)
	_give(&"porcino_nero")
	_give(&"porcino_estivo")
	assert_true(QuestRules.ready(_def(), player, knowledge, ctx.ordinances, now), "il patentino non serve per consegnare")
	var before := toni.affection_for(P)
	s = _talk()
	s.choose_option(_row(s, DialogueOption.Kind.QUEST_TURN_IN), ctx, ctx.rng)
	assert_true(ctx.quests.is_done(QUEST), "finita")
	assert_eq(player.inventory.count(&"toma_margaro"), 1, "la toma")
	assert_eq(QuestRules.count_items(player.inventory, _def().items_objective().item_ids), 0, "i porcini li ha presi lui")
	assert_eq(player.inventory.count(&"porcino_malefico"), 1, "quello sbagliato resta a te")
	assert_eq(toni.agent.inventory.count(&"porcino"), 1)
	assert_true(toni.affection_for(P) > before, "gli fa piacere")
	assert_true(null == _row(_talk(), DialogueOption.Kind.QUEST_TURN_IN), "finita, la riga sparisce")


func test_the_log_is_saved() -> void:
	var book := QuestLog.new()
	book.start(QUEST, 12.0)
	var json: Variant = JSON.parse_string(JSON.stringify(book.to_dict()))
	var back := QuestLog.new()
	back.load_dict(json)
	assert_true(back.is_active(QUEST))
	assert_almost(back.taken_at(QUEST), 12.0)
	back.finish(QUEST, 30.0)
	var again := QuestLog.new()
	again.load_dict(JSON.parse_string(JSON.stringify(back.to_dict())))
	assert_true(again.is_done(QUEST))
	assert_almost(again.done_at(QUEST), 30.0)


func test_mushrooms_have_no_name_without_the_guide() -> void:
	var porcino := ItemDefinition.find(&"porcino")
	var fresh := PlayerKnowledge.new()
	assert_eq(MushroomLore.shown_name(porcino, fresh), MushroomLore.UNKNOWN_NAME)
	assert_eq(MushroomLore.shown_text(porcino, fresh), MushroomLore.UNKNOWN_TEXT)
	assert_eq(MushroomLore.shown_name(ItemDefinition.find(&"mela"), fresh), ItemDefinition.find(&"mela").display_name, "il resto sì")
	fresh.found_item(MushroomLore.GUIDE_ITEM, 1.0)
	assert_eq(MushroomLore.shown_name(porcino, fresh), porcino.display_name, "sfogliata la guida, i funghi hanno un nome")
