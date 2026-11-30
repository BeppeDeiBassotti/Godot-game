extends TestCase


func test_one_real_minute_is_one_game_hour() -> void:
	var t := GameTime.starting_at(1, 7.0)
	t.advance(60.0)
	assert_eq(t.hour_int(), 8)
	assert_eq(t.formatted(), "Lunedì 1 ottobre, 08:00")


func test_day_rollover() -> void:
	var t := GameTime.starting_at(1, 23.5)
	t.advance(60.0)
	assert_eq(t.day(), 2)
	assert_eq(t.minute(), 30)
