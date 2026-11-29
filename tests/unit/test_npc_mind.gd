extends TestCase


func _need(id: StringName, value: float) -> Need:
	var n := Need.new()
	n.id = id
	n.value = value
	return n


func _action(id: StringName, need_id: StringName) -> NpcAction:
	var a := NpcAction.new()
	a.id = id
	var c := NeedConsideration.new()
	c.need_id = need_id
	a.considerations.append(c)
	a.satisfies = {need_id: 50.0}
	a.duration_hours = 1.0
	return a


func _definition() -> NpcDefinition:
	var def := NpcDefinition.new()
	def.id = &"test"
	def.personality = Personality.new()
	def.needs = [_need(&"hunger", 10.0), _need(&"energy", 100.0)]
	def.actions = [_action(&"eat", &"hunger"), _action(&"sleep", &"energy")]
	return def


func test_picks_action_for_urgent_need() -> void:
	var mind := NpcMind.from_definition(_definition())
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	# energy è al 100%: urgenza 0, quindi "sleep" ha punteggio 0 ed è esclusa.
	assert_eq(mind.choose_action(ctx).id, &"eat")


func test_action_satisfies_need_over_time() -> void:
	var mind := NpcMind.from_definition(_definition())
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	mind.tick(0.1, ctx)   # sceglie "eat"
	mind.tick(1.0, ctx)   # la esegue per un'ora
	assert_true(mind.needs[&"hunger"].value > 50.0, "la fame è stata soddisfatta")


func test_minds_do_not_share_resources() -> void:
	var def := _definition()
	var a := NpcMind.from_definition(def)
	var b := NpcMind.from_definition(def)
	a.needs[&"hunger"].value = 99.0
	assert_almost(b.needs[&"hunger"].value, 10.0, 0.001, "ogni mente ha i suoi Need")
	assert_almost(def.needs[0].value, 10.0, 0.001, "la scheda non viene modificata")
