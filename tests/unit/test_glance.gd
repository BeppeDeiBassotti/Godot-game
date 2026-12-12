extends TestCase
## A chi dà un'occhiata un abitante (scheda 25, R2, sim/perception/glance.gd).


func _o(id: StringName, distance: float, angle := 0.0, speed := 0.0, down := false) -> Dictionary:
	return {"id": id, "distance": distance, "angle": angle, "speed": speed, "down": down}


func test_someone_down_comes_first() -> void:
	var pick := Glance.choose([_o(&"rosa", 2.0, 0.0, 1.4), _o(&"gigi", 9.0, 30.0, 0.0, true)], {}, 50.0, 50.0, seeded_rng())
	assert_eq(pick["id"], &"gigi")
	assert_eq(pick["kind"], Glance.Kind.DOWN)


func test_someone_down_is_noticed_once_a_minute_and_not_behind() -> void:
	assert_true(Glance.choose([_o(&"gigi", 5.0, 0.0, 0.0, true)], {&"gigi": 20.0}, 50.0, 50.0, seeded_rng()).is_empty())
	assert_true(Glance.choose([_o(&"gigi", 5.0, 150.0, 0.0, true)], {}, 50.0, 50.0, seeded_rng()).is_empty(), "alle spalle non lo vede")
	assert_false(Glance.choose([_o(&"gigi", 5.0, 0.0, 0.0, true)], {&"gigi": 90.0}, 50.0, 50.0, seeded_rng()).is_empty())


func test_passersby_the_nearest_wins_and_standing_far_is_ignored() -> void:
	var pick := Glance.choose([_o(&"rosa", 5.0, 0.0, 1.4), _o(&"pina", 3.0, 20.0, 1.4)], {}, 100.0, 100.0, seeded_rng())
	assert_eq(pick["id"], &"pina")
	assert_true(Glance.choose([_o(&"rosa", 5.0, 0.0, 0.0)], {}, 100.0, 100.0, seeded_rng()).is_empty(), "ferma a cinque metri: niente")
	assert_false(Glance.choose([_o(&"rosa", 2.0, 0.0, 0.0)], {}, 100.0, 100.0, seeded_rng()).is_empty(), "ferma a due metri: la nota")
	assert_true(Glance.choose([_o(&"rosa", 3.0, 0.0, 1.4)], {&"rosa": 2.0}, 100.0, 100.0, seeded_rng()).is_empty(), "l'ha appena guardata")


func test_the_curious_look_up_more_often() -> void:
	var rng := seeded_rng()
	var curious := 0
	var dull := 0
	for i in 200:
		if Glance.choose([_o(&"rosa", 3.0, 0.0, 1.4)], {}, 95.0, 95.0, rng).get("kind") == Glance.Kind.PASSERBY:
			curious += 1
		if Glance.choose([_o(&"rosa", 3.0, 0.0, 1.4)], {}, 5.0, 5.0, rng).get("kind") == Glance.Kind.PASSERBY:
			dull += 1
	assert_true(curious > dull + 40, "%d contro %d" % [curious, dull])


func test_a_wave_only_for_who_they_like_and_not_every_time() -> void:
	assert_false(Glance.greets(0.0, INF, 100.0, seeded_rng()), "a chi non stima niente cenno")
	assert_false(Glance.greets(50.0, 30.0, 100.0, seeded_rng()), "l'ha appena salutato")
	var rng := seeded_rng()
	var waves := 0
	for i in 100:
		if Glance.greets(50.0, INF, 80.0, rng):
			waves += 1
	assert_true(waves > 50 and waves < 100)
