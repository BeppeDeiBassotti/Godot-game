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
	var first := book.plan(agenda, Inventory.create(&"x", 20.0, 8), 9.0)
	assert_eq(first[0][0], GoalBook.Event.BLOCKED, "quando si ferma lo dice:")
	assert_eq(g.state, Goal.State.BLOCKED)
	assert_true(book.plan(agenda, Inventory.create(&"x", 20.0, 8), 11.0).is_empty(), "e lo dice una volta sola")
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


func _wood() -> ItemDefinition:
	var def := ItemDefinition.new()
	def.id = &"legna"
	def.weight = 2.0
	return def


## Legna: tre ore nel bosco una al giorno (dà 2 ciocchi), poi spaccarla (ne consuma 2).
func _wood_book() -> GoalBook:
	var gather := GoalStep.create("Far legna", &"bosco", 3.0, 8.0, 19.0, 1.0)
	gather.once_a_day = true
	gather.gives_item = _wood()
	gather.gives_count = 2
	var more := GoalStep.create("Altra legna", &"bosco", 1.0)
	more.gives_item = gather.gives_item
	var chop := GoalStep.create("Spaccarla", &"legna", 1.0, 8.0, 19.0, 1.0)
	chop.needs_item = &"legna"
	chop.needs_count = 2
	chop.uses_up = true
	chop.fallback = more
	var book := GoalBook.new()
	book.learn(GoalDefinition.create(&"legna_inverno", "Legna per l'inverno", [gather, chop], 7, 0.5))
	return book


## Fa la voce in attesa (se c'è) e la chiude, con gli oggetti veri.
func _do(book: GoalBook, agenda: Agenda, inventory: Inventory, items: ItemRegistry) -> Array:
	for e in agenda.entries:
		if e.get("goal", "") != "" and e["outcome"] == "PENDING":
			agenda.note_progress(StringName(e["actions"][0]), float(e["start"]), float(e["duration"]))
			var events: Array = []
			for c in agenda.resolve(Agenda.deadline(e) + 0.1):
				events.append_array(book.on_resolved(c, inventory, items, float(e["start"])))
			return events
	return []


func test_once_a_day_step_takes_three_days_then_gives_the_wood() -> void:
	var book := _wood_book()
	var agenda := Agenda.new()
	var inventory := Inventory.create(&"ernesto", 20.0, 8)
	var items := ItemRegistry.new()
	var g := book.start(&"legna_inverno", 1)
	for day in 3:
		var morning := day * 24.0 + 9.0
		book.plan(agenda, inventory, morning)
		assert_eq(g.step, 0, "giorno %d: è ancora al bosco" % (day + 1))
		_do(book, agenda, inventory, items)
		if g.step > 0:
			break
		book.plan(agenda, inventory, morning + 3.0)
		assert_false(agenda.entries.any(func(e: Dictionary) -> bool: return e["outcome"] == "PENDING"), "una volta al giorno: nel pomeriggio non ci torna")
	assert_eq(g.step, 1, "dopo tre giorni passa a spaccarla:")
	assert_eq(inventory.count(&"legna"), 2, "e la legna ce l'ha addosso:")
	assert_true(book.text(g).contains("passo 2 di 2"), book.text(g))


func test_stolen_item_sends_him_back_then_the_step_uses_it_up() -> void:
	var book := _wood_book()
	var agenda := Agenda.new()
	var inventory := Inventory.create(&"ernesto", 20.0, 8)
	var items := ItemRegistry.new()
	var g := book.start(&"legna_inverno", 1)
	g.step = 1
	Inventory.transfer(items.create(_wood(), &"ernesto"), null, inventory, &"ernesto", 0.0)  # gliene hanno rubato uno
	book.plan(agenda, inventory, 9.0)
	assert_eq(agenda.entries[-1]["label"], "Altra legna", "gliene manca uno: torna nel bosco")
	_do(book, agenda, inventory, items)
	assert_eq(inventory.count(&"legna"), 2, "il ripiego gli dà quello che mancava:")
	assert_eq(g.step, 1, "il passo vero resta da fare:")
	book.plan(agenda, inventory, 12.0)
	assert_eq(agenda.entries[-1]["label"], "Spaccarla")
	var events := _do(book, agenda, inventory, items)
	assert_eq(events[0][0], GoalBook.Event.ACHIEVED)
	assert_eq(inventory.count(&"legna"), 0, "spaccata: non ce l'ha più in tasca")


func test_weekly_goal_is_born_on_its_day_once() -> void:
	var book := GoalBook.new()
	var cook := GoalStep.create("Cucinare", &"cucinare", 1.0)
	var def := GoalDefinition.create(&"cena", "Cena del sabato", [cook], 1, 0.5)
	def.repeat_weekday = 4
	book.learn(def)
	var agenda := Agenda.new()
	book.plan(agenda, null, 3 * 24.0 + 9.0)  # giovedì
	assert_true(book.open_goals().is_empty(), "di giovedì non ci pensa")
	book.plan(agenda, null, 4 * 24.0 + 9.0)  # venerdì
	assert_eq(book.open_goals().size(), 1, "il venerdì nasce:")
	_resolve(book, agenda, true)
	assert_true(book.open_goals().is_empty(), "fatta")
	book.plan(agenda, null, 4 * 24.0 + 15.0)
	assert_true(book.open_goals().is_empty(), "lo stesso venerdì non rinasce")
	book.plan(agenda, null, 11 * 24.0 + 9.0)
	assert_eq(book.open_goals().size(), 1, "il venerdì dopo sì:")


func test_blocked_goal_weighs_on_the_mood_and_is_remembered() -> void:
	var def := NpcDefinition.new()
	def.id = &"ernesto"
	def.personality = Personality.new()
	var fix := GoalStep.create("Salire sul tetto", &"tetto", 1.0)
	fix.needs_item = &"chiodi"
	var goal := GoalDefinition.create(&"tetto", "Riparare il tetto", [fix], 5, 0.6)
	goal.starts_active = true
	def.goals = [goal]
	var mind := NpcMind.from_definition(def)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	mind.tick(0.05, ctx)
	assert_true(mind.agent.mood_bonus < 0.0, "restare fermo pesa un po'")
	assert_true(mind.memory.knows("ernesto|stuck_on|tetto"))
	assert_true(mind.goal_lines()[0].contains("FERMO"), mind.goal_lines()[0])


func test_alternative_action_pulls_a_little_less() -> void:
	var a := Agenda.new()
	a.add(&"visite", "Visite", [&"visite", &"visite_piazza"], 16.0, 1.0, 0.5)
	assert_true(a.pull(&"visite_piazza", 16.2) > 0.0, "anche il ripiego chiama")
	assert_true(a.pull(&"visite", 16.2) > a.pull(&"visite_piazza", 16.2), "ma la via solita di più")


## Una mente con un solo obiettivo che nasce da sé, e il mondo intorno.
func _auto_mind(def: GoalDefinition, id: StringName = &"don_livio") -> NpcMind:
	def.auto = true
	var npc := NpcDefinition.new()
	npc.id = id
	npc.personality = Personality.new()
	npc.goals = [def]
	return NpcMind.from_definition(npc)


func _world(hour: float = 9.0) -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = hour
	return ctx


func test_seasonal_goal_is_born_once_in_its_season() -> void:
	var def := GoalDefinition.create(&"legna", "Legna", [GoalStep.create("Far legna", &"bosco", 1.0)], 7, 0.5)
	def.seasons = [&"autunno"]
	def.once = true
	var mind := _auto_mind(def)
	var ctx := _world()
	assert_eq(GameTime.season_of_day(1), &"autunno", "la partita comincia il 1 ottobre:")
	assert_eq(GameTime.season_of_day(100), &"inverno")
	var born := GoalTriggers.spawn(mind, ctx)
	assert_not_null(born, "d'autunno gli viene in mente")
	born.state = Goal.State.DONE
	ctx.day = 20
	assert_true(GoalTriggers.spawn(mind, ctx) == null, "una volta sola")
	var again := GoalDefinition.create(&"legna", "Legna", [], 7, 0.5)
	again.seasons = [&"autunno"]
	var winter := _auto_mind(again)
	ctx.day = 100
	assert_true(GoalTriggers.spawn(winter, ctx) == null, "d'inverno no")


func test_character_and_chance_decide_who_gets_the_idea() -> void:
	var def := GoalDefinition.create(&"foto", "Foto", [GoalStep.create("Foto", &"foto", 1.0)], 5, 0.4)
	def.min_trait = &"curiosity"
	def.min_trait_value = 70.0
	var dull := _auto_mind(def)
	assert_true(GoalTriggers.spawn(dull, _world()) == null, "chi non è curioso non ci pensa")
	var keen := _auto_mind(def)
	keen.personality.curiosity = 90.0
	assert_not_null(GoalTriggers.spawn(keen, _world()), "chi è curioso sì")
	def.daily_chance = 0.0
	var unlucky := _auto_mind(def)
	unlucky.personality.curiosity = 90.0
	var ctx := _world()
	assert_true(GoalTriggers.spawn(unlucky, ctx) == null, "con probabilità zero mai")
	assert_eq(unlucky.goals.rolled[&"foto"], 1, "ha tirato una volta oggi:")


func test_a_fresh_memory_starts_a_goal_and_cooldown_holds_it() -> void:
	var def := GoalDefinition.create(&"in_pari", "Rimettersi in pari", [GoalStep.create("Stalla", &"stalla", 1.0)], 3, 0.6)
	def.remembers_verb = &"missed"
	def.remembers_object = &"mungitura_sera"
	def.cooldown_days = 3
	var mind := _auto_mind(def, &"ottavio")
	var ctx := _world()
	assert_true(GoalTriggers.spawn(mind, ctx) == null, "senza il ricordo niente")
	var m := Memory.new()
	m.id = &"m1"
	m.subject = &"ottavio"
	m.verb = &"missed"
	m.object = &"mungitura_sera"
	m.game_time = ctx.total_hours()
	mind.memory.add(m)
	ctx.hour = 10.0
	var born := GoalTriggers.spawn(mind, ctx)
	assert_not_null(born, "aver saltato la mungitura lo fa nascere")
	assert_eq(born.about, &"", "parla di sé: non riguarda nessun altro")
	born.state = Goal.State.DONE
	ctx.day = 2
	assert_true(GoalTriggers.spawn(mind, ctx) == null, "il giorno dopo è ancora in pausa")
	ctx.day = 6
	assert_true(GoalTriggers.spawn(mind, ctx) == null, "e dopo la pausa il ricordo è vecchio")


func test_seeing_someone_sad_starts_a_visit_at_their_home() -> void:
	var visit := GoalStep.create("Passare da {chi}", &"visita_conforto", 0.75, 8.0, 19.0, 0.75)
	visit.at_about_home = true
	var def := GoalDefinition.create(&"stare_vicino", "Stare vicino a {chi}", [visit], 4, 0.6)
	def.sees_sad_below = 45.0
	def.about_mood = 10.0
	var mind := _auto_mind(def)
	var action := NpcAction.new()
	action.id = &"visita_conforto"
	action.base_weight = 0.0
	mind.actions = [action]
	var ctx := _world()
	ctx.places[&"casa_ottavio"] = PlaceInfo.create(&"casa_ottavio", Vector3.ZERO)
	ctx.households[&"casa_ottavio"] = Household.create(&"casa_ottavio", &"ottavio", Household.KeyHabit.OPEN_BY_DAY, &"", 0)
	ctx.npc_places = {&"don_livio": &"osteria", &"ottavio": &"osteria", &"rosa": &"chiesa"}
	ctx.moods = {&"ottavio": 60.0, &"rosa": 10.0}
	mind.tick(0.05, ctx)
	assert_true(mind.goals.open_goals().is_empty(), "Ottavio sta abbastanza bene e Rosa non è lì: niente")
	ctx.moods[&"ottavio"] = 30.0
	ctx.hour = 10.0
	mind.tick(0.05, ctx)
	assert_eq(mind.goal_lines()[0].get_slice(",", 0), "Stare vicino a Ottavio")
	var entry: Dictionary = mind.agenda.entries[-1]
	assert_eq(entry["label"], "Passare da Ottavio")
	assert_eq(entry["place"], "casa_ottavio", "la voce dice dove:")
	ctx.hour = float(entry["start"])
	mind.tick(0.05, ctx)
	assert_eq(mind.current.id, &"visita_conforto")
	assert_eq(mind.current_target, &"casa_ottavio", "e ci va davvero")
	ctx.locked_places[&"casa_ottavio"] = &"ottavio"
	assert_true(mind.choose_action(ctx) == null, "a porta chiusa a chiave non insiste")
	action.base_weight = 1.0
	assert_true(mind.choose_action(ctx) == null, "nemmeno se la visita gli andrebbe comunque")
	# e l'ora dell'impegno non ce lo rimanda mentre fa altro (faceva avanti e indietro)
	var other := NpcAction.new()
	other.id = &"bere"
	other.base_weight = 1.0
	other.duration_hours = 2.0
	mind.actions = [action, other]
	action.base_weight = 0.0
	mind.door_blocked(ctx)  # il corpo ha trovato chiuso: sceglie altro
	assert_eq(mind.current.id, &"bere")
	var third := NpcAction.new()  # gli viene voglia d'altro: è qui che l'impegno lo richiamava
	third.id = &"osteria"
	third.base_weight = 5.0
	mind.actions.append(third)
	for i in 6:
		mind.tick(0.02, ctx)
		assert_true(mind.current == null or mind.current.id != &"visita_conforto", "resta su altro finché la porta è chiusa")


func test_comfort_cheers_up_the_other_and_is_remembered() -> void:
	var def := GoalDefinition.create(&"stare_vicino", "Stare vicino a {chi}", [], 4, 0.6)
	def.about_mood = 10.0
	var goal := Goal.new()
	goal.about = &"ottavio"
	var ottavio := NpcMind.new()
	ottavio.npc_id = &"ottavio"
	GoalTriggers.comfort(def, goal, &"don_livio", ottavio, 50.0)
	assert_almost(ottavio.agent.mood_bonus, 10.0, 0.001, "gli fa bene:")
	assert_almost(ottavio.affection_for(&"don_livio"), 5.0, 0.001, "e gli vuole un po' più bene:")
	assert_true(ottavio.memory.knows("don_livio|comforted|ottavio"))


func test_gift_that_does_not_fit_is_not_created() -> void:
	var book := _wood_book()
	var agenda := Agenda.new()
	var full := Inventory.create(&"ernesto", 20.0, 1)
	var items := ItemRegistry.new()
	var g := book.start(&"legna_inverno", 1)
	g.step_hours = 2.0
	book.plan(agenda, full, 9.0)
	_do(book, agenda, full, items)
	assert_eq(full.count(&"legna"), 1, "ce ne sta uno solo:")
	assert_eq(items.next_uid, 2, "e il secondo non è mai nato:")


func test_round_trip() -> void:
	var book := _book()
	var g := book.start(&"tetto", 2)
	g.step = 1
	g.step_hours = 0.5
	var copy := _book()
	g.about = &"ottavio"
	book.rolled[&"tetto"] = 3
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


## Ognuno ha almeno un favore da chiedergli, fatto con un'azione sua, che dà un oggetto
## che esiste e che trova posto nella sua giornata.
func test_everyone_has_a_favour_they_can_really_do() -> void:
	for id: StringName in [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		assert_false(def.favours.is_empty(), "%s ha un favore da chiedergli" % id)
		var known := def.actions.map(func(a: NpcAction) -> StringName: return a.id)
		for f in def.favours:
			assert_true(f.ask_text != "", "%s: il favore ha la sua domanda" % id)
			var last: GoalStep = f.steps[-1]
			assert_true(known.has(last.action_id), "%s, \"%s\": usa un'azione che ha" % [id, f.label])
			assert_not_null(last.gives_item, "%s: dà un oggetto che esiste" % id)
			# Deve trovare posto entro la scadenza: provo i primi giorni, perché in certe
			# giornate l'ora libera la prende un altro obiettivo (la legna di Ernesto).
			var fits := false
			var mind := NpcMind.from_definition(def)
			var ctx := WorldContext.new()
			ctx.rng = seeded_rng()
			ctx.hour = 6.0
			for day in range(3, 3 + f.deadline_days):
				ctx.day = day
				mind.tick(0.05, ctx)
				if mind.goals.find(f.id) == null:
					mind.give_goal(f, ctx.day)
				mind.goals.plan(mind.agenda, mind.agent.inventory, ctx.total_hours())
				fits = fits or mind.agenda.entries.any(func(e: Dictionary) -> bool: return e.get("goal", "") == String(f.id))
			assert_true(fits, "%s: il favore trova posto in giornata" % id)


# --- Obiettivi che nascono dai rapporti (scheda 7, M3) ---------------------------

func _villager(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func _village_ctx() -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 9.0
	for id: StringName in [&"ernesto", &"rosa", &"giulia", &"ottavio", &"don_livio"]:
		ctx.npc_places[id] = &""
	return ctx


func test_the_impulsive_go_and_tell_off_who_they_resent_the_calm_do_not() -> void:
	var ctx := _village_ctx()
	for id: StringName in [&"giulia", &"ernesto"]:
		var mind := _villager(id)
		var wrong := Memory.new()
		wrong.subject = &"rosa"
		wrong.verb = &"stole_from"
		wrong.object = id
		wrong.emotional_weight = -60.0
		wrong.game_time = ctx.total_hours()
		mind.memory.add(wrong)
		mind.relationship_with(&"rosa").adjust_lasting(-60.0, 0.0)
		for other: StringName in mind.goals.definitions.keys():
			if other != &"dirlo_in_faccia":
				mind.goals.definitions.erase(other)  # qui si guarda solo questo innesco
		var born := GoalTriggers.spawn(mind, ctx)
		if mind.personality.impulsivity >= 55.0:
			assert_not_null(born, "%s è impulsiva: ci va" % id)
			assert_eq(born.goal_id, &"dirlo_in_faccia")
			assert_eq(born.about, &"rosa")
		else:
			assert_true(born == null, "%s è posato: se la tiene" % id)


func test_telling_off_leaves_a_mark_on_both() -> void:
	var ctx := _village_ctx()
	var giulia := _villager(&"giulia")
	var rosa := _villager(&"rosa")
	var wrong := Memory.new()
	wrong.subject = &"rosa"
	wrong.verb = &"insulted"
	wrong.object = &"giulia"
	wrong.emotional_weight = -70.0
	giulia.memory.add(wrong)
	giulia.relationship_with(&"rosa").adjust_lasting(-40.0, 0.0)
	SocialIntentions.update(giulia, ctx)
	var angry := giulia.regard_for(&"rosa")
	var before := rosa.regard_for(&"giulia")
	assert_true(SocialIntentions.carry_out(giulia, rosa, Intention.TELL_OFF, ctx.total_hours()), "Giulia ce l'ha con Rosa: %.1f" % angry)
	assert_true(giulia.regard_for(&"rosa") > angry + 5.0, "si è sfogata")
	assert_true(rosa.regard_for(&"giulia") < before - 5.0, "a Rosa non è piaciuto")
	assert_true(rosa.memory.memories.any(func(m: Memory) -> bool: return m.verb == &"told_off" and m.subject == &"giulia"))
	# una sfuriata sola non basta a far partire la faida: Rosa non va a restituirla
	SocialIntentions.update(rosa, ctx)
	assert_true(rosa.intentions.of_kind(Intention.TELL_OFF).is_empty(), "stima di Rosa per Giulia dopo la sfuriata: %.1f" % rosa.regard_for(&"giulia"))
	assert_false(SocialIntentions.carry_out(giulia, rosa, Intention.TELL_OFF, ctx.total_hours()), "non glielo ridice")


func test_a_visit_is_returned_once() -> void:
	var ctx := _village_ctx()
	var ottavio := _villager(&"ottavio")
	assert_true(GoalTriggers.spawn(ottavio, ctx) == null or ottavio.goals.find(&"ricambiare") == null, "senza motivo non va a trovare nessuno")
	var livio := _villager(&"don_livio")
	var visit: GoalDefinition = livio.goals.definitions[&"stare_vicino"]
	var g := livio.give_goal(visit, 3)
	g.about = &"ottavio"
	GoalTriggers.comfort(visit, g, &"don_livio", ottavio, ctx.total_hours())
	ottavio.goals.next_trigger_check = 0.0
	var back := GoalTriggers.spawn(ottavio, ctx)
	assert_not_null(back, "don Livio gli è stato vicino: vuole ricambiare")
	assert_eq(back.goal_id, &"ricambiare")
	assert_eq(back.about, &"don_livio")
	# la visita ricambiata lascia a don Livio un ricordo diverso: lui non ricambia a sua volta
	assert_true(SocialIntentions.carry_out(ottavio, livio, Intention.THANK, ctx.total_hours()))
	assert_true(livio.memory.memories.any(func(m: Memory) -> bool: return m.verb == &"thanked"))
	livio.goals.goals.clear()
	livio.goals.next_trigger_check = 0.0
	var again := GoalTriggers.spawn(livio, ctx)
	assert_true(again == null or again.goal_id != &"ricambiare", "niente ping-pong")
