extends TestCase
## Mani, schiena e zaino: uguali per giocatore e NPC (AgentState).

const MELA: ItemDefinition = preload("res://data/items/mela.tres")
const LEGNA: ItemDefinition = preload("res://data/items/legna.tres")
const ZAINO: ItemDefinition = preload("res://data/items/zaino.tres")

var registry := ItemRegistry.new()


func _agent() -> AgentState:
	return AgentState.create(&"player")


func _give(agent: AgentState, def: ItemDefinition) -> ItemInstance:
	var item := registry.create(def)
	assert_true(Inventory.transfer(item, null, agent.inventory, agent.id, 0.0), "%s non entra" % def.id)
	return item


func test_base_capacity() -> void:
	var a := _agent()
	assert_eq(a.inventory.max_slots, AgentState.BASE_SLOTS)
	assert_almost(a.inventory.max_weight, AgentState.BASE_WEIGHT)


func test_two_hands_hold_different_items() -> void:
	var a := _agent()
	var apple := _give(a, MELA)
	var wood := _give(a, LEGNA)
	assert_true(a.equip(apple, AgentState.SLOT_MAIN))
	assert_true(a.equip(wood, AgentState.SLOT_OFF))
	assert_eq(a.equipped_in(AgentState.SLOT_MAIN), apple)
	assert_eq(a.equipped_in(AgentState.SLOT_OFF), wood)
	assert_eq(a.slot_of(wood), AgentState.SLOT_OFF)


func test_an_item_is_in_one_slot_only() -> void:
	var a := _agent()
	var apple := _give(a, MELA)
	a.equip(apple, AgentState.SLOT_MAIN)
	a.equip(apple, AgentState.SLOT_OFF)
	assert_eq(a.equipped_in(AgentState.SLOT_MAIN), null, "spostata dall'altra mano")
	assert_eq(a.equipped_in(AgentState.SLOT_OFF), apple)


func test_cannot_hold_what_you_do_not_have() -> void:
	var a := _agent()
	assert_false(a.equip(registry.create(MELA), AgentState.SLOT_MAIN))


func test_only_backpacks_go_on_the_back() -> void:
	var a := _agent()
	assert_false(a.equip(_give(a, MELA), AgentState.SLOT_BACK))


func test_backpack_adds_slots_and_weight() -> void:
	var a := _agent()
	var bag := _give(a, ZAINO)
	assert_true(a.equip(bag, AgentState.SLOT_BACK))
	assert_eq(a.inventory.max_slots, AgentState.BASE_SLOTS + ZAINO.extra_slots)
	assert_almost(a.inventory.max_weight, AgentState.BASE_WEIGHT + ZAINO.extra_weight)
	assert_true(a.unequip(AgentState.SLOT_BACK), "vuoto si toglie")
	assert_eq(a.inventory.max_slots, AgentState.BASE_SLOTS)


func test_full_backpack_cannot_be_removed_or_dropped() -> void:
	var a := _agent()
	var bag := _give(a, ZAINO)
	a.equip(bag, AgentState.SLOT_BACK)
	# Riempie oltre la capacità senza zaino (anche senza contare lo zaino stesso).
	for i in AgentState.BASE_SLOTS + 1:
		_give(a, load("res://data/items/coltello.tres"))  # uno per casella (le mele si impilano)
	assert_true(a.inventory.items.size() - 1 > AgentState.BASE_SLOTS)
	assert_false(a.unequip(AgentState.SLOT_BACK), "le cose non ci starebbero più")
	assert_false(a.equip(bag, AgentState.SLOT_MAIN), "neanche spostandolo in mano")
	assert_false(Inventory.transfer(bag, a.inventory, null, a.id, 1.0), "né posandolo")
	assert_eq(a.equipped_in(AgentState.SLOT_BACK), bag)


func test_item_leaving_inventory_leaves_the_hand() -> void:
	var a := _agent()
	var apple := _give(a, MELA)
	a.equip(apple, AgentState.SLOT_MAIN)
	var changes: Array = []
	a.equipment_changed.connect(func(slot: StringName, item: ItemInstance) -> void: changes.append([slot, item]))
	Inventory.consume(apple, a.inventory, a.id, 1.0)
	assert_eq(a.equipped_in(AgentState.SLOT_MAIN), null)
	assert_eq(changes, [[AgentState.SLOT_MAIN, null]])


func test_dropping_backpack_restores_capacity_and_notifies() -> void:
	var a := _agent()
	var bag := _give(a, ZAINO)
	a.equip(bag, AgentState.SLOT_BACK)
	var changes: Array = []
	a.equipment_changed.connect(func(slot: StringName, item: ItemInstance) -> void: changes.append([slot, item]))
	assert_true(Inventory.transfer(bag, a.inventory, null, a.id, 1.0))
	assert_eq(a.inventory.max_slots, AgentState.BASE_SLOTS)
	assert_eq(a.equipped_in(AgentState.SLOT_BACK), null)
	assert_eq(changes, [[AgentState.SLOT_BACK, null]])


func test_npc_mind_has_the_same_equipment() -> void:
	var mind := NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	var wood := _give(mind.agent, LEGNA)
	assert_true(mind.agent.equip(wood, AgentState.SLOT_MAIN))
	assert_eq(mind.agent.inventory.max_slots, AgentState.BASE_SLOTS)
