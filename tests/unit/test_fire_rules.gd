extends TestCase
## Accendere candele e fiaccole: con cosa si può, quanto durano, cosa si salva.

const CANDELA: ItemDefinition = preload("res://data/items/candela.tres")
const FIACCOLA: ItemDefinition = preload("res://data/items/fiaccola.tres")
const LANTERNA: ItemDefinition = preload("res://data/items/lanterna.tres")
const TORCIA: ItemDefinition = preload("res://data/items/torcia.tres")

var registry := ItemRegistry.new()


func _agent() -> AgentState:
	return AgentState.create(AgentState.PLAYER_ID)


func _give(agent: AgentState, id: StringName) -> ItemInstance:
	var item := registry.create(ItemDefinition.find(id))
	assert_true(Inventory.transfer(item, null, agent.inventory, agent.id, 0.0), String(id))
	return item


func test_nothing_to_light_with() -> void:
	var agent := _agent()
	var candle := registry.create(CANDELA)
	assert_eq(FireRules.light(agent, candle, 10.0), FireRules.NEED_FIRE)
	assert_false(FireRules.is_lit(candle, 10.0))


func test_the_electric_torch_lights_nothing() -> void:
	var agent := _agent()
	agent.equip(_give(agent, TORCIA.id), AgentState.SLOT_MAIN)
	var candle := registry.create(CANDELA)
	FireRules.light(agent, candle, 10.0)
	assert_false(FireRules.is_lit(candle, 10.0))


func test_lighter_flint_and_matches_light_it() -> void:
	for id in FireRules.IGNITERS:
		var agent := _agent()
		_give(agent, id)
		var candle := registry.create(CANDELA)
		assert_eq(FireRules.light(agent, candle, 10.0), FireRules.LIT_WITH[id])
		assert_true(FireRules.is_lit(candle, 10.0), String(id))


func test_a_flame_in_hand_lights_it_and_saves_the_matches() -> void:
	var agent := _agent()
	var box := _give(agent, &"fiammiferi")
	var torch := _give(agent, FIACCOLA.id)
	agent.equip(torch, AgentState.SLOT_OFF)
	var candle := registry.create(CANDELA)
	FireRules.set_lit(torch, 10.0)
	assert_eq(FireRules.light(agent, candle, 10.0), FireRules.LIT_WITH[FireRules.TORCH])
	assert_eq(box.condition, 100.0, "nessun fiammifero sprecato")
	FireRules.put_out(torch, 10.0)
	FireRules.put_out(candle, 10.0)
	FireRules.light(agent, candle, 10.0)
	assert_eq(box.condition, 95.0, "la fiaccola spenta non accende: un fiammifero")


func test_a_lantern_lights_only_if_on() -> void:
	var agent := _agent()
	agent.equip(_give(agent, LANTERNA.id), AgentState.SLOT_OFF)
	var candle := registry.create(CANDELA)
	FireRules.light(agent, candle, 1.0, false, false)
	assert_false(FireRules.is_lit(candle, 1.0), "lanterna spenta")
	FireRules.light(agent, candle, 1.0)
	assert_true(FireRules.is_lit(candle, 1.0))


func test_matches_run_out() -> void:
	var agent := _agent()
	_give(agent, FireRules.MATCHES)
	for i in FireRules.MATCHES_IN_BOX:
		assert_eq(agent.inventory.count(FireRules.MATCHES), 1)
		FireRules.light(agent, registry.create(FIACCOLA), 0.0)
	assert_eq(agent.inventory.count(FireRules.MATCHES), 0, "finiti, la scatola sparisce")


func test_a_candle_burns_down() -> void:
	var candle := registry.create(CANDELA)
	FireRules.set_lit(candle, 0.0)
	FireRules.put_out(candle, 2.0)
	assert_almost(candle.condition, 75.0, 0.01, "due ore su otto")
	FireRules.set_lit(candle, 10.0)
	assert_true(FireRules.is_lit(candle, 15.9))
	assert_false(FireRules.is_lit(candle, 16.1))
	FireRules.put_out(candle, 17.0)
	var agent := _agent()
	_give(agent, &"accendino")
	assert_eq(FireRules.light(agent, candle, 17.0), FireRules.BURNT_OUT)


func test_lit_candle_is_saved_and_stacks_alone() -> void:
	var candle := registry.create(CANDELA)
	var other := registry.create(CANDELA)
	assert_true(ItemSize.stacks_with(candle, other))
	FireRules.set_lit(candle, 5.0)
	assert_false(ItemSize.stacks_with(candle, other))
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(candle.to_dict())))
	assert_true(FireRules.is_lit(back, 12.0))
	assert_false(FireRules.is_lit(back, 13.5))
