extends TestCase
## Pile nell'inventario, classi degli oggetti (tasca, ingombrante, fisso) e mano sinistra.

const MELA: ItemDefinition = preload("res://data/items/mela.tres")
const VINO: ItemDefinition = preload("res://data/items/vino.tres")
const PANE: ItemDefinition = preload("res://data/items/pane.tres")
const COLTELLO: ItemDefinition = preload("res://data/items/coltello.tres")
const GRANATA: ItemDefinition = preload("res://data/items/granata.tres")
const CEPPO: ItemDefinition = preload("res://data/items/ceppo.tres")
const TORCIA: ItemDefinition = preload("res://data/items/torcia.tres")

var registry := ItemRegistry.new()


func test_stack_sizes_follow_volume() -> void:
	assert_eq(ItemSize.stack_max(MELA), 8, "una mela: pile da 8")
	assert_eq(ItemSize.stack_max(VINO), 2, "una bottiglia: pile da 2")
	assert_eq(ItemSize.stack_max(PANE), 1, "una pagnotta sta da sola")
	assert_eq(ItemSize.stack_max(COLTELLO), 1, "le armi non si impilano")
	assert_true(ItemSize.stack_max(GRANATA) > 1, "le granate sì")
	assert_eq(ItemSize.stack_max(CEPPO), 1)


func test_apples_share_one_slot() -> void:
	var inv := Inventory.create(&"player", 100.0, 2)
	for i in 9:
		assert_true(Inventory.transfer(registry.create(MELA), null, inv, &"player", 0.0))
	assert_eq(inv.used_slots(), 2, "8 + 1 mele = due caselle")
	assert_false(inv.has_room_for(VINO), "le caselle sono finite")
	assert_true(inv.has_room_for(MELA), "nella seconda pila c'è ancora posto")


func test_stolen_apple_stays_apart() -> void:
	var inv := Inventory.create(&"player", 100.0, 10)
	Inventory.transfer(registry.create(MELA), null, inv, &"player", 0.0)
	Inventory.transfer(registry.create(MELA, &"ernesto"), null, inv, &"player", 0.0)
	assert_eq(inv.used_slots(), 2)


func test_hotbar_one_place_per_pile() -> void:
	var a := AgentState.create(&"player")
	Inventory.transfer(registry.create(MELA), null, a.inventory, &"player", 0.0)
	Inventory.transfer(registry.create(MELA), null, a.inventory, &"player", 0.0)
	var used := 0
	for i in Hotbar.SIZE:
		used += 1 if a.hotbar.item_at(i) != null else 0
	assert_eq(used, 1, "due mele: un posto solo nella barra")
	assert_eq(a.hotbar.pile_at(a.hotbar.index_of(a.hotbar.slots.filter(func(x: ItemInstance) -> bool: return x != null)[0])).size(), 2)


func test_swap_hands_like_minecraft() -> void:
	var a := AgentState.create(&"player")
	var torch := registry.create(TORCIA)
	var knife := registry.create(COLTELLO)
	Inventory.transfer(torch, null, a.inventory, &"player", 0.0)
	Inventory.transfer(knife, null, a.inventory, &"player", 0.0)
	assert_true(a.equip(torch, AgentState.SLOT_MAIN))
	assert_true(a.swap_hands())
	assert_eq(a.equipped_in(AgentState.SLOT_OFF), torch, "la torcia passa a sinistra")
	assert_false(a.hotbar.has(torch), "e lascia la barra")
	assert_true(a.equip(knife, AgentState.SLOT_MAIN))
	assert_true(a.swap_hands())
	assert_eq(a.equipped_in(AgentState.SLOT_MAIN), torch)
	assert_eq(a.equipped_in(AgentState.SLOT_OFF), knife)
	assert_true(a.hotbar.has(torch), "torna nella barra al posto del coltello")


func test_every_item_has_the_right_class() -> void:
	for def in ItemDefinition.all():
		var want := ItemSize.class_of(def)
		assert_true(want != ItemSize.FIXED, "%s: un oggetto non può essere fisso" % def.id)
		var is_bulky := def.is_bulky()
		assert_eq(is_bulky, want == ItemSize.BULKY, "%s: %.1f l, %.1f kg → %s" % [def.id, ItemSize.volume(def), def.weight, want])
