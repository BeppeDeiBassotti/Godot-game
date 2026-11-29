extends TestCase
## Mangiare funghi: effetti ritardati, malesseri e morte (sim/nature/agent_condition.gd).


func _simulate(c: AgentCondition, from: float, to: float, step := 0.5) -> void:
	var t := from
	while t < to:
		t += step
		c.update(t)


func test_edible_does_nothing() -> void:
	var c := AgentCondition.new()
	FoodEffects.eat(c, &"porcino", 10.0)
	_simulate(c, 10.0, 40.0)
	assert_almost(c.health, 100.0)
	assert_false(c.is_dead())


func test_phalloides_is_silent_then_deadly() -> void:
	var c := AgentCondition.new()
	FoodEffects.eat(c, &"tignosa_verdognola", 10.0)
	_simulate(c, 10.0, 12.0)
	assert_almost(c.health, 100.0, 0.01, "nelle prime ore non si sente niente")
	assert_true(c.incubating(12.0))
	_simulate(c, 12.0, 120.0)
	assert_true(c.is_dead(), "Amanita phalloides uccide")
	assert_eq(c.cause_of_death, &"tignosa_verdognola")


func test_orellanus_waits_days() -> void:
	var c := AgentCondition.new()
	FoodEffects.eat(c, &"cortinario_orellano", 0.0)
	_simulate(c, 0.0, 48.0)
	assert_almost(c.health, 100.0, 0.01, "due giorni senza sintomi")
	_simulate(c, 48.0, 200.0, 1.0)
	assert_true(c.is_dead())


func test_psilocybe_hallucinations_without_damage() -> void:
	var c := AgentCondition.new()
	FoodEffects.eat(c, &"psilocibe", 5.0)
	_simulate(c, 5.0, 6.0, 0.25)
	assert_true(c.has_effect(&"allucinazioni", 6.0))
	_simulate(c, 6.0, 20.0)
	assert_false(c.has_effect(&"allucinazioni", 20.0), "passa")
	assert_almost(c.health, 100.0)


func test_satanas_hurts_but_does_not_kill_and_health_returns() -> void:
	var c := AgentCondition.new()
	FoodEffects.eat(c, &"porcino_malefico", 0.0)
	_simulate(c, 0.0, 6.0)
	assert_true(c.has_effect(&"gastro", 6.0))
	_simulate(c, 6.0, 12.0)
	assert_true(c.health < 70.0 and not c.is_dead())
	_simulate(c, 12.0, 60.0)
	assert_true(c.health > 90.0, "poi si guarisce piano piano")


func test_revive_clears_everything() -> void:
	var c := AgentCondition.new()
	c.add_effect(&"epatico", 0.0, 0.0, 1.0, 500.0, &"x")
	c.update(0.0)
	c.update(2.0)
	assert_true(c.is_dead())
	c.revive(40.0)
	assert_false(c.is_dead())
	assert_almost(c.health, 40.0)
