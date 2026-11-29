extends TestCase


func _mind(values: Dictionary) -> NpcMind:
	var m := NpcMind.new()
	m.personality = Personality.new()
	for id: StringName in values:
		var n := Need.new()
		n.id = id
		n.value = values[id]
		n.decay_per_hour = 0.0
		m.needs[id] = n
	return m


func test_target_is_weighted_average() -> void:
	var m := _mind({&"fame": 80.0, &"sete": 60.0})
	assert_almost(m.satisfaction_target(), 70.0)
	m.needs[&"fame"].weight = 3.0
	assert_almost(m.satisfaction_target(), 75.0)


func test_critical_need_ruins_the_mood() -> void:
	var m := _mind({&"fame": 90.0, &"sete": 5.0, &"energia": 90.0})
	# media 61,7 meno la penalità per la sete critica (20 - 5 = 15)
	assert_almost(m.satisfaction_target(), 46.67, 0.01)


func test_satisfaction_moves_slowly() -> void:
	var m := _mind({&"fame": 10.0})
	m.satisfaction = 80.0
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	m.tick(1.0, ctx)
	assert_almost(m.satisfaction, 80.0 - NpcMind.SATISFACTION_RATE, 0.01, "una sola ora: scende di poco")


func test_bad_mood_makes_npc_less_talkative() -> void:
	var m := _mind({&"fame": 50.0})
	m.satisfaction = 0.0
	assert_almost(m.satisfaction_factor(), 0.5)
	m.satisfaction = 100.0
	assert_almost(m.satisfaction_factor(), 1.5)
