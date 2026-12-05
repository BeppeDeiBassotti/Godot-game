extends TestCase
## Bill (scheda 16, parte 3): senza casa, la roba che gli arriva con la corriera, una dose
## alla volta, i prezzi secondo l'umore. E le bestie con un nome nelle voci.

const ME := AgentState.PLAYER_ID

var ctx: WorldContext
var bill: NpcMind


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 14.5
	ctx.items = ItemRegistry.new()
	ctx.places = TestPlaces.village()
	bill = NpcMind.from_definition(load("res://data/npcs/bill.tres"))
	ctx.agents[bill.npc_id] = bill.agent


func _action(id: StringName) -> NpcAction:
	for a: NpcAction in bill.actions:
		if a.id == id:
			return a
	return null


func test_bill_lives_on_the_street() -> void:
	assert_eq((load("res://data/npcs/bill.tres") as NpcDefinition).home_place, &"riparo_bill")
	assert_true(ctx.places.has(&"riparo_bill") and ctx.places.has(&"letto_bill"), "la tettoia e il sacco a pelo sono luoghi veri")
	assert_true(_action(&"gabinetto") == null, "niente gabinetto")
	var pipi := _action(&"pipi_fuori")
	assert_not_null(pipi, "la fa per strada")
	assert_eq(pipi.animation, &"orinare", "con l'animazione che l'appuntato multa")
	assert_true(bill.personality.has_trait(&"lunatico"))


func test_the_bus_brings_his_stuff_up_to_a_limit() -> void:
	var bus := _action(&"corriera")
	assert_not_null(bus)
	assert_true(int(bus.gains.get(&"metanfetamina", bus.gains.get("metanfetamina", 0))) > 0)
	var inv := bill.agent.inventory
	var before := inv.count(&"metanfetamina")
	bus.start(bill, ctx)
	assert_true(inv.count(&"metanfetamina") > before or before >= bus.gains_limit, "gli arriva la roba")
	for i in 5:
		bus.start(bill, ctx)
	assert_eq(inv.count(&"metanfetamina"), maxi(before, bus.gains_limit), "ma non ne tiene più di tante")


func test_no_second_dose_while_the_first_lasts() -> void:
	var roba := _action(&"roba")
	assert_not_null(roba)
	_action(&"corriera").start(bill, ctx)
	ctx.hour = 11.5
	assert_true(roba.score(bill, ctx) > 0.0, "all'ora sua gli va")
	var now := ctx.total_hours()
	assert_false(SubstanceHabits.still_on(bill.agent.condition, &"metanfetamina", now))
	var health := bill.agent.condition.health
	roba.start(bill, ctx)
	assert_true(SubstanceHabits.still_on(bill.agent.condition, &"metanfetamina", now))
	assert_eq(roba.score(bill, ctx), 0.0, "finché dura non ne prende un'altra")
	for i in 40:
		SubstanceRules.step(bill.agent, 0.05, now + i * 0.05)
		bill.agent.condition.update(now + i * 0.05)
	assert_true(bill.agent.condition.health >= health - 0.01, "la dose dell'abitudine non lo ammazza: %.1f" % bill.agent.condition.health)
	assert_false(SubstanceHabits.still_on(bill.agent.condition, &"pane", now), "il pane non è una sostanza")


func test_moody_prices_follow_his_mood() -> void:
	bill.agent.satisfaction = 5.0
	var low := CharacterTraits.moody_price(bill)
	bill.agent.satisfaction = 95.0
	var high := CharacterTraits.moody_price(bill)
	assert_true(low > 1.3 and high < 0.8, "a terra chiede di più, su di giri svende: %.2f e %.2f" % [low, high])
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	assert_eq(CharacterTraits.moody_price(rosa), 1.0, "gli altri hanno un prezzo solo")


func test_pets_have_a_name_in_the_rumors() -> void:
	assert_eq(MemoryText.name_of(&"bianchina", {}), "Bianchina")
	assert_eq(MemoryText.name_of(&"ginevra", {}), "Ginevra")
