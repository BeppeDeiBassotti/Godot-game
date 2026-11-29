extends TestCase
## Inventario condiviso da giocatore, NPC e contenitori.


func _apple() -> ItemInstance:
	return ItemInstance.create(&"mela", "Mela", 0.2, &"rosa", "res://world/items/mela.tscn")


func test_weight_limit() -> void:
	var inv := Inventory.create(&"player", 3.0, 10)
	var wood := ItemInstance.create(&"legna", "Legna", 2.0)
	assert_true(Inventory.transfer(wood, null, inv, &"player", 1.0))
	var wood2 := ItemInstance.create(&"legna", "Legna", 2.0)
	assert_false(inv.can_add(wood2), "oltre il peso massimo")
	assert_false(Inventory.transfer(wood2, null, inv, &"player", 1.0))
	assert_eq(inv.items.size(), 1)
	assert_almost(inv.total_weight(), 2.0)


func test_slot_limit() -> void:
	var inv := Inventory.create(&"player", 100.0, 2)
	assert_true(Inventory.transfer(_apple(), null, inv, &"player", 0.0))
	assert_true(Inventory.transfer(_apple(), null, inv, &"player", 0.0))
	assert_false(Inventory.transfer(_apple(), null, inv, &"player", 0.0), "posti finiti")
	assert_eq(inv.count(&"mela"), 2)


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


func test_drop_to_world() -> void:
	var inv := Inventory.create(&"player")
	var apple := _apple()
	Inventory.transfer(apple, null, inv, &"player", 0.0)
	assert_eq(inv.last(), apple)
	assert_true(Inventory.transfer(apple, inv, null, &"player", 1.0))
	assert_true(inv.items.is_empty())
	assert_eq(apple.last_holder(), &"mondo")


func test_unique_ids_and_summary() -> void:
	var inv := Inventory.create(&"player", 20.0)
	var a := _apple()
	var b := _apple()
	assert_true(a.uid != b.uid, "ogni oggetto ha un id unico")
	Inventory.transfer(a, null, inv, &"player", 0.0)
	Inventory.transfer(b, null, inv, &"player", 0.0)
	assert_eq(inv.summary(), "Mela x2 (0.4/20 kg)")
