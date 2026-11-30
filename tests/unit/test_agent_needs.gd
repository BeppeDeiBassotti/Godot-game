extends TestCase
## Bisogni e soddisfazione stanno nell'AgentState, comune a giocatore e NPC (R2, debito D1).

const ERNESTO: NpcDefinition = preload("res://data/npcs/ernesto.tres")


func _need(id: StringName, value: float, decay := 0.0) -> Need:
	var n := Need.new()
	n.id = id
	n.value = value
	n.decay_per_hour = decay
	return n


func test_agent_without_mind_has_needs_and_mood() -> void:
	# Come sarà il giocatore: un AgentState senza NpcMind.
	var agent := AgentState.create(AgentState.PLAYER_ID)
	agent.needs[&"fame"] = _need(&"fame", 80.0, 10.0)
	agent.needs[&"sete"] = _need(&"sete", 60.0)
	assert_almost(agent.satisfaction_target(), 70.0)
	agent.decay_needs(2.0)
	assert_almost(agent.needs[&"fame"].value, 60.0)
	assert_eq(agent.lowest_need().id, &"fame")
	agent.satisfaction = 80.0
	agent.update_satisfaction(1.0)
	assert_almost(agent.satisfaction, 80.0 - AgentState.SATISFACTION_RATE)


func test_agent_without_needs_keeps_its_mood() -> void:
	var agent := AgentState.create(AgentState.PLAYER_ID)
	agent.update_satisfaction(5.0)
	assert_almost(agent.satisfaction, 70.0)
	assert_eq(agent.lowest_need(), null)


func test_mind_needs_are_the_agent_needs() -> void:
	var mind := NpcMind.from_definition(ERNESTO)
	assert_true(not mind.needs.is_empty(), "Ernesto ha i suoi bisogni")
	assert_true(is_same(mind.needs, mind.agent.needs), "stesso dizionario, non una copia")
	mind.satisfaction = 12.0
	assert_almost(mind.agent.satisfaction, 12.0)
	mind.agent.needs[&"fame"].value = 3.0
	assert_eq(mind.lowest_need().id, &"fame")
	assert_almost(mind.satisfaction_target(), mind.agent.satisfaction_target())


func test_two_minds_do_not_share_needs() -> void:
	var a := NpcMind.from_definition(ERNESTO)
	var b := NpcMind.from_definition(ERNESTO)
	a.needs[&"fame"].value = 1.0
	assert_true(b.needs[&"fame"].value > 1.0)
	assert_true(ERNESTO.needs[0].value > 1.0 or ERNESTO.needs[0].id != &"fame", "la scheda non cambia")
