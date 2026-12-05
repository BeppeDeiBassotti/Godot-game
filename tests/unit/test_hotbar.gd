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
	var second := _give(agent, MELA)  # va nella pila della prima: non prende un altro posto
	assert_eq(agent.hotbar.index_of(second), -1)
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


func test_empty_slot_can_be_chosen() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	var apple := _give(agent, MELA)
	var bar := agent.hotbar
	assert_eq(bar.choose(0, null), apple, "un posto pieno mette in mano il suo oggetto")
	bar.note_held(apple)
	assert_eq(bar.selected, 0)
	assert_eq(bar.choose(3, apple), null, "un posto vuoto si sceglie: mani vuote")
	bar.note_held(null)
	assert_eq(bar.selected, 3, "resta scelto il posto vuoto")


func test_choosing_held_item_again_puts_it_away() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	var apple := _give(agent, MELA)
	var bar := agent.hotbar
	bar.choose(0, null)
	assert_eq(bar.choose(0, apple), null)
	assert_eq(bar.selected, -1)


func test_cycle_goes_through_empty_slots() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	_give(agent, MELA)
	var bar := agent.hotbar
	assert_eq(bar.step_from(1), 0, "senza posto scelto si parte dal primo")
	bar.selected = 0
	assert_eq(bar.step_from(1), 1, "il posto dopo, anche se vuoto")
	bar.selected = Hotbar.SIZE - 1
	assert_eq(bar.step_from(1), 0, "dopo l'ultimo si torna al primo")
	bar.selected = -1
	assert_eq(bar.step_from(-1), Hotbar.SIZE - 1)


func test_held_from_inventory_moves_the_choice() -> void:
	var agent := AgentState.create(&"player", 100.0, 20)
	_give(agent, MELA)
	var wood := _give(agent, LEGNA)
	var bar := agent.hotbar
	bar.selected = 4
	bar.note_held(wood)
	assert_eq(bar.selected, 1, "in mano dall'inventario: si sceglie il suo posto")
