extends TestCase
## Il salto di tempo (TimeSkip, WorldSkip): l'ora scelta, i passi, e il paese che
## vive le ore saltate fuori scena con le regole di sempre.

const IDS: Array[StringName] = [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio", &"ines", &"michele", &"gigi"]
const SHARED_BED := {&"ines": &"ernesto", &"gigi": &"rosa"}


func test_target_is_always_ahead() -> void:
	var now := 24.0 + 15.0  # martedì alle 15
	assert_almost(TimeSkip.target_hours(now, 18.0), 24.0 + 18.0, 0.001, "le 18 di oggi:")
	assert_almost(TimeSkip.target_hours(now, 7.0), 48.0 + 7.0, 0.001, "le 7 sono passate: domani")
	assert_almost(TimeSkip.target_hours(now, 15.0), 48.0 + 15.0, 0.001, "la stessa ora: domani")
	assert_eq(TimeSkip.describe(now, 48.0 + 7.0), "07:00 di domani")


func test_steps_end_on_the_target() -> void:
	var s := TimeSkip.steps(10.0, 11.1)
	assert_eq(s.size(), 5, "quattro quarti d'ora e l'ultimo pezzetto:")
	assert_almost(s[0], 10.25)
	assert_almost(s[-1], 11.1)
	assert_true(TimeSkip.steps(5.0, 5.0).is_empty(), "nessun salto, nessun passo")


func test_speeds_cycle() -> void:
	assert_eq(TimeSkip.next_speed(1.0), 2.0)
	assert_eq(TimeSkip.next_speed(4.0), 8.0)
	assert_eq(TimeSkip.next_speed(8.0), 1.0, "dopo l'ultima si torna a x1")


func test_player_needs_drop_but_not_below_the_floor() -> void:
	var player := AgentState.create(AgentState.PLAYER_ID)
	player.needs = NeedRules.player_needs()
	var health := player.condition.health
	for i in 24 * 4:
		TimeSkip.step_player(player, TimeSkip.STEP_HOURS, null, i * TimeSkip.STEP_HOURS)
	for id: StringName in player.needs:
		var v := (player.needs[id] as Need).value
		assert_true(v >= TimeSkip.PLAYER_FLOOR - 0.001, "%s non sotto il minimo: %.1f" % [id, v])
	assert_true((player.needs[&"fame"] as Need).value < 50.0, "in un giorno la fame si sente")
	assert_almost(player.condition.health, health, 0.001, "un salto non fa male:")


func test_a_skip_starting_starved_does_not_hurt() -> void:
	var player := AgentState.create(AgentState.PLAYER_ID)
	player.needs = NeedRules.player_needs()
	for id: StringName in player.needs:
		(player.needs[id] as Need).value = 0.0
	var health := player.condition.health
	for i in 24 * 4:
		TimeSkip.step_player(player, TimeSkip.STEP_HOURS, null, i * TimeSkip.STEP_HOURS)
	assert_almost(player.condition.health, health, 0.001, "con fame e sete a zero un salto non toglie salute:")
	assert_eq(player.accidents, 0, "e niente incidenti della vescica:")
	assert_false(player.condition.is_dead(), "e non si muore")


func test_nobody_dies_during_a_skip() -> void:
	var cond := AgentCondition.new()
	cond.health = 0.0
	cond.dying_since = 10.0
	var t := 10.0
	for i in 24 * 4:
		var life := TimeSkip.life_before(cond)
		t += TimeSkip.STEP_HOURS
		cond.update(t)
		TimeSkip.keep_alive(cond, life, TimeSkip.STEP_HOURS)
	assert_false(cond.is_dead(), "un moribondo non muore in un salto di 24 ore")
	assert_true(cond.is_dying(), "resta a terra moribondo")
	assert_almost(cond.dying_hours_left(t), CombatRules.DYING_HOURS, 0.01, "con le stesse ore davanti:")
	var dead := AgentCondition.new()
	dead.cause_of_death = CombatRules.CAUSE_KILLED
	TimeSkip.keep_alive(dead, TimeSkip.life_before(dead), 1.0)
	assert_true(dead.is_dead(), "chi era già morto resta morto")


func test_sleeping_through_a_skip_restores_energy() -> void:
	var player := AgentState.create(AgentState.PLAYER_ID)
	player.needs = NeedRules.player_needs()
	var energy: Need = player.needs[&"energia"]
	energy.value = 30.0
	var bed: NpcAction = load("res://data/attivita/dormire.tres")
	for i in 8 * 4:
		TimeSkip.step_player(player, TimeSkip.STEP_HOURS, bed, i * TimeSkip.STEP_HOURS)
	assert_true(energy.value > 80.0, "a letto il sonno risale: %.1f" % energy.value)


## Il paese salta a passi di un quarto d'ora come in WorldSkip: i corpi non contano
## (TimeSkip.place_minds li mette dove vanno), le menti fanno il tick di sempre.
func _skip_village(from: float, to: float) -> Dictionary:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng(7)
	ctx.places = TestPlaces.village()
	ctx.items = ItemRegistry.new()
	var minds := {}
	var missed := [0]
	var resolved := [0]
	for id in IDS:
		var mind := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		minds[id] = mind
		ctx.agents[mind.npc_id] = mind.agent
		Household.join(mind, ctx.households)
		mind.commitment_resolved.connect(func(e: Dictionary) -> void:
			resolved[0] += 1
			if e["outcome"] == "MISSED":
				missed[0] += 1)
	var last := from
	for t in TimeSkip.steps(from, to):
		ctx.day = int(t / 24.0) + 1
		ctx.hour = fposmod(t, 24.0)
		TimeSkip.place_minds(ctx, minds)
		for id in IDS:
			var mind: NpcMind = minds[id]
			mind.tick(t - last, ctx)
			if mind.current != null and mind.current_target != &"":
				ctx.npc_places[id] = mind.current_target
			mind.household.update(ctx.hour, ctx.npc_places.get(id, &"") in [mind.household.house_id, StringName("letto_" + id)], mind.is_asleep())
		last = t
	return {"minds": minds, "ctx": ctx, "missed": missed[0], "resolved": resolved[0]}


func test_a_skipped_day_keeps_the_routine() -> void:
	var r := _skip_village(7.0, 22.0)
	assert_true(r.resolved >= IDS.size(), "impegni chiusi durante il salto: %d" % r.resolved)
	assert_true(r.missed * 4 <= r.resolved, "saltando il tempo gli impegni non si perdono: %d saltati su %d" % [r.missed, r.resolved])
	for id in IDS:
		var mind: NpcMind = r.minds[id]
		assert_true(mind.satisfaction > 20.0, "%s non arriva a sera a pezzi: %.0f" % [id, mind.satisfaction])
		for need_id: StringName in mind.needs:
			assert_true((mind.needs[need_id] as Need).value > 0.0, "%s: %s non a zero" % [id, need_id])


func test_after_a_night_skip_everybody_is_in_bed() -> void:
	var r := _skip_village(7.0, 24.0 + 3.0)  # da lunedì mattina alle 3 di martedì
	var in_bed := 0
	for id in IDS:
		var mind: NpcMind = r.minds[id]
		if mind.is_asleep() and mind.current_target == StringName("letto_%s" % SHARED_BED.get(id, id)):
			in_bed += 1
	assert_true(in_bed >= IDS.size() - 1, "alle 3 di notte dormono nel loro letto: %d su %d" % [in_bed, IDS.size()])


func test_new_game_start_hour_wraps_between_clock_start_and_evening() -> void:
	assert_almost(TimeSkip.NEW_GAME_HOUR, 9.0)
	assert_almost(TimeSkip.shift_start_hour(9.0, 1.0), 10.0)
	assert_almost(TimeSkip.shift_start_hour(TimeSkip.NEW_GAME_LATEST, 1.0), TimeSkip.CLOCK_START_HOUR)
	assert_almost(TimeSkip.shift_start_hour(TimeSkip.CLOCK_START_HOUR, -1.0), TimeSkip.NEW_GAME_LATEST)
