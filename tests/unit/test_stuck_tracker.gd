extends TestCase
## Rimedi a gradi quando un personaggio vuole camminare ma non avanza.

const DT := 0.1


## Fa passare `seconds` fermo nello stesso punto e raccoglie i rimedi scattati.
func _stall(t: StuckTracker, seconds: float, pos := Vector3.ZERO) -> Array:
	var steps: Array = []
	for i in int(round(seconds / DT)):
		var s := t.update(DT, true, pos)
		if s != StuckTracker.Step.NONE:
			steps.append(s)
	return steps


func test_walking_never_triggers() -> void:
	var t := StuckTracker.new()
	var pos := Vector3.ZERO
	for i in 600:
		pos.x += 1.6 * DT
		assert_eq(t.update(DT, true, pos), StuckTracker.Step.NONE, "chi cammina non è bloccato")
	assert_false(t.is_stalled())


func test_standing_on_purpose_never_triggers() -> void:
	var t := StuckTracker.new()
	for i in 600:
		assert_eq(t.update(DT, false, Vector3.ZERO), StuckTracker.Step.NONE, "chi sta fermo apposta non è bloccato")


func test_steps_escalate_in_order_once_each() -> void:
	var t := StuckTracker.new()
	var steps := _stall(t, 12.5)
	assert_eq(steps, [
		StuckTracker.Step.REPATH,
		StuckTracker.Step.BACK_OFF,
		StuckTracker.Step.PASS_THROUGH,
		StuckTracker.Step.RESCUE,
		StuckTracker.Step.GIVE_UP,
	], "dal rimedio più leggero al più drastico:")
	assert_eq(t.give_ups, 1)


func test_stepping_back_does_not_restart_the_ladder() -> void:
	# Fa un passo indietro (meno del raggio) e torna: i rimedi devono continuare a salire.
	var t := StuckTracker.new()
	var steps := _stall(t, 3.5)
	steps.append_array(_stall(t, 1.0, Vector3(0.8, 0, 0)))
	steps.append_array(_stall(t, 2.0))
	assert_eq(steps[-1], StuckTracker.Step.PASS_THROUGH, "dopo il passo indietro si sale di grado:")


func test_real_progress_resets() -> void:
	var t := StuckTracker.new()
	_stall(t, 6.0)
	assert_true(t.is_stalled())
	t.update(DT, true, Vector3(5, 0, 0))
	assert_false(t.is_stalled(), "allontanarsi davvero azzera il conto")
	assert_eq(_stall(t, 2.0, Vector3(5, 0, 0)), [StuckTracker.Step.REPATH], "e si ricomincia dal rimedio più leggero:")


func test_give_up_restarts_and_counts() -> void:
	var t := StuckTracker.new()
	_stall(t, 12.5)
	var again := _stall(t, 12.5)
	assert_eq(again[0], StuckTracker.Step.REPATH, "dopo la rinuncia si riparte dal primo rimedio:")
	assert_eq(t.give_ups, 2, "rinunce di fila senza muoversi:")
	t.update(DT, true, Vector3(10, 0, 0))
	assert_eq(t.give_ups, 0, "muoversi davvero azzera le rinunce:")


func test_round_trip() -> void:
	var t := StuckTracker.new()
	_stall(t, 4.0, Vector3(1, 2, 3))
	var copy := StuckTracker.from_dict(t.to_dict())
	assert_almost(copy.stalled, t.stalled)
	assert_eq(copy.origin, t.origin)
	assert_eq(copy.last_step, t.last_step)
	# la copia continua da dove era l'originale
	assert_eq(_stall(copy, 2.0, Vector3(1, 2, 3)), _stall(t, 2.0, Vector3(1, 2, 3)))


func test_path_blocked_makes_the_mind_choose_elsewhere() -> void:
	var mind := NpcMind.new()
	mind.npc_id = &"ernesto"
	var far := NpcAction.new()
	far.id = &"bosco"
	far.target_place = &"bosco"
	far.base_weight = 5.0
	var near := NpcAction.new()
	near.id = &"piazza"
	near.target_place = &"piazzetta"
	near.base_weight = 1.0
	mind.actions = [far, near]
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.places = {&"bosco": PlaceInfo.create(&"bosco", Vector3(50, 0, 0)), &"piazzetta": PlaceInfo.create(&"piazzetta", Vector3.ZERO)}
	mind.tick(0.01, ctx)
	# con i pesi 5 a 1 può uscire l'una o l'altra: forziamo il bosco
	mind.current = far
	mind.current_target = &"bosco"
	mind.path_blocked(ctx)
	assert_eq(mind.current.id, &"piazza", "strada bloccata: sceglie un altro luogo:")
	assert_eq(mind.blocked_paths, 1)
	assert_true(mind.is_shut_out_of(&"bosco", ctx.total_hours() + 0.5), "per un po' non ci riprova")
	assert_false(mind.is_shut_out_of(&"bosco", ctx.total_hours() + NpcMind.BLOCKED_PATH_HOURS + 0.1), "poi sì")


## Scheda 24, A2: avanti e indietro di due metri senza avvicinarsi alla meta.
func _wander(t: StuckTracker, seconds: float, remaining: float) -> Array[StuckTracker.Step]:
	var steps: Array[StuckTracker.Step] = []
	var x := 0.0
	var dir := 1.0
	var elapsed := 0.0
	while elapsed < seconds:
		x += dir * 0.05  # 1,5 m/s a 30 fotogrammi
		if absf(x) > 1.0:
			dir = -dir
		var s := t.update(1.0 / 30.0, true, Vector3(x * 1.5, 0, 0), remaining + absf(x))
		if s != StuckTracker.Step.NONE:
			steps.append(s)
		elapsed += 1.0 / 30.0
	return steps


func test_oscillating_without_getting_closer_is_stuck() -> void:
	var t := StuckTracker.new()
	var steps := _wander(t, 9.0, 20.0)
	assert_true(steps.has(StuckTracker.Step.REPATH), "chi oscilla senza avvicinarsi ricalcola")
	assert_true(steps.has(StuckTracker.Step.BACK_OFF), "e poi prova altro")
	assert_true(t.no_progress >= StuckTracker.NO_PROGRESS_GRACE)


func test_oscillating_without_a_path_is_not_judged() -> void:
	var t := StuckTracker.new()
	var steps: Array[StuckTracker.Step] = _wander(t, 9.0, -100.0)
	assert_true(steps.is_empty(), "senza percorso conta solo il fermo, come prima")


func test_walking_closer_is_never_stuck() -> void:
	var t := StuckTracker.new()
	for i in 600:  # 20 secondi verso la meta
		var pos := Vector3(float(i) * 0.05, 0, 0)
		assert_eq(t.update(1.0 / 30.0, true, pos, 40.0 - float(i) * 0.05), StuckTracker.Step.NONE)


func test_longer_replanned_route_starts_over() -> void:
	var t := StuckTracker.new()
	t.update(0.1, true, Vector3.ZERO, 10.0)
	t.replanned(30.0)  # porta chiusa: giro lungo
	for i in 150:  # 5 secondi sul giro nuovo, che scende piano
		var pos := Vector3(float(i) * 0.05, 0, 0)
		assert_eq(t.update(1.0 / 30.0, true, pos, 30.0 - float(i) * 0.05), StuckTracker.Step.NONE, "il giro lungo non è un blocco")
	t.replanned(31.0)
	assert_true(t.no_progress < StuckTracker.NO_PROGRESS_GRACE)
