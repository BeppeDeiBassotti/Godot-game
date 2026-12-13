extends TestCase
## Il primo riflesso (scheda 25, sim/perception/reflex.gd): quanto forte, quando, quanto a lungo.


func test_a_shot_startles_nearby_and_only_turns_heads_far_away() -> void:
	assert_eq(Reflex.grade(&"sparo", 10.0, 60.0, false), Reflex.Grade.STARTLE, "vicino si sobbalza")
	assert_eq(Reflex.grade(&"sparo", 50.0, 60.0, false), Reflex.Grade.TURN, "lontano ci si volta")
	assert_eq(Reflex.grade(&"sparo", 70.0, 60.0, false), Reflex.Grade.NONE, "oltre il raggio niente")
	assert_eq(Reflex.grade(&"sparo", 10.0, 60.0, true), Reflex.Grade.NONE, "chi dorme non ha riflessi")


func test_a_falling_thing_is_a_glance_or_a_turn_when_close() -> void:
	assert_eq(Reflex.grade(&"caduta", 5.0, 6.0, false), Reflex.Grade.NONE, "al limite non la nota nemmeno")
	assert_eq(Reflex.grade(&"caduta", 3.5, 6.0, false), Reflex.Grade.GLANCE)
	assert_eq(Reflex.grade(&"caduta", 1.5, 6.0, false), Reflex.Grade.TURN, "ai piedi: si gira a guardare")


func test_an_unknown_noise_makes_people_turn() -> void:
	assert_eq(Reflex.grade(&"scasso", 4.0, 20.0, false), Reflex.Grade.TURN)


func test_character_changes_the_reflex() -> void:
	assert_eq(Reflex.temper(Reflex.Grade.STARTLE, &"sparo", 80.0, 50.0), Reflex.Grade.TURN, "chi ha fegato non sobbalza")
	assert_eq(Reflex.temper(Reflex.Grade.STARTLE, &"sparo", 20.0, 50.0), Reflex.Grade.STARTLE)
	assert_eq(Reflex.temper(Reflex.Grade.GLANCE, &"caduta", 30.0, 90.0), Reflex.Grade.TURN, "il curioso si gira anche per poco")
	assert_eq(Reflex.temper(Reflex.Grade.TURN, &"scasso", 30.0, 10.0), Reflex.Grade.GLANCE, "chi non è curioso dà un'occhiata")
	assert_eq(Reflex.temper(Reflex.Grade.TURN, &"sparo", 30.0, 10.0), Reflex.Grade.TURN, "per un pericolo la curiosità non c'entra")


func test_the_third_shot_in_a_row_startles_nobody() -> void:
	var g := Reflex.habituated(Reflex.Grade.STARTLE, 1.0)
	assert_eq(g, Reflex.Grade.TURN)
	g = Reflex.habituated(Reflex.habituated(g, 1.0), 1.0)
	assert_eq(g, Reflex.Grade.NONE, "ormai ha capito")
	assert_eq(Reflex.habituated(Reflex.Grade.STARTLE, 30.0), Reflex.Grade.STARTLE, "dopo un po' sobbalza di nuovo")
	assert_eq(Reflex.habituated(Reflex.Grade.STARTLE, -1.0), Reflex.Grade.STARTLE, "la prima volta sempre")


func test_nobody_reacts_at_the_same_instant_and_all_within_a_second() -> void:
	var rng := seeded_rng()
	var seen := {}
	for i in 40:
		var d := Reflex.delay(Reflex.Grade.STARTLE, 1.0, rng)
		assert_true(d >= 0.15 and d <= 0.4, "un sobbalzo parte tra 0,15 e 0,4 secondi (%.2f)" % d)
		seen[snappedf(d, 0.001)] = true
	assert_true(seen.size() > 30, "tempi diversi per ognuno")
	assert_true(Reflex.delay(Reflex.Grade.GLANCE, 0.8, rng) <= 0.9 / 0.8 + 0.001)


func test_the_curious_look_longer() -> void:
	var a := Reflex.hold(Reflex.Grade.TURN, 100.0, seeded_rng())
	var b := Reflex.hold(Reflex.Grade.TURN, 0.0, seeded_rng())
	assert_true(a > b)


func test_no_chorus() -> void:
	var rng := seeded_rng()
	assert_false(Reflex.speaks(Reflex.Grade.GLANCE, &"caduta", 100.0, -1.0, rng), "per un'occhiata non si parla")
	assert_false(Reflex.speaks(Reflex.Grade.STARTLE, &"sparo", 100.0, 0.5, rng), "un altro l'ha appena detto")
	assert_false(Reflex.speaks(Reflex.Grade.STARTLE, &"campana", 100.0, -1.0, rng), "senza battuta non si parla")
	# revisione M5: uno sparo a dieci metri strappa sempre un grido, anche al più taciturno
	assert_true(Reflex.shouts(&"sparo", 10.0))
	assert_false(Reflex.shouts(&"sparo", 40.0))
	assert_false(Reflex.shouts(&"caduta", 2.0))
	for i in 20:
		assert_true(Reflex.speaks(Reflex.Grade.TURN, &"sparo", 0.0, -1.0, rng, true))
	assert_eq(Reflex.grade(&"guaito", 8.0, AnimalHarm.YELP_RADIUS, false), Reflex.Grade.TURN, "una bestia che guaisce fa girare")
	var said := 0
	for i in 100:
		if Reflex.speaks(Reflex.Grade.STARTLE, &"sparo", 80.0, -1.0, rng):
			said += 1
	assert_true(said > 60 and said < 100, "quasi sempre, non sempre (%d)" % said)


func test_every_line_has_fallbacks() -> void:
	for kind: StringName in Reflex.KINDS:
		var situation: StringName = Reflex.KINDS[kind]["line"]
		if situation != &"":
			assert_true(Reflex.fallback(situation, seeded_rng()) != "", "%s ha una battuta" % situation)
	assert_true(Reflex.fallback(Reflex.DEFAULT["line"], seeded_rng()) != "")


func test_sight_is_quick_at_the_new_time_scale() -> void:
	# un'ora di gioco = 150 secondi veri: guardato in pieno da vicino, visto entro un secondo
	var a := Awareness.create(&"player")
	var steps := 0
	while not a.detected and steps < 100:
		a.update(1.0, 0.0, 0.1 / GameTime.REAL_SECONDS_PER_GAME_HOUR, 0.0)
		steps += 1
	assert_true(steps <= 8, "visto in %.1f secondi" % (steps * 0.1))
	assert_true(a.seeing)
	a.update(0.0, 0.5, 0.001, 0.0)
	assert_false(a.seeing, "adesso lo sente soltanto")


func test_a_door_is_a_glance_but_not_for_who_opened_it() -> void:
	assert_eq(Reflex.grade(&"porta", 3.0, 6.0, false), Reflex.Grade.GLANCE)
	assert_eq(Reflex.grade(&"porta", 1.2, 6.0, false), Reflex.Grade.NONE, "l'ha aperta lui")
	assert_eq(Reflex.grade(&"sparo", 0.5, 60.0, false), Reflex.Grade.NONE, "lo stimolo è suo")


func test_at_night_people_are_jumpier() -> void:
	assert_eq(Reflex.grade(&"porta", 3.0, 6.0, false, true), Reflex.Grade.TURN, "di notte una porta fa girare")
	assert_eq(Reflex.grade(&"caduta", 3.5, 6.0, false, true), Reflex.Grade.TURN)
	assert_eq(Reflex.grade(&"sparo", 10.0, 60.0, false, true), Reflex.Grade.STARTLE, "il sobbalzo resta sobbalzo")
