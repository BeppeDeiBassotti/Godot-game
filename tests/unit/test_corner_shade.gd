extends TestCase
## L'ombra negli angoli in tempo reale: si accende e si spegne sull'ambiente.


func test_apply_turns_it_on_and_off() -> void:
	var env := Environment.new()
	assert_false(env.ssao_enabled, "di serie è spenta")
	CornerShade.apply(env, true)
	assert_true(env.ssao_enabled, "accesa")
	assert_almost(env.ssao_radius, CornerShade.RADIUS, 0.001, "raggio")
	CornerShade.apply(env, false)
	assert_false(env.ssao_enabled, "spenta di nuovo")


func test_missing_environment_is_harmless() -> void:
	CornerShade.apply(null, true)
	assert_true(true, "senza ambiente non succede niente")
