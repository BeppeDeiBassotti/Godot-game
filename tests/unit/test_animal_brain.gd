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


# --- carezze ---------------------------------------------------------------------------

func _tame() -> AnimalDefinition:
	var d := _def()
	d.flee_distance = 2.5
	d.pet_name = "il gatto"
	d.pet_reaction = "fa le fusa"
	return d


func test_wild_animals_cannot_be_petted() -> void:
	var b := AnimalBrain.create(_def(), Vector3.ZERO)
	assert_false(b.can_be_petted())
	assert_eq(b.pet(1.0, seeded_rng()), AnimalBrain.PetResult.NO)


func test_crouching_lets_you_get_close() -> void:
	var b := AnimalBrain.create(_tame(), Vector3.ZERO)
	var close := Vector3(1.5, 0, 0)
	assert_eq(b.think(Vector3.ZERO, close, null, 12.0, 1.0, 0.4, seeded_rng()), AnimalBrain.Mode.FLEE, "in piedi lo spaventi")
	b.mode = AnimalBrain.Mode.IDLE
	b.threat_crouching = true
	assert_true(b.think(Vector3.ZERO, close, null, 12.0, 1.0, 0.4, seeded_rng()) != AnimalBrain.Mode.FLEE, "accovacciato no")


func test_petting_calms_it_for_a_while() -> void:
	var b := AnimalBrain.create(_tame(), Vector3.ZERO)
	var rng := seeded_rng()
	assert_eq(b.pet(10.0, rng), AnimalBrain.PetResult.ACCEPTS)
	assert_eq(b.mode, AnimalBrain.Mode.IDLE)
	# subito dopo resta lì anche se gli stai accanto in piedi
	assert_true(b.think(Vector3.ZERO, Vector3(0.6, 0, 0), null, 12.0, 10.2, 0.4, rng) != AnimalBrain.Mode.FLEE)
	# dopo un'ora torna come prima
	assert_eq(b.think(Vector3.ZERO, Vector3(0.6, 0, 0), null, 12.0, 11.5, 0.4, rng), AnimalBrain.Mode.FLEE)


func test_hurt_animals_shy_away_from_a_caress() -> void:
	var b := AnimalBrain.create(_tame(), Vector3.ZERO)
	b.hurt(2.0, 5.0)
	assert_eq(b.pet(6.0, seeded_rng()), AnimalBrain.PetResult.SHIES, "ferito da poco non si fa toccare")
	assert_eq(b.pet(5.0 + AnimalBrain.WARY_HOURS + 0.1, seeded_rng()), AnimalBrain.PetResult.ACCEPTS, "col tempo se lo dimentica")
	b.hurt(100.0, 20.0)
	assert_eq(b.pet(30.0, seeded_rng()), AnimalBrain.PetResult.NO, "morto no")


func test_village_animals_can_be_petted_wild_ones_not() -> void:
	for id: StringName in [&"gatto", &"cane_ottavio", &"maiale_ernesto", &"mucca", &"capra"]:
		var d := load("res://data/animali/%s.tres" % id) as AnimalDefinition
		assert_true(d.pet_reaction != "" and d.pet_name != "", "%s si accarezza" % id)
	for id: StringName in [&"cinghiale", &"lepre"]:
		var d := load("res://data/animali/%s.tres" % id) as AnimalDefinition
		assert_eq(d.pet_reaction, "", "%s è selvatico" % id)
