extends TestCase
## Chi va a vedere e chi resta a guardare (scheda 25, R3, sim/perception/investigate.gd).


func test_one_goes_the_others_watch() -> void:
	assert_eq(Investigate.role(&"scasso", Reflex.Grade.TURN, 8.0, 50.0, 50.0, false, 0), Investigate.Role.GO)
	assert_eq(Investigate.role(&"scasso", Reflex.Grade.TURN, 8.0, 50.0, 50.0, false, 1), Investigate.Role.WATCH, "c'è già uno che va")
	assert_eq(Investigate.role(&"a_terra", Reflex.Grade.STARTLE, 8.0, 50.0, 50.0, false, 1), Investigate.Role.GO, "da uno a terra vanno in due")
	assert_eq(Investigate.role(&"a_terra", Reflex.Grade.STARTLE, 8.0, 50.0, 50.0, false, 2), Investigate.Role.WATCH)


func test_it_takes_guts_or_curiosity() -> void:
	assert_eq(Investigate.role(&"scasso", Reflex.Grade.TURN, 8.0, 10.0, 30.0, false, 0), Investigate.Role.WATCH, "pauroso e poco curioso: guarda")
	assert_eq(Investigate.role(&"scasso", Reflex.Grade.TURN, 8.0, 10.0, 80.0, false, 0), Investigate.Role.GO, "pauroso ma curioso: va")
	assert_eq(Investigate.role(&"scasso", Reflex.Grade.TURN, 8.0, 60.0, 80.0, true, 0), Investigate.Role.WATCH, "un bambino non va")
	assert_eq(Investigate.role(&"scasso", Reflex.Grade.TURN, 40.0, 60.0, 80.0, false, 0), Investigate.Role.WATCH, "troppo lontano")


func test_nobody_walks_towards_gunfire_or_for_a_glance() -> void:
	assert_eq(Investigate.role(&"sparo", Reflex.Grade.STARTLE, 8.0, 90.0, 90.0, false, 0), Investigate.Role.NONE)
	assert_eq(Investigate.role(&"caduta", Reflex.Grade.TURN, 2.0, 90.0, 90.0, false, 0), Investigate.Role.NONE, "una mela caduta si guarda e basta")
	assert_eq(Investigate.role(&"scasso", Reflex.Grade.GLANCE, 8.0, 90.0, 90.0, false, 0), Investigate.Role.NONE)
	assert_eq(Investigate.role(&"porta", Reflex.Grade.TURN, 3.0, 90.0, 90.0, false, 0), Investigate.Role.NONE, "una porta di notte si guarda, non si va a piantarsi sulla soglia")


func test_lines_exist() -> void:
	for s: StringName in [&"controllo_vado", &"controllo_niente", &"controllo_a_terra"]:
		assert_true(Investigate.fallback(s, seeded_rng()) != "")
