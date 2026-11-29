extends TestCase


func test_decay_and_clamp() -> void:
	var n := Need.new()
	n.decay_per_hour = 10.0
	n.decay(2.0)
	assert_almost(n.value, 80.0)
	n.decay(100.0)
	assert_almost(n.value, 0.0, 0.001, "non scende sotto 0")
	assert_almost(n.urgency(), 1.0)


func test_personality_modulates_decay() -> void:
	var social := Personality.new()
	social.sociability = 90.0
	var loner := Personality.new()
	loner.sociability = 25.0
	var a := Need.new()
	a.personality_axis = &"sociability"
	var b: Need = a.duplicate()
	a.decay(1.0, social)
	b.decay(1.0, loner)
	assert_true(a.value < b.value, "il socievole perde socialità più in fretta")
