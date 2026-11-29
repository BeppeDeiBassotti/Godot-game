extends TestCase
## TerrainZones: zone, quote, torrente e alberi vicini, su dati costruiti a mano
## e sul file vero della valle.


func _small() -> TerrainZones:
	var z := TerrainZones.new()
	# griglia 3x3 di 10 m: quota = 10 * i (sale verso +X)
	var h := []
	for i in 3:
		for j in 3:
			h.append(10.0 * i)
	z.setup({
		"size": 20.0, "cell": 10.0, "n": 3, "heights": h,
		"river": [[-30, 0, -10], [-30, 0, 10]], "river_half_width": 1.0,
		"pastures": [[5, 5, 2]], "village_radius": 0.5,
		"bands": [["bassa", 5.0], ["alta", 15.0]],
		"species": ["faggio", "abete_rosso"],
		"trees": [[1, 0, 1, 0, 1, 0], [2, 0, 1, 1, 1, 0], [8, 0, 8, 1, 1, 0]],
	})
	return z


func test_altitude_is_interpolated() -> void:
	var z := _small()
	assert_almost(z.altitude_at(Vector3(-10, 0, 0)), 0.0)
	assert_almost(z.altitude_at(Vector3(-5, 0, 0)), 5.0)
	assert_almost(z.altitude_slm(Vector3(0, 0, 0)), 800.0 + 4.0 * 10.0)


func test_zones() -> void:
	var z := _small()
	assert_eq(z.zone_at(Vector3(-25, 0, 0)), &"torrente")
	assert_eq(z.zone_at(Vector3(5, 0, 5)), &"pascolo")
	assert_eq(z.zone_at(Vector3(-6, 0, 3)), &"bassa", "quota 4")
	assert_eq(z.zone_at(Vector3(4, 0, -3)), &"alta", "quota 14")
	assert_eq(z.zone_at(Vector3(9.9, 0, -9)), &"alpeggio", "quota ~20")


func test_river_distance() -> void:
	var z := _small()
	assert_almost(z.distance_to_river(Vector3(-30, 0, 3)), 0.0)
	assert_almost(z.distance_to_river(Vector3(-24, 0, 3)), 5.0)


func test_trees_near_sorted_by_distance() -> void:
	var z := _small()
	var near := z.trees_near(Vector3(0, 0, 0), 3.0)
	assert_eq(near.size(), 2)
	assert_eq(near[0].species, &"faggio")
	assert_eq(near[1].species, &"abete_rosso")
	assert_eq(z.species_near(Vector3(0, 0, 0), 20.0).get(&"abete_rosso", 0), 2)


func test_real_valley_data() -> void:
	var z := TerrainZones.load_from(TerrainZones.DEFAULT_PATH)
	assert_true(z.tree_positions.size() > 1000, "il bosco ha migliaia di alberi")
	assert_eq(z.zone_at(Vector3(0, 0, 0)), &"paese")
	assert_almost(z.altitude_at(Vector3(0, 0, 0)), 0.0, 0.05, "la piazza è a quota 0")
	assert_eq(z.zone_at(Vector3(48, 0, 0)), &"torrente", "il torrente passa 48 m a est")
	assert_true(z.is_pasture(Vector3(-62, 0, 62)), "pascolo della cascina")
	assert_eq(z.zone_at(Vector3(-20, 0, 120)), &"bassa", "fondovalle a sud")
	assert_eq(z.zone_at(Vector3(-100, 0, 60)), &"media", "primo versante")
	assert_eq(z.zone_at(Vector3(150, 0, -100)), &"alta", "versante alto")
