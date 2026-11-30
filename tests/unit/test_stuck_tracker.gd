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
