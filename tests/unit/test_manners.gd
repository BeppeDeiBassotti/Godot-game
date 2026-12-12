extends TestCase
## Il modo di fare di chi ha vicino (scheda 25, R4, sim/perception/manners.gd).


func test_what_is_happening() -> void:
	assert_eq(Manners.happening(0.7, true, false, false, false, false, true), Manners.Event.TOO_CLOSE)
	assert_eq(Manners.happening(0.7, false, true, false, false, false, true), Manners.Event.NONE, "alle spalle non lo sa")
	assert_eq(Manners.happening(1.0, true, false, true, false, false, true), Manners.Event.IN_THE_WAY, "cammina e ce l'ha davanti")
	assert_eq(Manners.happening(4.0, false, true, true, true, false, false), Manners.Event.FOLLOWED)
	assert_eq(Manners.happening(4.0, false, true, true, false, false, false), Manners.Event.NONE, "fermo dietro di lui non lo segue")
	assert_eq(Manners.happening(4.0, false, true, false, true, false, false), Manners.Event.NONE, "lui è fermo: nessuno lo segue")
	assert_eq(Manners.happening(8.0, true, false, false, false, true, true), Manners.Event.AIMED_AT)
	assert_eq(Manners.happening(8.0, false, true, false, false, true, false), Manners.Event.NONE, "se non lo vede non sa della mira")
	assert_eq(Manners.happening(0.7, true, false, false, false, true, true), Manners.Event.AIMED_AT, "la mira viene prima di tutto")


func test_friends_get_more_room() -> void:
	assert_true(Manners.patience(Manners.Event.TOO_CLOSE, 40.0) > Manners.patience(Manners.Event.TOO_CLOSE, 0.0))
	assert_eq(Manners.patience(Manners.Event.FOLLOWED, 40.0), INF, "un amico non è un pedinatore")
	assert_true(Manners.patience(Manners.Event.AIMED_AT, 0.0) < 0.5, "la mira gela subito")


func test_under_aim_the_meek_beg_and_the_brave_defy() -> void:
	assert_eq(Manners.situation(Manners.Event.AIMED_AT, 20.0, 0.0), &"modi_mira_paura")
	assert_eq(Manners.situation(Manners.Event.AIMED_AT, 70.0, 0.0), &"modi_mira_sfida")
	assert_true(Manners.steps_back(Manners.Event.AIMED_AT, 20.0))
	assert_false(Manners.steps_back(Manners.Event.AIMED_AT, 70.0), "chi ha fegato non arretra")
	assert_true(Manners.steps_back(Manners.Event.TOO_CLOSE, 70.0))
	assert_eq(Manners.situation(Manners.Event.TOO_CLOSE, 50.0, 40.0), &"modi_addosso_amico")


func test_every_situation_has_lines() -> void:
	for s: StringName in Manners.LINES:
		assert_true(Manners.fallback(s, seeded_rng()) != "")
	for e: int in Manners.SITUATIONS:
		assert_true(Manners.LINES.has(Manners.SITUATIONS[e]))
