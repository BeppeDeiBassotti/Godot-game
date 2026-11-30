extends TestCase
## Il cervello semplice degli animali (sim/nature/animal_brain.gd).


func _def() -> AnimalDefinition:
	var d := AnimalDefinition.new()
	d.flee_distance = 10.0
	d.wander_radius = 5.0
	d.sleep_from = 22
	d.sleep_to = 6
	d.health = 20.0
	return d


func test_flees_from_close_threat() -> void:
	var b := AnimalBrain.create(_def(), Vector3.ZERO)
	var mode := b.think(Vector3.ZERO, Vector3(3, 0, 0), null, 12.0, 0.0, 0.4, seeded_rng())
	assert_eq(mode, AnimalBrain.Mode.FLEE)
	assert_true(b.target.x < 0.0, "scappa dalla parte opposta")


func test_ignores_far_threat_and_wanders_near_home() -> void:
	var b := AnimalBrain.create(_def(), Vector3(10, 0, 10))
	var rng := seeded_rng()
	var wandered := false
	for i in 50:
		if b.think(Vector3(10, 0, 10), Vector3(40, 0, 0), null, 12.0, 0.0, 0.4, rng) == AnimalBrain.Mode.WANDER:
			wandered = true
			break
	assert_true(wandered)
	assert_true(Vector3(10, 0, 10).distance_to(b.target) <= 5.01)


func test_sleeps_at_night_and_follows_owner_by_day() -> void:
	var d := _def()
	d.flee_distance = 0.0
	var b := AnimalBrain.create(d, Vector3.ZERO)
	assert_eq(b.think(Vector3.ZERO, null, Vector3(20, 0, 0), 23.0, 0.0, 0.4, seeded_rng()), AnimalBrain.Mode.SLEEP)
	assert_eq(b.think(Vector3.ZERO, null, Vector3(20, 0, 0), 9.0, 0.0, 0.4, seeded_rng()), AnimalBrain.Mode.FOLLOW)
	assert_eq(b.target, Vector3(20, 0, 0))


func test_boar_charges_when_hurt_and_dies() -> void:
	var d := _def()
	d.charges_when_hurt = true
	var b := AnimalBrain.create(d, Vector3.ZERO)
	assert_false(b.hurt(5.0, 10.0))
	assert_eq(b.think(Vector3.ZERO, Vector3(4, 0, 0), null, 12.0, 10.1, 0.4, seeded_rng()), AnimalBrain.Mode.CHARGE)
	assert_true(b.hurt(50.0, 10.2))
	assert_eq(b.mode, AnimalBrain.Mode.DEAD)


func test_real_animals_have_models_and_loot_items() -> void:
	for id: StringName in [&"cinghiale", &"lepre", &"gatto", &"cane_ottavio", &"maiale_ernesto", &"mucca", &"capra"]:
		var d := load("res://data/animali/%s.tres" % id) as AnimalDefinition
		assert_not_null(d, String(id))
		if d == null:
			continue
		assert_true(ResourceLoader.exists(d.model_path), "modello di %s" % id)
		for item_id: Variant in d.loot:
			assert_not_null(ItemDefinition.find(StringName(item_id)), "bottino %s di %s" % [item_id, id])
	var pig := load("res://data/animali/maiale_ernesto.tres") as AnimalDefinition
	assert_true(pig.truffle_finder and pig.owner_id == &"ernesto")
