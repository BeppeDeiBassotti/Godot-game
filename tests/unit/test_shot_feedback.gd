extends TestCase
## I conti di quando ti sparano (sim/combat/shot_feedback.gd): da che parte, quanto vicino.


func test_bearing_front_right_back_left() -> void:
	var fwd := Vector3(0, 0, -1)
	assert_almost(ShotFeedback.bearing(fwd, Vector3(0, 0, -5)), 0.0, 0.01, "davanti")
	assert_almost(ShotFeedback.bearing(fwd, Vector3(5, 0, 0)), PI / 2.0, 0.01, "a destra")
	assert_almost(ShotFeedback.bearing(fwd, Vector3(-5, 0, 0)), -PI / 2.0, 0.01, "a sinistra")
	assert_almost(absf(ShotFeedback.bearing(fwd, Vector3(0, 0, 5))), PI, 0.01, "dietro")


func test_bearing_ignores_height() -> void:
	assert_almost(ShotFeedback.bearing(Vector3(0, 0.5, -1), Vector3(5, 9, 0)), PI / 2.0, 0.01, "l'altezza non conta")


func test_closeness_grows_when_the_bullet_passes_nearer() -> void:
	var a := Vector3(0, 1.5, 0)
	var b := Vector3(0, 1.5, -40)
	var far := ShotFeedback.closeness(a, b, Vector3(3.0, 1.5, -20))
	var near := ShotFeedback.closeness(a, b, Vector3(0.3, 1.5, -20))
	assert_true(near > far and far > 0.0, "più vicino = più forte")
	assert_eq(ShotFeedback.closeness(a, b, Vector3(8.0, 1.5, -20)), 0.0, "lontano non si sente")


func test_closeness_ignores_a_shot_going_away_or_stopped_short() -> void:
	var a := Vector3(0, 1.5, 0)
	assert_eq(ShotFeedback.closeness(a, Vector3(0, 1.5, -40), Vector3(0, 1.5, 5)), 0.0, "alle spalle della canna")
	assert_eq(ShotFeedback.closeness(a, Vector3(0, 1.5, -10), Vector3(0, 1.5, -40)), 0.0, "finito contro un muro prima")


func test_hit_strength_has_a_floor_and_a_ceiling() -> void:
	assert_eq(ShotFeedback.hit_strength(1.0, 100.0), ShotFeedback.MIN_HIT)
	assert_eq(ShotFeedback.hit_strength(90.0, 100.0), 1.0)
