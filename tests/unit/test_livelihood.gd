extends TestCase
## L'economia del paese, parte E2 (sim/economy/livelihood.gd): azioni che costano,
## mestieri che rendono, chi resta senza soldi, il lavoretto pagato al giocatore e
## il borseggio dei soldi.

const ME := AgentState.PLAYER_ID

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
	ctx.agents[ME] = player


func _mind(id: String, cash: int) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.agent.money = cash
	ctx.agents[m.npc_id] = m.agent
	return m


func _action(m: NpcMind, id: StringName) -> NpcAction:
	for a in m.actions:
		if a.id == id:
			return a
	return null


func test_villagers_start_with_the_purse_of_the_price_list() -> void:
	var m := NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
	assert_eq(m.agent.money, Prices.starting_purse(&"giulia"), "i soldi di partenza li ha già da quando nasce")


func test_a_drink_at_the_inn_goes_to_rosa() -> void:
	var ernesto := _mind("ernesto", 20)
	var rosa := _mind("rosa", 0)
	var drink := _action(ernesto, &"osteria")
	assert_not_null(drink)
	var cost := Livelihood.cost_of(drink, ernesto)
	assert_true(cost > 0, "all'osteria si paga")
	var out := Livelihood.settle(drink, ernesto, ctx)
	assert_eq(int(out["paid"]), cost)
	assert_eq(ernesto.agent.money, 20 - cost)
	assert_eq(rosa.agent.money, cost, "i soldi vanno a chi tiene l'osteria")


func test_rosa_does_not_pay_herself() -> void:
	var rosa := _mind("rosa", 5)
	var lunch := _action(rosa, &"pranzo_osteria")
	assert_not_null(lunch)
	assert_eq(Livelihood.cost_of(lunch, rosa), 0, "all'osteria sua mangia gratis")


func test_a_trade_earns_every_time() -> void:
	var ottavio := _mind("ottavio", 0)
	var milking := _action(ottavio, &"stalla")
	var wage := Livelihood.wage_of(milking, ottavio)
	assert_true(wage > 0, "latte e formaggio rendono")
	Livelihood.settle(milking, ottavio, ctx)
	assert_eq(ottavio.agent.money, wage)
	assert_eq(Livelihood.wage_of(_action(ottavio, &"dormire"), ottavio), 0, "dormire non rende")


func test_broke_skips_the_extras_but_still_eats() -> void:
	var giulia := _mind("giulia", 1)
	var drink := _action(giulia, &"osteria")
	var lunch := _action(giulia, &"pranzo_osteria")
	assert_false(Livelihood.affordable(drink, giulia), "senza soldi il bicchiere no")
	assert_true(Livelihood.affordable(lunch, giulia), "il mangiare sì, anche senza soldi")
	assert_true(Livelihood.affordable(_action(giulia, &"spesa"), giulia), "e la spesa pure")
	var mood := giulia.agent.mood_bonus
	var out := Livelihood.settle(lunch, giulia, ctx)
	assert_eq(int(out["paid"]), 1, "dà quello che ha")
	assert_true(int(out["short"]) > 0)
	assert_eq(giulia.agent.money, 0)
	assert_true(giulia.agent.mood_bonus < mood, "e ci sta male")


func test_action_start_pays_through_the_action() -> void:
	var ernesto := _mind("ernesto", 10)
	var drink := _action(ernesto, &"osteria")
	drink.start(ernesto, ctx)
	assert_eq(ernesto.agent.money, 10 - Livelihood.cost_of(drink, ernesto), "NpcAction.start() paga")


func test_bringing_what_he_needs_is_a_paid_errand() -> void:
	var ernesto := _mind("ernesto", 30)
	var wood: ItemDefinition = load("res://data/items/legna.tres")
	var pay := Livelihood.pay_for_errand(ernesto, wood, player)
	assert_true(pay > 0, "il lavoro si paga")
	assert_eq(player.money, pay)
	assert_eq(ernesto.agent.money, 30 - pay)
	var grudge := _mind("ottavio", 30)
	grudge.relationship_with(ME).adjust_lasting(-80.0, -60.0)
	assert_eq(Livelihood.pay_for_errand(grudge, wood, player), 0, "chi ce l'ha con te dice grazie e basta")
	var poor := _mind("giulia", 0)
	assert_eq(Livelihood.pay_for_errand(poor, wood, player), 0, "chi non ha soldi non paga")


func test_pickpocketing_money() -> void:
	var m := _mind("ernesto", 0)
	assert_eq(TheftRules.attempt_money(m, ME, true, 0.0, rng), TheftRules.Result.NOT_THERE, "tasche vuote")
	m.agent.money = 12
	assert_eq(TheftRules.attempt_money(m, ME, false, 0.0, rng), TheftRules.Result.NOT_CROUCHING)
	assert_eq(m.agent.condition.take_damage(500.0, 0.0, ME, 1.0), CombatRules.Outcome.KNOCKED_OUT)
	assert_eq(TheftRules.attempt_money(m, ME, false, 1.0, rng), TheftRules.Result.OK, "a terra non si accorge")
	assert_eq(m.stolen_items[TheftRules.MONEY_KEY]["item"], TheftRules.MONEY_ITEM)
	var noticed := TheftRules.newly_noticed(m, 1.0 + TheftRules.NOTICE_AFTER_HOURS)
	assert_eq(noticed.size(), 1, "poi si accorge che gli mancano i soldi")
	assert_eq(noticed[0]["suspect"], ME)


func test_money_and_stolen_money_survive_a_save() -> void:
	var m := _mind("ernesto", 12)
	assert_eq(m.agent.condition.take_damage(500.0, 0.0, ME, 1.0), CombatRules.Outcome.KNOCKED_OUT)
	assert_eq(TheftRules.attempt_money(m, ME, false, 1.0, rng), TheftRules.Result.OK)
	m.agent.money = 7
	var d: Dictionary = JSON.parse_string(JSON.stringify(MindSave.to_dict(m)))
	var back := NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	MindSave.load_dict(back, d)
	assert_eq(back.agent.money, 7, "i soldi tornano con il salvataggio")
	assert_true(back.stolen_items.has(TheftRules.MONEY_KEY), "e anche il furto dei soldi da notare")
	assert_eq(back.stolen_items[TheftRules.MONEY_KEY]["item"], TheftRules.MONEY_ITEM)


## Revisione 0.7: i soldi vanno a chi è al banco, non a un nome fisso; mai a un morto.
func test_money_goes_to_whoever_is_at_the_counter() -> void:
	var ernesto := _mind("ernesto", 40)
	var rosa := _mind("rosa", 0)
	var gigi := _mind("gigi", 0)
	var drink := _action(ernesto, &"osteria")
	var cost := Livelihood.cost_of(drink, ernesto)
	ctx.on_duty[&"osteria"] = [&"gigi"] as Array[StringName]
	Livelihood.settle(drink, ernesto, ctx)
	assert_eq(gigi.agent.money, cost, "Rosa non c'è: incassa Gigi, che è al banco")
	assert_eq(rosa.agent.money, 0)
	ctx.on_duty[&"osteria"] = [&"gigi", &"rosa"] as Array[StringName]
	Livelihood.settle(drink, ernesto, ctx)
	assert_eq(rosa.agent.money, cost, "con tutti e due al banco incassa l'ostessa")
	# nessuno al banco: va a chi dice il listino, se è vivo
	ctx.on_duty.clear()
	Livelihood.settle(drink, ernesto, ctx)
	assert_eq(rosa.agent.money, cost * 2)
	rosa.agent.condition.health = 0.0
	rosa.agent.condition.cause_of_death = &"caduta"
	assert_true(rosa.agent.condition.is_dead())
	var before := ernesto.agent.money
	Livelihood.settle(drink, ernesto, ctx)
	assert_eq(rosa.agent.money, cost * 2, "un morto non incassa")
	assert_eq(ernesto.agent.money, before - cost, "ma il bicchiere si paga lo stesso")
	ctx.on_duty[&"osteria"] = [&"gigi"] as Array[StringName]
	Livelihood.settle(drink, ernesto, ctx)
	assert_eq(gigi.agent.money, cost * 2, "e con Gigi al banco va a lui")
