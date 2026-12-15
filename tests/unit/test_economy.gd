extends TestCase
## L'economia del paese, parte E1: listino, soldi, quanto vale una cosa per ognuno,
## trattativa, affari nel dialogo (anche scritti).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var rng: RandomNumberGenerator
var player: AgentState


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	ctx.places[&"piazzetta"] = PlaceInfo.create(&"piazzetta", Vector3.ZERO)
	ctx.player_place = &"piazzetta"


func _mind(id: String, cash := 50) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	for need_id: StringName in m.agent.needs:
		(m.agent.needs[need_id] as Need).value = 80.0
	m.agent.money = cash  # i soldi del listino non contano: ogni prova sa quanti ne ha
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


## Mette in tasca a `inv_owner` un oggetto di `owner`, raccolto da chi lo tiene.
func _give(inv_owner: AgentState, item_id: StringName, owner: StringName) -> ItemInstance:
	var item := ctx.items.create(ItemDefinition.find(item_id), owner)
	Inventory.transfer(item, null, inv_owner.inventory, inv_owner.id, 0.0)
	return item


func _start(m: NpcMind) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES, null, PlayerKnowledge.new())


func _trade_rows(s: DialogueSession, op: StringName) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for o in s.options():
		if o.kind == DialogueOption.Kind.TRADE and o.trade_op == op:
			out.append(o)
	return out


# --- Listino e soldi ----------------------------------------------------------------

func test_price_list_gives_a_price_to_everything() -> void:
	for def in ItemDefinition.all():
		assert_true(Prices.base(def) >= 1, "%s ha un prezzo" % def.id)
	assert_eq(Prices.base(ItemDefinition.find(&"porcino")), 8, "il listino vince sui tag")
	assert_eq(Prices.base(ItemDefinition.find(&"mela")), 1, "il cibo costa poco")
	assert_true(Prices.base(ItemDefinition.find(&"pistola")) > Prices.base(ItemDefinition.find(&"coltello")))
	assert_false(Prices.tradable(ItemDefinition.find(&"foto_nonno")), "i ricordi non si vendono")
	assert_false(Prices.tradable(ItemDefinition.find(&"chiave_casa_rosa")), "le chiavi neanche")
	assert_true(Prices.starting_purse(&"rosa") > 0 and Prices.starting_purse(ME) > 0, "tutti hanno qualcosa in tasca")


func test_money_moves_only_if_there_is_enough() -> void:
	var a := AgentState.create(&"a")
	var b := AgentState.create(&"b")
	assert_true(Money.pay(null, a, 10))
	assert_false(Money.pay(a, b, 11), "non si paga quello che non si ha")
	assert_true(Money.pay(a, b, 4))
	assert_eq(a.money, 6)
	assert_eq(b.money, 4)
	assert_false(Money.pay(a, b, 0), "zero euro non è un pagamento")


# --- Quanto vale per lui --------------------------------------------------------------

func test_hunger_makes_food_worth_more() -> void:
	var m := _mind("ernesto")
	var apple := ItemDefinition.find(&"mela")
	var full := Appraisal.want(m, apple)
	(m.agent.needs[&"fame"] as Need).value = 5.0
	assert_true(Appraisal.want(m, apple) > full * 1.5, "chi ha fame il cibo lo vuole di più")


func test_nobody_buys_poisonous_mushrooms() -> void:
	var m := _mind("rosa")
	assert_eq(Appraisal.bid(m, ItemDefinition.find(&"porcino_malefico"), ME), 0)
	assert_true(Appraisal.bid(m, ItemDefinition.find(&"porcino"), ME) > 0)


func test_nobody_buys_what_he_has_no_use_for() -> void:
	var priest := _mind("don_livio")
	assert_eq(Appraisal.bid(priest, ItemDefinition.find(&"katana"), ME), 0, "il parroco non compra una katana")
	assert_eq(Appraisal.bid(priest, ItemDefinition.find(&"genziana"), ME), 0, "né un fiore che non gli serve")
	assert_eq(Appraisal.reason(priest, ItemDefinition.find(&"katana")), &"")
	assert_true(Appraisal.bid(priest, ItemDefinition.find(&"pane"), ME) > 0, "il pane lo compra chiunque")


func test_buys_the_tools_of_his_own_work_once() -> void:
	var m := _mind("ernesto", 500)
	var axe := ItemDefinition.find(&"accetta")
	for item: ItemInstance in m.agent.inventory.items.duplicate():
		if item.item_id == &"accetta":
			Inventory.transfer(item, m.agent.inventory, null, &"ernesto", 0.0)
	assert_eq(Appraisal.reason(m, axe), &"usa", "l'accetta gli serve per spaccare la legna")
	var without := Appraisal.bid(m, axe, ME)
	assert_true(without > 0)
	_give(m.agent, &"accetta", &"ernesto")
	assert_true(Appraisal.want(m, axe) < Appraisal.NO_INTEREST, "un'altra accetta non gli serve")


func test_does_not_empty_his_pockets_for_a_tool() -> void:
	var m := _mind("ernesto", 10)
	var axe := ItemDefinition.find(&"accetta")
	for item: ItemInstance in m.agent.inventory.items.duplicate():
		if item.item_id == &"accetta":
			Inventory.transfer(item, m.agent.inventory, null, &"ernesto", 0.0)
	assert_true(Appraisal.bid(m, axe, ME) <= 5, "per un attrezzo spende al più metà di quello che ha")


func test_friends_get_a_discount_enemies_pay_more() -> void:
	var m := _mind("rosa")
	var item := _give(m.agent, &"zucca", &"rosa")
	var normal := Appraisal.ask(m, item, ME)
	m.relationship_with(ME).affection = 90.0
	var friend := Appraisal.ask(m, item, ME)
	m.relationship_with(ME).affection = -10.0
	var cold := Appraisal.ask(m, item, ME)
	assert_true(friend <= normal and normal <= cold, "sconto all'amico (%d) e rincaro a chi non piace (%d), normale %d" % [friend, cold, normal])


func test_no_deals_with_who_he_resents() -> void:
	var m := _mind("ottavio")
	_give(m.agent, &"zucca", &"ottavio")
	m.relationship_with(ME).affection = -60.0
	var s := _start(m)
	assert_false(TradeTalk.willing(s))
	assert_true(TradeTalk.root_options(s).is_empty(), "con chi ce l'ha non tratta")


func test_does_not_sell_what_he_needs_for_a_goal() -> void:
	var m := _mind("ernesto")
	var wood := _give(m.agent, &"legna", &"ernesto")
	assert_true(Appraisal.sells(m, wood))
	var def := GoalDefinition.new()
	def.id = &"prova_legna"
	var step := GoalStep.new()
	step.needs_item = &"legna"
	def.steps = [step]
	m.goals.learn(def)
	m.goals.start(&"prova_legna", 1)
	assert_false(Appraisal.sells(m, wood), "la legna gli serve: non la vende")
	assert_true(Appraisal.want(m, wood.definition) >= Appraisal.GOAL_NEED, "e se la vendi tu la paga bene")


# --- Trattativa -------------------------------------------------------------------------

func test_haggling_meets_halfway_then_closes() -> void:
	var m := _mind("giulia")
	var item := _give(m.agent, &"pala", &"giulia")
	var d := Deal.open(m, Deal.Side.BUY, item, ME)
	assert_not_null(d)
	var first := d.price
	var answer := d.respond(d.limit)
	if first - d.limit >= 2:
		assert_eq(answer, Deal.Answer.COUNTER, "alla prima offerta buona fa una controfferta")
		assert_true(d.price < first and d.price >= d.limit)
		answer = d.respond(d.limit)
	assert_eq(answer, Deal.Answer.ACCEPT, "al suo limite alla fine accetta")
	assert_eq(d.settled, d.limit)


func test_silly_offers_wear_out_patience() -> void:
	var m := _mind("ottavio")
	var item := _give(m.agent, &"roncola", &"ottavio")
	var d := Deal.open(m, Deal.Side.BUY, item, ME)
	var answers: Array = []
	for i in 6:
		answers.append(d.respond(1))
		if answers[-1] == Deal.Answer.WALK:
			break
	assert_eq(answers[0], Deal.Answer.INSULTED, "un euro per una roncola è da ridere")
	assert_eq(answers[-1], Deal.Answer.WALK, "e alla fine lascia perdere")
	assert_true(d.price >= d.limit, "non scende mai sotto il suo limite")


# --- Nel dialogo ------------------------------------------------------------------------

func test_buy_from_the_menu() -> void:
	var m := _mind("rosa")
	var item := _give(m.agent, &"zucca", &"rosa")
	Money.pay(null, player, 30)
	var s := _start(m)
	var open := s.options().filter(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.TRADE and o.trade_op == TradeTalk.OPEN_BUY)
	assert_eq(open.size(), 1, "c'è la riga per comprare")
	s.choose_option(open[0], ctx, rng)
	var pick := _trade_rows(s, TradeTalk.PICK)
	assert_eq(pick.size(), 1)
	assert_true(pick[0].label.contains("€"), "la merce ha il prezzo scritto")
	s.choose_option(pick[0], ctx, rng)
	assert_not_null(s.deal)
	var price := s.deal.price
	s.choose_option(_trade_rows(s, TradeTalk.ACCEPT)[0], ctx, rng)
	assert_true(player.inventory.has(item), "la zucca è tua")
	assert_eq(item.owner_id, ME, "e adesso è roba tua")
	assert_eq(player.money, 30 - price)
	assert_eq(m.agent.money, 50 + price)
	assert_false(Challenge.is_foreign(item, ME), "nessuno può dire che l'hai presa")
	var memories := s.take_facts().filter(func(f: Memory) -> bool: return f.verb == &"traded_with")
	assert_eq(memories.size(), 1, "si ricorda dell'affare")


func test_he_will_not_buy_stolen_goods() -> void:
	var m := _mind("rosa")
	var knife := _give(player, &"coltello", &"ottavio")  # di Ottavio, preso
	m.relationship_with(&"ottavio").affection = 40.0
	var s := _start(m)
	s.trade_view = Deal.Side.SELL
	var line := TradeTalk.pick(s, knife, Deal.Side.SELL, ctx, rng)
	assert_true(Ownership.recognises(m, knife), "il coltello di Ottavio Rosa lo conosce")
	assert_true(s.deal == null, "roba di un altro non la compra")
	assert_true(line.contains("Ottavio"), line)


func test_barter_with_change_from_an_honest_man() -> void:
	var m := _mind("don_livio")
	m.personality.set_axis(&"morality", 90.0)
	var apple := _give(m.agent, &"mela", &"don_livio")
	var mushroom := _give(player, &"porcino", ME)
	var s := _start(m)
	s.trade_view = Deal.Side.BUY
	TradeTalk.pick(s, apple, Deal.Side.BUY, ctx, rng)
	var line := TradeTalk.barter(s, mushroom, ctx, rng)
	assert_true(player.inventory.has(apple), "la mela è tua: " + line)
	assert_true(m.agent.inventory.has(mushroom), "il porcino è suo")
	assert_true(player.money > 0, "un porcino vale più di una mela: il resto te lo dà")


func test_selling_to_him() -> void:
	var m := _mind("rosa", 100)
	var mushroom := _give(player, &"porcino", ME)
	var s := _start(m)
	TradeTalk.pick(s, mushroom, Deal.Side.SELL, ctx, rng)
	assert_not_null(s.deal, "un porcino a Rosa interessa")
	var offered := s.deal.price
	TradeTalk.offer(s, -1, ctx, rng)
	assert_true(m.agent.inventory.has(mushroom))
	assert_eq(mushroom.owner_id, m.npc_id)
	assert_eq(player.money, offered)


# --- Frasi scritte ----------------------------------------------------------------------

func test_keyword_reader_understands_trade() -> void:
	var r := KeywordReader.new()
	var lex := PhraseReader.Lexicon.new()
	assert_eq(r.read("Quanto costa la zucca?", lex).act, PhraseActs.BUY)
	assert_eq(r.read("Ti vendo dei funghi", lex).act, PhraseActs.SELL)
	var c := r.read("te la do per 3 euro", lex)
	assert_eq(c.act, PhraseActs.OFFER, "una cifra in euro è un'offerta, non 'lo rendo'")
	assert_eq(c.amount, 3)
	assert_eq(r.read("facciamo cinque euro", lex).amount, 5)
	assert_eq(r.read("l'ho comprato in città", lex).act, PhraseActs.MINE, "'l'ho comprato' resta 'è mio'")


func test_typed_buy_and_offer() -> void:
	var m := _mind("rosa")
	var item := _give(m.agent, &"zucca", &"rosa")
	Money.pay(null, player, 30)
	var s := _start(m)
	assert_false(s.can_type(), "prima di trattare non c'è niente da rispondere")
	var c := KeywordReader.new().read("Quanto costa la zucca?", s.lexicon)
	TradeTalk.say_text(s, c, ctx, rng)
	assert_not_null(s.deal, "ha capito di cosa parli: " + s.npc_line)
	assert_true(s.deal.item == item)
	assert_true(s.can_type(), "il prezzo detto è una domanda: si risponde scrivendo")
	assert_true(s.is_asked(), "la trattativa aperta è una domanda (scheda 11, 2l)")
	s.pending_invite = 20.0
	assert_false(s.awaits_yes_or_no(), "una cifra non è un sì o un no")
	s.pending_invite = -1.0
	assert_true(s.say_text("ti do %d euro" % s.deal.price, ctx, rng))
	assert_true(player.inventory.has(item), "affare fatto scrivendo: " + s.npc_line)
	assert_false(s.can_type(), "affare chiuso, il campo sparisce")


# --- Al banco (CounterTalk) -----------------------------------------------------------------

func test_at_the_counter_buy_and_sell_always_on_top() -> void:
	var m := _mind("pina")
	var s := _start(m)
	s.at_counter = true
	var rows := s.options()
	assert_eq(rows[0].trade_op, TradeTalk.OPEN_BUY, "comprare in cima, anche con la vetrina vuota")
	assert_eq(rows[1].trade_op, TradeTalk.OPEN_SELL, "vendere subito sotto, anche a tasche vuote")
	s.choose_option(rows[1], ctx, rng)
	assert_eq(s.trade_view, -1, "niente da vendere: resta nel menu principale")
	assert_false(s.npc_line.is_empty())


func test_shopkeeper_off_shift_does_not_trade() -> void:
	var m := _mind("pina")
	_give(m.agent, &"zucca", &"pina")
	_give(player, &"mela", AgentState.PLAYER_ID)
	var s := _start(m)
	s.at_counter = false
	s.off_shift = true  # tiene bottega ma non è al banco
	assert_true(TradeTalk.root_options(s).is_empty(), "fuori dal turno niente compra e vendi")
	var c := Claim.new()
	c.act = PhraseActs.BUY
	c.text = "vorrei comprare una zucca"
	c.amount = -1
	TradeTalk.say_text(s, c, ctx, rng)
	assert_true(s.deal == null, "neanche scrivendo")


func test_at_the_counter_no_barter() -> void:
	var m := _mind("pina")
	_give(m.agent, &"zucca", &"pina")
	_give(player, &"mela", AgentState.PLAYER_ID)
	Money.pay(null, player, 30)
	var s := _start(m)
	s.at_counter = true
	s.choose_option(_trade_rows(s, TradeTalk.OPEN_BUY)[0], ctx, rng)
	s.choose_option(_trade_rows(s, TradeTalk.PICK)[0], ctx, rng)
	assert_true(_trade_rows(s, TradeTalk.OPEN_BARTER).is_empty(), "al banco niente baratto")

func test_at_the_counter_no_haggling_and_anything_else() -> void:
	var m := _mind("pina")
	_give(m.agent, &"zucca", &"pina")
	_give(m.agent, &"mela", &"pina")
	Money.pay(null, player, 30)
	var s := _start(m)
	s.at_counter = true  # al lavoro nella sua bottega
	var kinds := s.options().map(func(o: DialogueOption) -> DialogueOption.Kind: return o.kind)
	assert_true(kinds.has(DialogueOption.Kind.COUNTER_CHAT), "al banco 'Due chiacchiere…' risponde che lavora")
	assert_false(kinds.has(DialogueOption.Kind.OPEN_CHAT))
	var chat: DialogueOption = s.options().filter(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.COUNTER_CHAT)[0]
	s.choose_option(chat, ctx, rng)
	assert_true(s.npc_line.contains("lavorando"), s.npc_line)
	s.choose_option(_trade_rows(s, TradeTalk.OPEN_BUY)[0], ctx, rng)
	s.choose_option(_trade_rows(s, TradeTalk.PICK)[0], ctx, rng)
	assert_true(_trade_rows(s, TradeTalk.OFFER).is_empty(), "al banco non si tratta")
	var c := Claim.new()
	c.act = PhraseActs.OFFER
	c.text = "mi fai uno sconto?"
	c.amount = -1
	var price := s.deal.price
	TradeTalk.say_text(s, c, ctx, rng)
	assert_eq(s.deal.price, price, "il prezzo resta quello")
	s.choose_option(_trade_rows(s, TradeTalk.ACCEPT)[0], ctx, rng)
	assert_eq(s.trade_view, Deal.Side.BUY, "dopo l'affare ripropone la merce")
	assert_false(_trade_rows(s, TradeTalk.PICK).is_empty())
