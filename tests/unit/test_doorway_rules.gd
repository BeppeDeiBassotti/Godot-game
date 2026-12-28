extends TestCase
## Scheda 24, A2: chi passa per primo da una porta.


func test_first_comes_first_passes() -> void:
	assert_eq(DoorwayRules.holder_after(&"", INF, 0.0, &"rosa"), &"rosa", "porta libera: passa")
	assert_eq(DoorwayRules.holder_after(&"rosa", 0.8, 1.0, &"gigi"), &"rosa", "Rosa è nel vano: Gigi aspetta")
	assert_eq(DoorwayRules.holder_after(&"rosa", 0.8, 1.0, &"rosa"), &"rosa")


func test_turn_ends_when_through_or_too_long() -> void:
	assert_eq(DoorwayRules.holder_after(&"rosa", DoorwayRules.RELEASE_RADIUS + 0.1, 1.0, &"gigi"), &"gigi", "Rosa è passata")
	assert_eq(DoorwayRules.holder_after(&"rosa", 0.5, DoorwayRules.MAX_TURN_SECONDS + 0.1, &"gigi"), &"gigi", "Rosa si è piantata nel vano: tocca a Gigi")


func test_only_who_is_at_the_door_waits_and_not_forever() -> void:
	assert_true(DoorwayRules.must_wait(1.5, false, 0.0))
	assert_false(DoorwayRules.must_wait(1.5, true, 0.0), "tocca a lui")
	assert_false(DoorwayRules.must_wait(5.0, false, 0.0), "lontano dalla porta non aspetta")
	assert_false(DoorwayRules.must_wait(1.5, false, DoorwayRules.MAX_WAIT_SECONDS + 0.1), "dopo un po' passa comunque")


func test_same_way_follows_opposite_way_waits() -> void:
	assert_true(DoorwayRules.may_follow(1, 1), "escono tutti dall'osteria: si va in fila")
	assert_false(DoorwayRules.may_follow(1, -1), "uno entra e uno esce: si aspetta il turno")
	assert_false(DoorwayRules.may_follow(0, 0), "nel vano non si sa da che parte: niente scorciatoia")
