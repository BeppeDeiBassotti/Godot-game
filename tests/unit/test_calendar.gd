extends TestCase
## Calendario: il giorno 1 è lunedì 1 ottobre, anno di 12 mesi da 30 giorni.


func test_first_day_is_monday_first_of_october() -> void:
	var t := GameTime.starting_at(1, 8.0)
	assert_eq(t.weekday(), 0)
	assert_eq(t.weekday_name(), "lunedì")
	assert_eq(t.date_string(), "Lunedì 1 ottobre")
	assert_eq(t.season(), &"autunno")


func test_week_and_month_roll_over() -> void:
	assert_eq(GameTime.starting_at(7, 8.0).weekday(), GameTime.SUNDAY)
	assert_eq(GameTime.starting_at(8, 8.0).weekday(), 0)
	var nov := GameTime.starting_at(31, 8.0)
	assert_eq(nov.date_string(), "Mercoledì 1 novembre")


func test_seasons() -> void:
	assert_eq(GameTime.season_of_month(0), &"inverno")
	assert_eq(GameTime.season_of_month(3), &"primavera")
	assert_eq(GameTime.season_of_month(6), &"estate")
	assert_eq(GameTime.season_of_month(9), &"autunno")
	# 1 ottobre + 92 giorni = 3 gennaio: inverno.
	assert_eq(GameTime.starting_at(93, 8.0).season(), &"inverno")


func test_weekday_consideration() -> void:
	var c := WeekdayConsideration.new()
	c.days = [GameTime.SUNDAY]
	var ctx := WorldContext.new()
	ctx.day = 7
	assert_eq(c.evaluate(NpcMind.new(), ctx), 1.0)
	ctx.day = 8
	assert_eq(c.evaluate(NpcMind.new(), ctx), 0.0)
