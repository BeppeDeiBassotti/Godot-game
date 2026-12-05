extends TestCase
## Inventario condiviso da giocatore, NPC e contenitori; tipi, id e salvataggio degli oggetti.

const MELA: ItemDefinition = preload("res://data/items/mela.tres")
const LEGNA: ItemDefinition = preload("res://data/items/legna.tres")

var registry := ItemRegistry.new()


func _apple() -> ItemInstance:
	return registry.create(MELA, &"rosa")


func test_weight_limit() -> void:
	var inv := Inventory.create(&"player", 3.0, 10)
	assert_true(Inventory.transfer(registry.create(LEGNA), null, inv, &"player", 1.0))
	var wood2 := registry.create(LEGNA)
	assert_false(inv.can_add(wood2), "oltre il peso massimo")
	assert_false(Inventory.transfer(wood2, null, inv, &"player", 1.0))
	assert_eq(inv.items.size(), 1)
	assert_almost(inv.total_weight(), 2.0)


func test_slot_limit() -> void:
	var inv := Inventory.create(&"player", 100.0, 2)
	assert_true(Inventory.transfer(registry.create(LEGNA), null, inv, &"player", 0.0))
	assert_true(Inventory.transfer(registry.create(LEGNA), null, inv, &"player", 0.0))
	assert_false(Inventory.transfer(registry.create(LEGNA), null, inv, &"player", 0.0), "posti finiti")
	assert_eq(inv.count(&"legna"), 2)


func test_transfer_keeps_identity_owner_and_history() -> void:
	var player := Inventory.create(&"player")
	var ernesto := Inventory.create(&"ernesto")
	var apple := _apple()
	assert_true(Inventory.transfer(apple, null, player, &"player", 10.0))
	assert_true(Inventory.transfer(apple, player, ernesto, &"player", 12.0))
	assert_false(player.has(apple))
	assert_true(ernesto.has(apple))
	assert_eq(apple.owner_id, &"rosa", "il proprietario legittimo non cambia")
	assert_eq(apple.history.size(), 2)
	assert_eq(apple.history[0]["from"], &"mondo")
	assert_eq(apple.history[1]["by"], &"player")
	assert_eq(apple.last_holder(), &"ernesto")


func test_cannot_take_what_is_not_there() -> void:
	var a := Inventory.create(&"a")
	var b := Inventory.create(&"b")
	assert_false(Inventory.transfer(_apple(), a, b, &"a", 0.0))
	assert_true(b.items.is_empty())


func test_drop_to_world_and_consume() -> void:
	var inv := Inventory.create(&"player")
	var apple := _apple()
	var other := _apple()
	Inventory.transfer(apple, null, inv, &"player", 0.0)
	Inventory.transfer(other, null, inv, &"player", 0.0)
	assert_eq(inv.last(), other)
	assert_true(Inventory.transfer(apple, inv, null, &"player", 1.0))
	assert_eq(apple.last_holder(), &"mondo")
	assert_true(Inventory.consume(other, inv, &"player", 2.0))
	assert_eq(other.last_holder(), &"consumato")
	assert_true(inv.items.is_empty())
	assert_false(Inventory.consume(other, inv, &"player", 2.0), "non si consuma due volte")


func test_name_and_weight_come_from_the_type() -> void:
	var apple := _apple()
	assert_eq(apple.item_id, &"mela")
	assert_eq(apple.display_name, "Mela")
	assert_almost(apple.weight, 0.2)
	assert_true(MELA.has_tag(&"cibo"))
	assert_eq(ItemDefinition.find(&"legna"), LEGNA, "il catalogo trova i tipi in data/items/")
	assert_eq(ItemDefinition.find(&"non_esiste"), null)


func test_registry_ids_are_unique_and_survive_a_save() -> void:
	var a := _apple()
	var b := _apple()
	assert_true(a.uid != b.uid, "ogni oggetto ha un id unico")
	var saved := registry.to_dict()
	var loaded := ItemRegistry.new()
	loaded.from_dict(saved)
	var c := loaded.create(MELA)
	assert_true(c.uid > b.uid, "dopo il caricamento gli id non ricominciano da 1")


func test_item_round_trip_to_dict() -> void:
	var apple := _apple()
	apple.condition = 60.0
	Inventory.transfer(apple, null, Inventory.create(&"player"), &"player", 3.0)
	var copy := ItemInstance.from_dict(apple.to_dict())
	assert_eq(copy.uid, apple.uid)
	assert_eq(copy.definition, MELA)
	assert_eq(copy.owner_id, &"rosa")
	assert_almost(copy.condition, 60.0)
	assert_eq(copy.last_holder(), &"player")


func test_summary() -> void:
	var inv := Inventory.create(&"player", 20.0)
	Inventory.transfer(_apple(), null, inv, &"player", 0.0)
	Inventory.transfer(_apple(), null, inv, &"player", 0.0)
	assert_eq(inv.summary(), "Mela x2 (0.4/20 kg)")
