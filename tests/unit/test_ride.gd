extends TestCase
## Cavalcare (sim/nature/ride_rules.gd): la sella, cosa fa E sul cavallo, la velocità.


func test_action_needs_the_saddle() -> void:
	assert_eq(RideRules.action(false, false, true), RideRules.PET, "una mucca non si monta")
	assert_eq(RideRules.action(true, false, false), RideRules.NEEDS_SADDLE, "senza sella no")
	assert_eq(RideRules.action(true, false, true), RideRules.SADDLE_AND_MOUNT, "con la sella la mette e monta")
	assert_eq(RideRules.action(true, true, false), RideRules.MOUNT, "sellato: basta salire")


func test_hint_texts() -> void:
	assert_true(RideRules.hint(RideRules.MOUNT, "", "il cavallo").contains("monta"), "suggerimento di salita")
	assert_true(RideRules.hint(RideRules.SADDLE_AND_MOUNT, "", "il cavallo").contains("sella"), "suggerimento con la sella")
	assert_eq(RideRules.hint(RideRules.PET, "E: accarezza", "x"), "E: accarezza", "altrimenti la carezza")


func test_velocity_walk_gallop_backwards() -> void:
	var fwd := Vector3(0, 0, -1)
	assert_almost(RideRules.target_velocity(fwd, false, false).length(), RideRules.TROT_SPEED, 0.01, "passo")
	assert_almost(RideRules.target_velocity(fwd, false, true).length(), RideRules.GALLOP_SPEED, 0.01, "galoppo")
	assert_true(RideRules.target_velocity(fwd, true, true).length() < RideRules.TROT_SPEED, "indietro piano, anche con Maiusc")
	assert_eq(RideRules.target_velocity(Vector3.ZERO, false, true), Vector3.ZERO, "fermo se nessun tasto")


func test_saddle_is_saved_with_the_horse() -> void:
	var reg := AnimalRegistry.new()
	reg.register(&"cavallo", &"", &"cascina")
	assert_false(reg.is_saddled(&"cavallo"), "all'inizio senza sella")
	reg.set_saddled(&"cavallo", true)
	var back := AnimalRegistry.new()
	back.load_dict(JSON.parse_string(JSON.stringify(reg.to_dict())))
	assert_true(back.is_saddled(&"cavallo"), "la sella resta dopo il salvataggio")
	var old := AnimalRegistry.new()
	old.load_dict({"cavallo": {"owner": "", "home": "cascina"}})
	assert_false(old.is_saddled(&"cavallo"), "un salvataggio vecchio si carica")


func test_saddle_item_and_horse_exist() -> void:
	var def := ItemDefinition.find(RideRules.SADDLE_ID)
	assert_true(def != null, "la sella è un oggetto")
	assert_false(def.is_bulky(), "la sella si porta in tasca")
	var horse := load("res://data/animali/cavallo.tres") as AnimalDefinition
	assert_true(horse.rideable, "il cavallo si può montare")
