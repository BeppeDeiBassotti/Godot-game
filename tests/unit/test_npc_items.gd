extends TestCase
## Gli NPC hanno lo stesso inventario del giocatore (AgentState) e le azioni
## possono usare oggetti: Ernesto intaglia la legna che raccoglie nel bosco.

const LEGNA: ItemDefinition = preload("res://data/items/legna.tres")


func _ernesto() -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))


func _action(mind: NpcMind, id: StringName) -> NpcAction:
	for a in mind.actions:
		if a.id == id:
			return a
	return null


func test_mind_has_its_own_agent_and_inventory() -> void:
	var a := _ernesto()
	var b := _ernesto()
	assert_not_null(a.agent)
	assert_eq(a.agent.id, &"ernesto")
	assert_eq(a.agent.inventory.owner_id, &"ernesto")
	assert_true(a.agent.inventory != b.agent.inventory, "due menti non condividono l'inventario")


func test_carving_consumes_one_piece_of_wood_once() -> void:
	var mind := _ernesto()
	var registry := ItemRegistry.new()
	for i in 2:
		Inventory.transfer(registry.create(LEGNA), null, mind.agent.inventory, &"ernesto", 0.0)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 15.0
	mind.current = _action(mind, &"intagliare")
	mind.current_target = &""  # ovunque: è subito "sul posto"
	for i in 5:
		mind.tick(0.1, ctx)
	assert_eq(mind.agent.inventory.count(&"legna"), 1, "un solo pezzo per sessione di intaglio")


func test_woods_trip_only_when_low_on_wood() -> void:
	var mind := _ernesto()
	var woods := _action(mind, &"bosco")
	assert_true(woods.wants_to_pick_up(mind), "senza legna ne raccoglie")
	var registry := ItemRegistry.new()
	for i in woods.pick_up_limit:
		Inventory.transfer(registry.create(LEGNA), null, mind.agent.inventory, &"ernesto", 0.0)
	assert_false(woods.wants_to_pick_up(mind), "con abbastanza legna non ne prende altra")


func test_actions_without_items_do_nothing_special() -> void:
	var mind := _ernesto()
	var sleep := _action(mind, &"dormire")
	assert_false(sleep.wants_to_pick_up(mind))
	assert_eq(sleep.consumes_item, &"")
