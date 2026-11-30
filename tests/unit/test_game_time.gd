extends TestCase


func test_real_seconds_per_game_hour() -> void:
	var t := GameTime.starting_at(1, 7.0)
	t.advance(GameTime.REAL_SECONDS_PER_GAME_HOUR)
	assert_eq(t.hour_int(), 8)
	assert_eq(t.formatted(), "Lunedì 1 ottobre, 08:00")


func test_day_rollover() -> void:
	var t := GameTime.starting_at(1, 23.5)
	t.advance(GameTime.REAL_SECONDS_PER_GAME_HOUR)
	assert_eq(t.day(), 2)
	assert_eq(t.minute(), 30)
