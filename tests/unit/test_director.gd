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
	# Un fatto che spaventa senza un colpevole da odiare: la campana suonata da sola.
	var m := Memory.new()
	m.subject = &"campana"
	m.verb = &"rang_alone"
	m.emotional_weight = -45.0
	m.game_time = ctx.total_hours()
	(minds[&"rosa"] as NpcMind).memory.add(m)
	var fresh := VillagePulse.measure(minds, ctx)
	assert_true(float(fresh.causes.get("fatti freschi", 0.0)) > 5.0, fresh.why())
	ctx.day += 3
	assert_false(VillagePulse.measure(minds, ctx).causes.has("fatti freschi"), "dopo tre giorni non è più fresco")


## Rancore e fatto fresco sono lo stesso torto: per chi l'ha subito si conta una volta.
func test_the_same_wrong_is_not_counted_twice() -> void:
	_wrong(&"rosa", &"ottavio", -70.0)
	var p := VillagePulse.measure(minds, ctx)
	assert_true(float(p.causes.get("rancori", 0.0)) > 0.0, p.why())
	assert_false(p.causes.has("fatti freschi"), p.why())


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


func test_the_director_can_be_saved() -> void:
	var logic := DirectorLogic.new()
	logic.storylets = [_sure(&"prova")]
	_hours(logic, 5)
	var copy := DirectorLogic.new()
	copy.storylets = [_sure(&"prova")]
	copy.load_dict(JSON.parse_string(JSON.stringify(logic.to_dict())))
	assert_false(copy.is_available(copy.storylets[0], ctx.total_hours()), "ricorda che è già scattato")
	assert_almost(copy.resting_until, logic.resting_until, 0.01)
	assert_almost(copy.last_notable, logic.last_notable, 0.01)
	assert_eq(copy.history.size(), 1)
	_hours(copy, 1)
	assert_almost(copy.calm_hours(ctx.total_hours()), logic.calm_hours(ctx.total_hours()), 0.01, "ricaricare non azzera la calma")


## Uno storylet senza condizioni che scatta di sicuro appena il regista lo lascia fare.
func _sure(id: StringName, kind: Storylet.Kind = Storylet.Kind.UNITES) -> Storylet:
	var s := Storylet.new()
	s.id = id
	s.display_name = String(id).capitalize()
	s.kind = kind
	s.chance = 10.0
	s.cooldown_days = 2.0
	s.rest_hours = 6.0
	return s


func _cond(kind: StringName, values: Array[StringName] = [], from: float = 0.0, to: float = 24.0) -> StoryCondition:
	var c := StoryCondition.new()
	c.kind = kind
	c.values = values
	c.from = from
	c.to = to
	return c


func _bell() -> Storylet:
	return load("res://data/storylets/campana_di_notte.tres")


func test_after_an_event_the_director_rests_and_the_event_has_a_cooldown() -> void:
	var logic := DirectorLogic.new()
	var a := _sure(&"uno")
	logic.storylets = [a]
	assert_eq(logic.check(minds, ctx), a)
	_hours(logic, 5)
	assert_eq(logic.history.size(), 1, "riposa per sei ore")
	_hours(logic, 30)
	assert_eq(logic.history.size(), 1, "e lo stesso evento non torna prima di due giorni")
	_hours(logic, 20)
	assert_eq(logic.history.size(), 2)
	a.once = true
	_hours(logic, 100)
	assert_eq(logic.history.size(), 2, "una volta sola")


func test_what_fires_depends_on_the_state_of_the_village() -> void:
	var logic := DirectorLogic.new()
	logic.storylets = [_sure(&"lite", Storylet.Kind.DIVIDES), _sure(&"strano", Storylet.Kind.STRANGE)]
	for a: StringName in minds:
		for b: StringName in minds:
			if a != b:
				(minds[a] as NpcMind).relationship_with(b).adjust_lasting(-70.0, 0.0)
	_hours(logic, 10)
	assert_eq(logic.state, DirectorLogic.State.TENSE)
	assert_true(logic.history.is_empty(), "paese teso: niente che divida, niente di strano")
	logic.storylets.append(_sure(&"pace"))
	_hours(logic, 1)
	assert_eq(String(logic.last_event()["id"]), "pace", "solo quello che ricuce")


func test_conditions_hours_weather_and_state() -> void:
	var night := _cond(StoryCondition.HOURS, [], 23.0, 4.0)
	ctx.hour = 2.0
	assert_true(night.holds(minds, ctx, 0, {}))
	ctx.hour = 23.5
	assert_true(night.holds(minds, ctx, 0, {}), "a cavallo della mezzanotte")
	ctx.hour = 12.0
	assert_false(night.holds(minds, ctx, 0, {}))
	var fog := _cond(StoryCondition.WEATHER, [&"nebbioso"])
	var foggy := 2
	while Weather.for_day(foggy) != Weather.Kind.NEBBIOSO:
		foggy += 1
	ctx.day = foggy
	assert_true(fog.holds(minds, ctx, 0, {}))
	ctx.day = 1
	assert_false(fog.holds(minds, ctx, 0, {}), "il primo giorno è sereno")
	var flat := _cond(StoryCondition.STATES, [&"piatto"])
	assert_true(flat.holds(minds, ctx, DirectorLogic.State.FLAT, {}))
	assert_false(flat.holds(minds, ctx, DirectorLogic.State.LIVELY, {}))
	assert_eq(night.label(), "tra le 23 e le 4")


func test_the_bell_rings_only_on_a_misty_night_in_a_flat_village() -> void:
	var logic := DirectorLogic.new()
	logic.storylets = [_bell()]
	_hours(logic, 24 * 14)
	assert_true(logic.history.size() >= 1, "in due settimane piatte la campana suona")
	for e in logic.history:
		var hour := fmod(float(e["hour"]), 24.0)
		var day := int(float(e["hour"]) / 24.0) + 1
		assert_true(hour >= 1.0 and hour < 4.0, "di notte: %.1f" % hour)
		assert_true(Weather.for_day(day) != Weather.Kind.SERENO, "non col sereno")
	assert_true(logic.history.size() <= 2, "non ogni notte: %d volte" % logic.history.size())


func test_everyone_takes_the_bell_in_their_own_way() -> void:
	(minds[&"rosa"] as NpcMind).personality.trust = 90.0
	(minds[&"giulia"] as NpcMind).personality.trust = 10.0
	var world := _bell().apply(minds, ctx)
	assert_eq(world.size(), 1, "il suono lo esegue il mondo, non la simulazione")
	assert_eq(String(world[0]["sound"]), "campana")
	var rosa := (minds[&"rosa"] as NpcMind).memory.find_by_key("campana|rang_alone|")
	var giulia := (minds[&"giulia"] as NpcMind).memory.find_by_key("campana|rang_alone|")
	assert_not_null(rosa)
	assert_true(rosa.emotional_weight > 10.0, "chi si fida ci vede un segno: %.1f" % rosa.emotional_weight)
	assert_true(giulia.emotional_weight < -20.0, "chi non si fida una minaccia: %.1f" % giulia.emotional_weight)
	assert_true(MemoryText.describe(rosa, {}).contains("campana"))


func test_every_storylet_in_data_uses_known_conditions_and_effects() -> void:
	var count := 0
	for file in DirAccess.get_files_at("res://data/storylets/"):
		if not file.ends_with(".tres"):
			continue
		count += 1
		var s: Storylet = load("res://data/storylets/" + file)
		assert_true(s.id != &"" and s.display_name != "", file)
		for c in s.conditions:
			assert_true(StoryCondition.KINDS.has(c.kind), "%s: condizione sconosciuta %s" % [file, c.kind])
		for e in s.effects:
			assert_true(StoryEffect.KINDS.has(e.kind), "%s: effetto sconosciuto %s" % [file, e.kind])
	assert_true(count >= 1)


func test_a_bad_deed_seen_by_someone_counts_as_an_event() -> void:
	var logic := DirectorLogic.new()
	logic.storylets = [_sure(&"prova")]
	_hours(logic, 60)
	var now := ctx.total_hours()
	logic.resting_until = 0.0
	logic.notable(now, -5.0)
	assert_true(logic.calm_hours(now) > 1.0, "una cosa da poco non conta")
	logic.notable(now, 40.0)
	assert_true(logic.calm_hours(now) > 1.0, "una cosa bella nemmeno")
	logic.notable(now, -60.0)
	assert_almost(logic.calm_hours(now), 0.0, 0.01, "un furto visto fa ripartire la calma")
	assert_almost(logic.resting_until, now + DirectorLogic.REST_PER_FACT, 0.01, "e il regista sta fermo mezza giornata")
	logic.fired.clear()
	var before := logic.history.size()
	_hours(logic, 10)
	assert_eq(logic.history.size(), before, "intanto non aggiunge del suo")
	_hours(logic, 4)
	assert_eq(logic.history.size(), before + 1)


## Un furto solo, visto dal padrone e da un passante, agita il paese ma non lo porta a
## "teso": altrimenti il regista si bloccherebbe per un torto piccolo.
func test_one_theft_alone_does_not_make_the_village_tense() -> void:
	var village := {}
	for id: StringName in [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]:
		village[id] = NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	var calm := VillagePulse.measure(village, ctx).tension
	var victim: NpcMind = village[&"ernesto"]  # il più diffidente
	var passer: NpcMind = village[&"giulia"]
	HomeTheft.seen_by_owner(victim, ME)
	HomeTheft.seen_by_bystander(passer, ME, &"ernesto")
	for mind: NpcMind in [victim, passer]:
		var m := Memory.new()
		m.subject = ME
		m.verb = &"stole_from"
		m.object = &"ernesto"
		m.emotional_weight = -60.0
		m.game_time = ctx.total_hours()
		mind.memory.add(m)
	victim.household.become_cautious(72.0)
	var p := VillagePulse.measure(village, ctx)
	assert_true(p.tension > calm + 15.0, "si sente: da %.1f a %.1f (%s)" % [calm, p.tension, p.why()])
	assert_true(p.tension < DirectorLogic.HIGH_TENSION, "ma non è un paese teso: %.1f (%s)" % [p.tension, p.why()])
