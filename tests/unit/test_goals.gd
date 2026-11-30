extends TestCase
## Obiettivi a medio termine: passi in ordine che entrano in agenda e avanzano con gli esiti.


func _definition() -> GoalDefinition:
	var buy := GoalStep.create("Chiodi dal fabbro", &"fabbro", 0.5)
	var fix := GoalStep.create("Salire sul tetto", &"tetto", 2.0, 8.0, 19.0, 1.0)
	fix.needs_item = &"chiodi"
	fix.fallback = buy
	return GoalDefinition.create(&"tetto", "Riparare il tetto", [GoalStep.create("Far legna", &"bosco", 1.0), fix], 3, 0.6)


func _book() -> GoalBook:
	var book := GoalBook.new()
	book.learn(_definition())
	return book


## Chiude la voce in attesa dell'obiettivo come se l'NPC l'avesse fatta (o saltata).
func _resolve(book: GoalBook, agenda: Agenda, done: bool) -> Array:
	for e in agenda.entries:
		if e.get("goal", "") != "" and e["outcome"] == "PENDING":
			if done:
				agenda.note_progress(StringName(e["actions"][0]), float(e["start"]), float(e["duration"]))
			var closed := agenda.resolve(Agenda.deadline(e) + 0.1)
			var events: Array = []
			for c in closed:
				events.append_array(book.on_resolved(c))
			return events
	return []


func test_free_slot_avoids_commitments() -> void:
	var a := Agenda.new()
	a.add(&"orto", "Orto", [&"orto"], 8.0, 3.0)
	a.add(&"pranzo", "Pranzo", [&"mangiare"], 12.5, 0.5)
	assert_almost(a.free_slot(7.0, 19.0, 1.0), 11.25, 0.001, "il primo buco è dopo l'orto, con un po' di respiro:")
	assert_almost(a.free_slot(7.0, 19.0, 2.0), 13.25, 0.001, "due ore ci stanno solo dopo pranzo:")
	assert_eq(a.free_slot(8.0, 11.0, 1.0), -1.0, "dentro l'orto non c'è posto")


func test_step_goes_into_the_agenda_once() -> void:
	var book := _book()
	var agenda := Agenda.new()
	assert_not_null(book.start(&"tetto", 1))
	assert_true(book.start(&"tetto", 1) == null, "lo stesso obiettivo non si apre due volte")
	book.plan(agenda, null, 9.0)
	assert_eq(agenda.entries.size(), 1)
	assert_eq(agenda.entries[0]["label"], "Far legna")
	assert_eq(agenda.entries[0]["goal"], "tetto")
	assert_true(agenda.is_committed(&"bosco", float(agenda.entries[0]["start"])), "il passo chiama come un impegno")
	book.plan(agenda, null, 11.0)
	assert_eq(agenda.entries.size(), 1, "finché la voce è in attesa non ne aggiunge altre:")


func test_steps_advance_and_the_goal_is_achieved() -> void:
	var book := _book()
	var agenda := Agenda.new()
	var inventory := Inventory.create(&"ernesto", 20.0, 8)
	var g := book.start(&"tetto", 1)
	book.plan(agenda, inventory, 9.0)
	assert_eq(_resolve(book, agenda, true)[0][0], GoalBook.Event.STEP_DONE)
	assert_eq(g.step, 1)
	# secondo passo: senza chiodi va prima dal fabbro (ripiego), e il passo resta da fare
	book.plan(agenda, inventory, 12.0)
	assert_eq(agenda.entries[-1]["label"], "Chiodi dal fabbro")
	assert_true(_resolve(book, agenda, true).is_empty())
	assert_eq(g.step, 1, "il ripiego non fa avanzare:")
	assert_true(book.text(g).contains("passo 2 di 2 (Salire sul tetto)"), book.text(g))


func test_blocked_without_fallback_then_failed_at_deadline() -> void:
	var book := GoalBook.new()
	var fix := GoalStep.create("Salire sul tetto", &"tetto", 1.0)
	fix.needs_item = &"chiodi"
	book.learn(GoalDefinition.create(&"tetto", "Riparare il tetto", [fix], 2, 0.6))
	var agenda := Agenda.new()
	var g := book.start(&"tetto", 1)
	assert_true(book.plan(agenda, Inventory.create(&"x", 20.0, 8), 9.0).is_empty())
	assert_eq(g.state, Goal.State.BLOCKED)
	assert_true(agenda.entries.is_empty(), "fermo: niente in agenda")
	var events := book.plan(agenda, null, 3 * 24.0 + 9.0)
	assert_eq(events[0][0], GoalBook.Event.FAILED, "oltre la scadenza fallisce:")
	assert_true(book.open_goals().is_empty())


func test_three_missed_steps_in_a_row_fail_the_goal() -> void:
	var book := _book()
	var agenda := Agenda.new()
	var g := book.start(&"tetto", 1)
	var last: Array = []
	for i in 3:
		book.plan(agenda, null, 9.0 + i * 3.0)
		last = _resolve(book, agenda, false)
	assert_eq(g.failures, 3)
	assert_eq(last[0][0], GoalBook.Event.FAILED)


func test_round_trip() -> void:
	var book := _book()
	var g := book.start(&"tetto", 2)
	g.step = 1
	g.step_hours = 0.5
	var copy := _book()
	copy.load_dict(book.to_dict())
	assert_eq(copy.to_dict(), book.to_dict())
	assert_eq(copy.text(copy.goals[0]), book.text(g))


func test_mind_carries_a_goal_to_the_end() -> void:
	var def := NpcDefinition.new()
	def.id = &"ernesto"
	def.personality = Personality.new()
	var bosco := NpcAction.new()
	bosco.id = &"bosco"
	bosco.target_place = &"bosco"
	var oziare := NpcAction.new()
	oziare.id = &"oziare"
	oziare.base_weight = 0.5
	def.actions = [bosco, oziare]
	var goal := GoalDefinition.create(&"legna", "Legna per l'inverno", [GoalStep.create("Far legna", &"bosco", 2.0, 8.0, 19.0, 1.0)], 3, 0.5)
	goal.starts_active = true
	def.goals = [goal]
	def.life_goal = "Stare in pace"
	var mind := NpcMind.from_definition(def)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.places[&"bosco"] = PlaceInfo.create(&"bosco", Vector3.ZERO)
	var seen: Array = []
	mind.goal_changed.connect(func(ev: GoalBook.Event, _g: Goal) -> void: seen.append(ev))
	ctx.hour = 8.0
	mind.tick(0.05, ctx)
	assert_true(mind.goal_lines()[0].begins_with("Legna per l'inverno, passo 1 di 1"), mind.goal_lines()[0])
	while ctx.hour < 18.0 and not seen.has(GoalBook.Event.ACHIEVED):
		ctx.npc_places[&"ernesto"] = mind.current_target if mind.current != null else &""
		mind.tick(0.05, ctx)
		ctx.hour += 0.05
	assert_true(seen.has(GoalBook.Event.ACHIEVED), "in giornata fa le sue due ore di legna, in due volte: %s" % [seen])
	assert_true(mind.agent.mood_bonus > 0.0, "riuscirci fa bene all'umore")
	assert_true(mind.memory.knows("ernesto|achieved|legna"))
	assert_true(mind.goal_lines().is_empty())


func test_real_goals_use_actions_the_npc_has() -> void:
	for id: StringName in [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		assert_true(def.life_goal != "", "%s ha uno scopo di vita" % id)
		var known := def.actions.map(func(a: NpcAction) -> StringName: return a.id)
		for g in def.goals:
			for s in g.steps:
				assert_true(known.has(s.action_id), "%s, \"%s\": il passo \"%s\" usa un'azione che ha" % [id, g.label, s.label])
