extends TestCase
## "Bere" va alla fonte aperta più vicina, preferendo quella di casa.


func _setup(npc_pos: Vector3, hour: float) -> Array:
	var mind := NpcMind.new()
	mind.npc_id = &"ernesto"
	mind.home_place = &"casa_ernesto"
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = hour
	ctx.places = TestPlaces.village()
	ctx.npc_positions[&"ernesto"] = npc_pos
	var drink := NpcAction.new()
	drink.target_tag = &"acqua"
	return [mind, ctx, drink]


func test_prefers_home_even_if_a_bit_farther() -> void:
	# Fontana in piazza a ~8 m, lavello di casa a ~11 m: vince casa.
	var s := _setup(Vector3(-7, 0, 6), 9.0)
	assert_eq(s[2].choose_target(s[0], s[1]), &"casa_ernesto")


func test_uses_public_fountain_when_home_is_far() -> void:
	var s := _setup(Vector3(3, 0, 1), 9.0)
	assert_eq(s[2].choose_target(s[0], s[1]), &"piazzetta")


func test_bar_water_only_when_open() -> void:
	var near_bar := Vector3(14, 0, -1)
	var open := _setup(near_bar, 20.0)
	assert_eq(open[2].choose_target(open[0], open[1]), &"osteria", "osteria aperta: acqua gratis al bancone")
	var closed := _setup(near_bar, 8.0)
	assert_eq(closed[2].choose_target(closed[0], closed[1]), &"piazzetta", "osteria chiusa: fontana")


func test_no_water_means_zero_score() -> void:
	var s := _setup(Vector3.ZERO, 9.0)
	s[1].places = {}
	assert_almost(s[2].score(s[0], s[1]), 0.0)
