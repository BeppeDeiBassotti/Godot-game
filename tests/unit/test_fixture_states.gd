extends "res://tests/test_case.gd"
## Porte aperte, stufe accese e colpi nei caricatori: lo stato che prima stava solo
## nei nodi e dopo un caricamento si perdeva (FixtureStates, ItemInstance.firearm).


func _via_json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(SaveCodec.plain(d)))


func test_doors_and_fires_round_trip() -> void:
	var f := FixtureStates.new()
	f.set_door(&"porta_casa_rosa", FixtureStates.DoorState.OPEN)
	f.set_door(&"porta_osteria", FixtureStates.DoorState.OPEN_BY_NPC)
	f.set_door(&"porta_chiesa", FixtureStates.DoorState.OPEN)
	f.set_door(&"porta_chiesa", FixtureStates.DoorState.CLOSED)
	f.set_fire(&"stufa_casa_ernesto", 31.5)
	var g := FixtureStates.new()
	g.load_dict(_via_json(f.to_dict()))
	assert_eq(g.door(&"porta_casa_rosa"), FixtureStates.DoorState.OPEN)
	assert_eq(g.door(&"porta_osteria"), FixtureStates.DoorState.OPEN_BY_NPC)
	assert_false(g.is_door_open(&"porta_chiesa"), "richiusa: non è nell'elenco")
	assert_false(g.is_door_open(&"mai_vista"))
	assert_true(g.is_lit(&"stufa_casa_ernesto", 30.0))
	assert_false(g.is_lit(&"stufa_casa_ernesto", 32.0))
	assert_false(g.is_lit(&"stufa_mai_vista", 0.0))


func test_door_states_are_saved_by_name() -> void:
	var f := FixtureStates.new()
	f.set_door(&"porta", FixtureStates.DoorState.OPEN_BY_NPC)
	assert_eq(f.to_dict()["doors"]["porta"], "OPEN_BY_NPC")


func test_old_save_without_the_section_loads_as_all_closed() -> void:
	var f := FixtureStates.new()
	f.set_door(&"porta", FixtureStates.DoorState.OPEN)
	f.load_dict({})
	assert_false(f.is_door_open(&"porta"))


func test_cold_fires_are_forgotten() -> void:
	var f := FixtureStates.new()
	f.set_fire(&"a", 10.0)
	f.set_fire(&"b", 20.0)
	f.forget_cold(15.0)
	assert_false(f.fires.has(&"a"))
	assert_true(f.fires.has(&"b"))


func test_magazine_travels_with_the_gun_and_is_saved() -> void:
	var def := ItemDefinition.find(&"pistola")
	var weapon := WeaponData.for_item(&"pistola")
	assert_not_null(weapon)
	var gun := ItemInstance.create(def, 7)
	var state := gun.firearm_for(weapon)
	assert_eq(state.magazine, weapon.magazine_size, "nuova: piena")
	state.fire(seeded_rng())
	state.fire(seeded_rng())
	state.cooldown = 0.0
	state.add_ammo(5)
	assert_eq(gun.firearm_for(weapon), state, "sempre lo stesso stato: non si riempie rimettendola in mano")
	var back := ItemInstance.from_dict(_via_json(gun.to_dict()))
	assert_eq(back.to_dict()["firearm"]["magazine"], state.magazine, "non ancora impugnata: i colpi salvati restano")
	var again := back.firearm_for(weapon)
	assert_eq(again.magazine, state.magazine)
	assert_eq(again.reserve, state.reserve)


func test_an_item_that_is_not_a_gun_saves_no_firearm() -> void:
	var apple := ItemInstance.create(ItemDefinition.find(&"mela"), 3)
	assert_false(apple.to_dict().has("firearm"))
