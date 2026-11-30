extends TestCase
## Feeling dei comandi: regole pure (sim/feel/) e valori sensati nel file dei parametri.


func test_params_load_and_are_sane() -> void:
	var p := FeelParams.load_default()
	assert_not_null(p, "data/feeling/giocatore.tres non si carica")
	assert_true(p.walk_speed < p.sprint_speed, "correre deve essere più veloce di camminare")
	assert_true(p.crouch_speed < p.walk_speed, "accovacciati si va più piano")
	assert_true(p.braking >= p.acceleration * 0.5, "frenata troppo molle")
	assert_true(p.crouch_eye_height < p.stand_eye_height)
	assert_true(p.sprint_fov >= p.fov)
	assert_true(p.mouse_sensitivity > 0.0 and p.dialogue_type_speed > 0.0)


func test_bob_is_zero_when_still_and_bounded() -> void:
	assert_almost(FeelRules.bob_y(0.25, 0.0, 0.04), 0.0)
	assert_almost(FeelRules.bob_x(0.25, 0.0, 0.04), 0.0)
	assert_true(absf(FeelRules.bob_y(0.25, 9.0, 0.04)) <= 0.04 * 1.4 + 0.0001)


func test_bob_phase_advances_with_distance() -> void:
	assert_almost(FeelRules.advance_bob(0.0, 2.0, 0.5, 0.5), 0.5)
	assert_almost(FeelRules.advance_bob(0.9, 2.0, 0.5, 0.5), 0.4)


func test_land_dip_ignores_small_drops_and_is_capped() -> void:
	assert_almost(FeelRules.land_dip(1.5, 0.012, 0.14), 0.0)
	assert_true(FeelRules.land_dip(6.0, 0.012, 0.14) > 0.0)
	assert_almost(FeelRules.land_dip(100.0, 0.012, 0.14), 0.14)


func test_coyote_and_jump_buffer() -> void:
	assert_true(FeelRules.can_jump(true, 5.0, 0.1))
	assert_true(FeelRules.can_jump(false, 0.05, 0.1))
	assert_false(FeelRules.can_jump(false, 0.3, 0.1))
	assert_true(FeelRules.jump_still_buffered(0.05, 0.1))
	assert_false(FeelRules.jump_still_buffered(0.5, 0.1))
