extends TestCase
## L'agenda: impegni con un orario, che chiamano verso la loro azione, si chiudono
## con un esito (rispettato, in ritardo, saltato) e pesano sull'umore.

const IDS: Array[StringName] = [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]


func _commitments() -> Array[Commitment]:
	return [
		Commitment.create(&"orto", "Orto", &"orto", 8.0, 2.0, 0.7),
		Commitment.create(&"messa", "Messa", &"messa", 10.0, 1.0, 0.9, [GameTime.SUNDAY]),
	]


func _agenda(day := 1) -> Agenda:
	var a := Agenda.new()
	a.plan_day(day, _commitments())
	return a


func test_plan_day_takes_only_todays_commitments_once() -> void:
	var a := _agenda(1)  # lunedì
	assert_eq(a.entries.size(), 1, "di lunedì niente messa:")
	a.plan_day(1, _commitments())
	assert_eq(a.entries.size(), 1, "lo stesso giorno non si pianifica due volte:")
	var sunday := _agenda(7)
	assert_eq(sunday.entries.size(), 2, "la domenica c'è anche la messa:")
	assert_almost(float(sunday.entries[0]["start"]), 6 * 24.0 + 8.0)


func test_a_day_started_late_does_not_count_what_is_gone() -> void:
	var a := Agenda.new()
	a.plan_day(7, _commitments(), 0.0, null, 6 * 24.0 + 9.5)
	assert_eq(a.entries.size(), 1, "alle 9 e mezza l'orto delle 8 è andato, la messa delle 10 no:")
	assert_eq(a.entries[0]["id"], "messa")


func test_pull_grows_before_the_hour_and_stops_when_done() -> void:
	var a := _agenda()
	assert_eq(a.pull(&"orto", 6.0), 0.0, "due ore prima non chiama")
	var early := a.pull(&"orto", 7.4)
	var on_time := a.pull(&"orto", 8.0)
	assert_true(early > 0.0 and on_time > early, "chiama da prima e sempre più forte: %.1f poi %.1f" % [early, on_time])
	assert_almost(on_time, Agenda.PULL_BASE + Agenda.PULL * 0.7)
	assert_eq(a.pull(&"intagliare", 8.0), 0.0, "le altre azioni no")
	a.note_progress(&"orto", 8.0, 1.9)
	assert_eq(a.pull(&"orto", 9.9), 0.0, "fatto: non chiama più")
	assert_false(a.is_committed(&"orto", 9.9))


func test_a_later_commitment_overshadows_the_long_one() -> void:
	var a := Agenda.new()
	a.add(&"pascolo", "Pascolo", [&"pascolo"], 8.0, 6.0, 0.7)
	a.add(&"pranzo", "Pranzo", [&"pranzo_sacco", &"mangiare"], 12.5, 0.5, 0.3)
	assert_true(a.pull(&"pascolo", 11.0) > a.pull(&"pranzo_sacco", 11.0), "alle 11 conta il pascolo")
	assert_true(a.pull(&"mangiare", 12.6) > a.pull(&"pascolo", 12.6), "all'ora di pranzo il pascolo aspetta (vale anche l'alternativa)")
	assert_eq(a.due(12.6)["id"], "pranzo")
	a.note_progress(&"pranzo_sacco", 12.6, 0.5)
	assert_true(a.pull(&"pascolo", 13.2) > Agenda.PULL_BASE, "dopo mangiato il pascolo riprende")


func test_outcomes() -> void:
	var respected := _agenda()
	respected.note_progress(&"orto", 8.2, 1.9)
	assert_eq(respected.resolve(10.2)[0]["outcome"], "RESPECTED")
	var late := _agenda()
	assert_true(late.resolve(9.0).is_empty(), "finché la finestra è aperta non si chiude")
	late.note_progress(&"orto", 9.2, 1.0)
	assert_eq(late.resolve(10.6)[0]["outcome"], "LATE", "cominciato tardi e fatto a metà:")
	var missed := _agenda()
	var closed := missed.resolve(10.6)
	assert_eq(closed[0]["outcome"], "MISSED")
	assert_true(missed.resolve(11.0).is_empty(), "un impegno si chiude una volta sola")
	assert_true(Agenda.mood_effect(respected.entries[0]) > 0.0)
	assert_true(Agenda.mood_effect(closed[0]) < Agenda.mood_effect(late.entries[0]), "saltare pesa più che tardare")


func test_text_for_the_debug_panel() -> void:
	var a := _agenda()
	assert_eq(a.next_text(7.0), "08:00 Orto")
	assert_eq(a.next_text(9.0), "08:00 Orto (IN RITARDO)")
	assert_eq(a.lines(9.0)[0], "! in ritardo 08:00 Orto")
	a.resolve(11.0)
	assert_eq(a.lines(11.0)[0], "✗ saltato 08:00 Orto")
	assert_eq(a.next_text(11.0), "")


func test_round_trip() -> void:
	var a := _agenda(7)
	a.note_progress(&"orto", 6 * 24.0 + 8.0, 0.5)
	var copy := Agenda.from_dict(a.to_dict())
	assert_eq(copy.to_dict(), a.to_dict())
	assert_almost(copy.pull(&"messa", 6 * 24.0 + 10.0), a.pull(&"messa", 6 * 24.0 + 10.0))


# --- nella mente ----------------------------------------------------------------

func _action(id: StringName, place: StringName, need: StringName, rate: float, duration := 1.0) -> NpcAction:
	var a := NpcAction.new()
	a.id = id
	a.target_place = place
	a.duration_hours = duration
	a.satisfies = {need: rate}
	var c := NeedConsideration.new()
	c.need_id = need
	a.considerations.append(c)
	return a


func _need(id: StringName, value: float) -> Need:
	var n := Need.new()
	n.id = id
	n.value = value
	n.decay_per_hour = 0.0
	return n


## Una mente con un impegno (orto alle 8 per 2 ore) e la voglia di fare altro.
func _mind(thirst := 80.0) -> NpcMind:
	var def := NpcDefinition.new()
	def.id = &"ernesto"
	def.personality = Personality.new()
	def.personality.impulsivity = 0.0
	def.needs = [_need(&"scopo", 95.0), _need(&"divertimento", 30.0), _need(&"sete", thirst)]
	def.actions = [_action(&"orto", &"orto", &"scopo", 5.0, 2.0), _action(&"intagliare", &"casa", &"divertimento", 30.0), _action(&"bere", &"fontana", &"sete", 300.0, 0.25)]
	def.schedule = [Commitment.create(&"orto", "Orto", &"orto", 8.0, 2.0, 0.7)]
	return NpcMind.from_definition(def)


func _ctx() -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	for id: StringName in [&"orto", &"casa", &"fontana"]:
		ctx.places[id] = PlaceInfo.create(id, Vector3.ZERO)
	return ctx


## Fa passare il tempo fino a `until` con il corpo che arriva subito dove vuole la mente.
func _run(mind: NpcMind, ctx: WorldContext, until: float, seen: Array = []) -> void:
	while ctx.hour < until:
		ctx.npc_places[mind.npc_id] = mind.current_target if mind.current != null else &""
		mind.tick(0.05, ctx)
		if mind.current != null and not seen.has(mind.current.id):
			seen.append(mind.current.id)
		ctx.hour += 0.05


func test_commitment_wins_over_what_he_feels_like() -> void:
	var mind := _mind()
	var ctx := _ctx()
	ctx.hour = 6.5
	_run(mind, ctx, 7.0)
	assert_eq(mind.current.id, &"intagliare", "prima dell'ora fa quello che gli va:")
	_run(mind, ctx, 8.3)
	assert_eq(mind.current.id, &"orto", "all'ora dell'impegno ci va, anche senza voglia:")
	assert_eq(mind.next_commitment(), "08:00 Orto")
	var outcomes: Array = []
	mind.commitment_resolved.connect(func(e: Dictionary) -> void: outcomes.append(e["outcome"]))
	var mood := mind.agent.mood_bonus
	_run(mind, ctx, 10.6)
	assert_eq(outcomes, ["RESPECTED"])
	assert_true(mind.agent.mood_bonus > mood, "un impegno rispettato fa bene all'umore")
	_run(mind, ctx, 11.5)
	assert_eq(mind.current.id, &"intagliare", "fatto l'impegno, torna a fare quello che gli va:")


func test_urgent_need_wins_then_the_commitment_resumes() -> void:
	var mind := _mind(5.0)
	var ctx := _ctx()
	var seen: Array = []
	_run(mind, ctx, 8.6, seen)
	assert_true(seen.has(&"bere"), "con una sete terribile prima beve: %s" % [seen])
	_run(mind, ctx, 9.0)
	assert_eq(mind.current.id, &"orto", "poi riprende l'impegno:")


func test_the_hour_interrupts_a_long_action_even_with_a_neglected_need() -> void:
	var mind := _mind(100.0)
	mind.schedule = [Commitment.create(&"orto", "Orto", &"orto", 8.0, 2.0, 0.3)]
	(mind.needs[&"divertimento"] as Need).value = 90.0
	(mind.needs[&"sete"] as Need).decay_per_hour = 50.0  # alle 8 ha sete (25), ma non da morire
	for a in mind.actions:
		if a.id == &"intagliare":
			a.duration_hours = 4.0
	var ctx := _ctx()
	ctx.hour = 6.5
	_run(mind, ctx, 6.6)
	assert_eq(mind.current.id, &"intagliare")
	var seen: Array = []
	_run(mind, ctx, 8.2, seen)
	assert_true(seen.has(&"orto"), "un po' di sete non lo tiene a intagliare fino a mezzogiorno: all'ora va all'orto: %s" % [seen])


func test_missed_commitment_hurts_and_is_remembered() -> void:
	var mind := _mind()
	var ctx := _ctx()
	ctx.places.erase(&"orto")
	mind.shut_out_at[&"orto"] = 8.0  # trova chiuso: non può andarci
	_run(mind, ctx, 11.0)
	assert_true(mind.agent.mood_bonus < 0.0, "saltare l'impegno pesa sull'umore: %.1f" % mind.agent.mood_bonus)
	assert_true(mind.memory.knows("ernesto|missed|orto"), "e se lo ricorda")
	assert_eq(mind.agenda_lines()[0], "✗ saltato 08:00 Orto")


func test_mood_bonus_fades() -> void:
	var agent := AgentState.create(&"x")
	agent.add_mood(-12.0)
	agent.update_satisfaction(4.0)
	assert_almost(agent.mood_bonus, -12.0 + 4.0 * AgentState.MOOD_FADE)
	agent.update_satisfaction(100.0)
	assert_eq(agent.mood_bonus, 0.0, "col tempo passa")


# --- i dati veri ------------------------------------------------------------------

func test_every_commitment_points_to_an_action_of_that_npc() -> void:
	for id in IDS:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		assert_false(def.schedule.is_empty(), "%s ha un'agenda" % id)
		var known := def.actions.map(func(a: NpcAction) -> StringName: return a.id)
		for c in def.schedule:
			assert_true(known.has(c.action_id), "%s: l'impegno \"%s\" usa un'azione che ha (%s)" % [id, c.label, c.action_id])
			assert_true(c.duration_hours > 0.0 and c.importance > 0.0)


func test_thursday_cards_gather_people_at_the_osteria() -> void:
	var players := 0
	for id in IDS:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		for c in def.schedule:
			if c.action_id == &"carte" and c.applies_on(3) and not c.applies_on(2):
				players += 1
	assert_true(players >= 3, "il giovedì sera giocano a carte almeno in tre: %d" % players)


func test_give_up_closes_the_entry_now() -> void:
	var a := _agenda(1)
	var e: Dictionary = a.entries[0]
	Agenda.give_up(e, 8.5)
	var closed := a.resolve(8.5)
	assert_eq(closed.size(), 1, "rinunciato, l'impegno si chiude subito:")
	assert_eq(e["outcome"], "MISSED")
