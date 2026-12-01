extends TestCase
## Barra rapida (sim/inventory/hotbar.gd): riempimento da sola, scambi, ricambio dello stesso tipo, salvataggio.

const MELA: ItemDefinition = preload("res://data/items/mela.tres")
const LEGNA: ItemDefinition = preload("res://data/items/legna.tres")
const ZAINO: ItemDefinition = preload("res://data/items/zaino.tres")

var registry := ItemRegistry.new()


func _give(agent: AgentState, def: ItemDefinition) -> ItemInstance:
	var item := registry.create(def)
	assert_true(Inventory.transfer(item, null, agent.inventory, agent.id, 0.0))
	return item


func test_new_items_fill_first_free_slot() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	var apple := _give(agent, MELA)
	var wood := _give(agent, LEGNA)
	assert_eq(agent.hotbar.index_of(apple), 0)
	assert_eq(agent.hotbar.index_of(wood), 1)
	assert_eq(agent.hotbar.first_free(), 2)


func test_backpack_is_not_put_on_bar() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	var bag := _give(agent, ZAINO)
	assert_false(agent.hotbar.has(bag), "lo zaino si indossa, non va nella barra")


func test_full_bar_leaves_item_in_inventory() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	for i in Hotbar.SIZE:
		_give(agent, LEGNA)
	var extra := _give(agent, MELA)
	assert_false(agent.hotbar.has(extra))
	assert_true(agent.inventory.has(extra))


func test_assign_swaps_slots() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	var apple := _give(agent, MELA)
	var wood := _give(agent, LEGNA)
	assert_true(agent.hotbar.assign(apple, 1))
	assert_eq(agent.hotbar.item_at(1), apple)
	assert_eq(agent.hotbar.item_at(0), wood, "i due posti si scambiano")
	assert_true(agent.hotbar.assign(apple, 4))
	assert_eq(agent.hotbar.item_at(1), null)
	assert_false(agent.hotbar.assign(registry.create(MELA), 2), "solo oggetti dell'inventario")


func test_removed_item_is_replaced_by_same_kind() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	var apple := _give(agent, MELA)
	agent.hotbar.clear(0)
	agent.hotbar.assign(apple, 3)
	var second := _give(agent, MELA)
	agent.hotbar.remove(second)  # la seconda mela resta solo nello zaino
	assert_true(Inventory.consume(apple, agent.inventory, agent.id, 1.0))
	assert_eq(agent.hotbar.item_at(3), second, "mangiata una mela, arriva la successiva")
	assert_true(Inventory.consume(second, agent.inventory, agent.id, 1.0))
	assert_eq(agent.hotbar.item_at(3), null)


func test_save_and_load() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	var apple := _give(agent, MELA)
	var wood := _give(agent, LEGNA)
	agent.hotbar.assign(wood, 5)
	var data := agent.hotbar.to_dict()
	agent.hotbar.slots.fill(null)
	agent.hotbar.load_dict(data)
	assert_eq(agent.hotbar.item_at(5), wood)
	assert_eq(agent.hotbar.item_at(0), apple)
	assert_eq(agent.hotbar.item_at(1), null)
