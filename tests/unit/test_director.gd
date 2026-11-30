extends TestCase
## Il regista (sim/director/): il polso del paese misurato dalle menti vere e lo stato
## piatto / vivo / teso che ne esce.

const ME := AgentState.PLAYER_ID

var ctx: WorldContext
var minds: Dictionary = {}


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 9.0
	for id: StringName in [&"rosa", &"ottavio", &"giulia"]:
		var m := NpcMind.new()
		m.npc_id = id
		m.personality = Personality.new()
		m.satisfaction = 60.0
		minds[id] = m


func _wrong(victim: StringName, doer: StringName, weight: float) -> void:
	var m := Memory.new()
	m.subject = doer
	m.verb = &"insulted"
	m.object = victim
	m.emotional_weight = weight
	m.game_time = ctx.total_hours()
	(minds[victim] as NpcMind).memory.add(m)


func _hours(logic: DirectorLogic, hours: int) -> void:
	for i in hours:
		ctx.hour += 1.0
		if ctx.hour >= 24.0:
			ctx.hour -= 24.0
			ctx.day += 1
		logic.check(minds, ctx)


func test_a_quiet_village_has_no_tension() -> void:
	var p := VillagePulse.measure(minds, ctx)
	assert_almost(p.tension, 0.0, 0.01)
	assert_almost(p.mood, 60.0, 0.01)
	assert_almost(p.cohesion, 0.0, 0.01)


func test_cohesion_is_the_mean_regard_between_inhabitants() -> void:
	(minds[&"rosa"] as NpcMind).relationship_with(&"giulia").adjust_lasting(30.0, 0.0)
	var p := VillagePulse.measure(minds, ctx)
	assert_almost(p.cohesion, 30.0 / 6.0, 0.5)
	(minds[&"rosa"] as NpcMind).relationship_with(ME).adjust_lasting(80.0, 0.0)
	assert_almost(VillagePulse.measure(minds, ctx).cohesion, p.cohesion, 0.01, "il giocatore non conta")


func test_a_grudge_raises_tension_and_a_deeper_one_more() -> void:
	(minds[&"rosa"] as NpcMind).relationship_with(&"ottavio").adjust_lasting(-20.0, 0.0)
	var mild := VillagePulse.measure(minds, ctx).tension
	assert_true(mild >= VillagePulse.GRUDGE_POINTS, "tensione %.1f" % mild)
	(minds[&"rosa"] as NpcMind).relationship_with(&"ottavio").adjust_lasting(-40.0, 0.0)
	var deep := VillagePulse.measure(minds, ctx)
	assert_true(deep.tension > mild + 3.0, "%.1f contro %.1f" % [deep.tension, mild])
	assert_true(deep.causes.has("rancori"))


func test_a_fresh_shock_counts_then_fades() -> void:
	_wrong(&"rosa", &"ottavio", -70.0)
	var fresh := VillagePulse.measure(minds, ctx)
	assert_true(float(fresh.causes.get("fatti freschi", 0.0)) > 5.0, fresh.why())
	ctx.day += 3
	assert_false(VillagePulse.measure(minds, ctx).causes.has("fatti freschi"), "dopo tre giorni non è più fresco")


func test_spite_hostility_and_wary_houses_count() -> void:
	var rosa: NpcMind = minds[&"rosa"]
	var i := Intention.new()
	i.kind = Intention.BADMOUTH
	i.toward = &"ottavio"
	i.strength = 50.0
	rosa.intentions.held.append(i)
	rosa.relationship_with(ME).hostility = Hostility.Level.WARNING
	rosa.household = Household.create(&"osteria", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"")
	rosa.household.become_cautious(48.0)
	var p := VillagePulse.measure(minds, ctx)
	assert_almost(float(p.causes["dispetti"]), VillagePulse.SPITE_POINTS, 0.01)
	assert_almost(float(p.causes["ostilità"]), 2.0 * VillagePulse.HOSTILITY_POINTS, 0.01)
	assert_almost(float(p.causes["case in guardia"]), VillagePulse.CAUTIOUS_POINTS, 0.01)


func test_calm_for_two_days_makes_the_village_flat() -> void:
	var logic := DirectorLogic.new()
	_hours(logic, 10)
	assert_eq(logic.state, DirectorLogic.State.LIVELY, "calmo da poco: va bene così")
	_hours(logic, int(DirectorLogic.FLAT_AFTER_HOURS))
	assert_eq(logic.state, DirectorLogic.State.FLAT)
	assert_true(logic.line(ctx.total_hours()).contains("piatto"), logic.line(ctx.total_hours()))


func test_a_sudden_jump_restarts_the_calm() -> void:
	var logic := DirectorLogic.new()
	_hours(logic, 60)
	assert_eq(logic.state, DirectorLogic.State.FLAT)
	_wrong(&"rosa", &"ottavio", -80.0)
	_wrong(&"giulia", &"ottavio", -80.0)
	_hours(logic, 1)
	assert_eq(logic.state, DirectorLogic.State.LIVELY, "è successo qualcosa: tensione %.1f" % logic.tension)
	assert_true(logic.calm_hours(ctx.total_hours()) < 1.0)


func test_a_tense_village_fires_nothing() -> void:
	var logic := DirectorLogic.new()
	var s := _Always.new()
	s.id = &"prova"
	s.display_name = "Prova"
	logic.storylets = [s]
	for a: StringName in minds:
		for b: StringName in minds:
			if a != b:
				(minds[a] as NpcMind).relationship_with(b).adjust_lasting(-70.0, 0.0)
	assert_true(logic.check(minds, ctx) == null, "teso: niente eventi")
	assert_eq(logic.state, DirectorLogic.State.TENSE)
	for a: StringName in minds:
		for b: StringName in minds:
			if a != b:
				(minds[a] as NpcMind).relationship_with(b).adjust_lasting(70.0, 0.0)
	assert_not_null(logic.check(minds, ctx))
	assert_eq(String(logic.last_event()["name"]), "Prova")


func test_the_director_can_be_saved() -> void:
	var logic := DirectorLogic.new()
	var s := _Always.new()
	s.id = &"prova"
	s.display_name = "Prova"
	logic.storylets = [s]
	_hours(logic, 5)
	var copy := DirectorLogic.new()
	var s2 := _Always.new()
	s2.id = &"prova"
	copy.storylets = [s2]
	copy.load_dict(JSON.parse_string(JSON.stringify(logic.to_dict())))
	assert_true(s2.has_fired)
	assert_almost(copy.last_notable, logic.last_notable, 0.01)
	assert_eq(copy.history.size(), 1)
	_hours(copy, 1)
	assert_almost(copy.calm_hours(ctx.total_hours()), logic.calm_hours(ctx.total_hours()), 0.01, "ricaricare non azzera la calma")


class _Always extends Storylet:
	func can_trigger(_minds: Dictionary, _ctx: WorldContext) -> bool:
		return true
