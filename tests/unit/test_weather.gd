extends TestCase
## Meteo del giorno (sim/world/weather.gd): deterministico, primo giorno sereno, tutti i tipi possibili.


func test_first_day_is_clear_and_same_day_same_weather() -> void:
	assert_eq(Weather.for_day(1), Weather.Kind.SERENO)
	for d in range(2, 40):
		assert_eq(Weather.for_day(d), Weather.for_day(d), "stesso giorno, stesso tempo")


func test_all_kinds_happen_in_a_season() -> void:
	var seen := {}
	for d in range(1, 91):
		seen[Weather.for_day(d)] = true
	assert_true(seen.has(Weather.Kind.SERENO) and seen.has(Weather.Kind.VELATO) and seen.has(Weather.Kind.NEBBIOSO), "in tre mesi capitano tutti e tre i tempi")
