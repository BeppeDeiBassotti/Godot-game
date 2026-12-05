extends TestCase
## La casa della zia (scheda 21, sim/house/): i lavori sono dati, i materiali si portano
## un pezzo alla volta e si consumano, senza attrezzi non si lavora, certi lavori da soli
## non si finiscono, l'aiuto di un abitante è un favore che passa dalla sua agenda, i
## lavori finiti danno alla casa riparo, tepore, riposo e acqua, e tutto si salva.

const Build := preload("res://tools/build_renovation.gd")
const P := AgentState.PLAYER_ID

var catalog: RenovationCatalog
var state: HouseState
var items: ItemRegistry
var bag: Inventory


func _init() -> void:
	catalog = RenovationCatalog.new()
	for j in Build.jobs():
		catalog.add(j)
	state = HouseState.new()
	items = ItemRegistry.new()
	bag = Inventory.create(P, 500.0, 200)


func _job(id: StringName) -> RenovationJob:
	return catalog.find(id)


## Un tipo d'oggetto finto con quell'id: i materiali veri arrivano con genera_oggetti.py.
func _def(id: StringName) -> ItemDefinition:
	var d := ItemDefinition.new()
	d.id = id
	d.display_name = String(id)
	d.weight = 0.1
	return d


func _give(id: StringName, count: int = 1) -> void:
	for i in count:
		Inventory.transfer(items.create(_def(id), P), null, bag, P, 0.0)


## Mette in tasca tutto quello che serve al lavoro, attrezzi compresi.
func _supply(job: RenovationJob) -> void:
	for item_id in job.material_ids():
		_give(item_id, job.needs(item_id))
	for tool in job.tools:
		if bag.count(tool) == 0:
			_give(tool)


## Fa un lavoro dall'inizio alla fine, con l'aiuto che serve.
func _finish(id: StringName, now: float = 10.0) -> void:
	var job := _job(id)
	_supply(job)
	RenovationRules.deliver(job, state, bag, P, now)
	if job.min_help_hours > 0.0:
		RenovationRules.add_help(job, state, &"ernesto", job.min_help_hours, 1.0, now)
	RenovationRules.work(job, state, bag, job.hours, now)


func test_the_jobs_on_disk_are_the_generated_ones() -> void:
	var on_disk := RenovationCatalog.load_all()
	assert_eq(on_disk.jobs.size(), Build.jobs().size(), "data/casa/ va rigenerata con tools/build_renovation.gd:")
	for j in Build.jobs():
		var saved := on_disk.find(j.id)
		assert_not_null(saved, "manca data/casa/%s.tres" % j.id)
		if saved != null:
			assert_eq(saved.label, j.label)
			assert_eq(saved.hours, j.hours)
			assert_eq(saved.material_ids(), j.material_ids(), "%s:" % j.id)
			assert_eq(saved.requires, j.requires, "%s:" % j.id)


func test_every_job_is_well_formed() -> void:
	assert_eq(catalog.jobs.size(), 10)
	for area in RenovationRules.AREAS:
		assert_true(catalog.in_area(area).size() >= 2, "ogni parte della casa si sistema in più passi: %s" % area)
	for job in catalog.ordered():
		assert_true(RenovationRules.AREAS.has(job.area), "%s: parte sconosciuta" % job.id)
		assert_true(job.label != "" and job.before_text != "" and job.after_text != "" and job.ask_help != "", "%s: testi" % job.id)
		assert_true(job.hours > 0.0 and job.min_help_hours < job.hours, "%s: ore" % job.id)
		assert_true(job.help_session > 0.0 and job.help_session <= RenovationHelp.TO_HOUR - RenovationHelp.FROM_HOUR, "%s: turno d'aiuto" % job.id)
		assert_false(job.materials.is_empty(), "%s: ogni lavoro chiede materiali" % job.id)
		assert_false(job.effects.is_empty(), "%s: ogni lavoro dà qualcosa alla casa" % job.id)
		for id in job.requires:
			assert_not_null(catalog.find(id), "%s aspetta un lavoro che non c'è: %s" % [job.id, id])
		for key: Variant in job.effects:
			assert_true(RenovationRules.EFFECTS.has(StringName(key)), "%s: effetto sconosciuto %s" % [job.id, key])
		for key: Variant in job.skilled:
			assert_true(ResourceLoader.exists("res://data/npcs/%s.tres" % key), "%s: del mestiere uno che non c'è: %s" % [job.id, key])
			assert_true(float(job.skilled[key]) > RenovationHelp.UNSKILLED, "%s: chi è del mestiere rende più degli altri" % job.id)


func test_requirements_never_loop_and_order_respects_them() -> void:
	var seen: Array[StringName] = []
	for job in catalog.ordered():
		assert_true(catalog.depth(job) < catalog.jobs.size(), "%s: i lavori si aspettano in giro" % job.id)
		for id in job.requires:
			if catalog.find(id).area == job.area:
				assert_true(seen.has(id), "%s viene dopo %s" % [job.id, id])
		seen.append(job.id)


func test_a_finished_house_has_every_effect_full() -> void:
	for effect in RenovationRules.EFFECTS:
		var total := 0.0
		for job in catalog.ordered():
			total += float(job.effects.get(effect, 0.0))
		assert_almost(total, 1.0, 0.001, "la somma di %s:" % effect)
	assert_almost(RenovationRules.comfort(catalog, state), 0.0, 0.001, "la casa parte in rovina:")
	for job in catalog.ordered():
		_finish(job.id)
		assert_true(state.is_done(job.id), "%s si finisce" % job.id)
	assert_true(RenovationRules.is_finished(catalog, state))
	assert_almost(RenovationRules.comfort(catalog, state), 1.0, 0.001)
	assert_true(RenovationRules.next_job(catalog, state) == null)
	assert_eq(bag.count(&"asse"), 0, "i materiali sono finiti nei lavori")
	assert_eq(bag.count(&"martello"), 1, "gli attrezzi restano")


func test_materials_and_tools_exist_or_are_awaited() -> void:
	var unknown: Array[StringName] = []
	for item_id: StringName in catalog.all_materials():
		if ItemDefinition.find(item_id) == null:
			unknown.append(item_id)
	for id in unknown:
		assert_true(Build.AWAITED_ITEMS.has(id), "materiale senza oggetto e non in AWAITED_ITEMS: %s" % id)
	for id in Build.AWAITED_ITEMS:
		assert_true(catalog.all_materials().has(id), "AWAITED_ITEMS nomina un oggetto che nessun lavoro usa: %s" % id)
	for job in catalog.ordered():
		for tool in job.tools:
			assert_not_null(ItemDefinition.find(tool), "%s: attrezzo che non esiste: %s" % [job.id, tool])


func test_materials_arrive_piece_by_piece() -> void:
	var job := _job(&"letto_telaio")  # 4 assi, 1 scatola di chiodi
	assert_eq(RenovationRules.status(job, state), RenovationRules.Status.MATERIALS)
	assert_eq(RenovationRules.missing(job, state), {&"asse": 4, &"chiodi": 1})
	_give(&"asse", 2)
	_give(&"mela")
	assert_eq(RenovationRules.deliver(job, state, bag, P, 9.0), {&"asse": 2})
	assert_eq(bag.count(&"asse"), 0, "le assi escono dalle tasche")
	assert_eq(bag.count(&"mela"), 1, "il resto non si tocca")
	assert_eq(RenovationRules.missing(job, state), {&"asse": 2, &"chiodi": 1})
	assert_true(RenovationRules.line(job, state).contains("asse 2"), RenovationRules.line(job, state))
	_give(&"asse", 5)
	_give(&"chiodi", 1)
	assert_eq(RenovationRules.deliver(job, state, bag, P, 10.0), {&"asse": 2, &"chiodi": 1})
	assert_eq(bag.count(&"asse"), 3, "non ne prende più di quelle che servono")
	assert_eq(RenovationRules.status(job, state), RenovationRules.Status.READY)
	assert_true(RenovationRules.deliver(job, state, bag, P, 11.0).is_empty(), "a cantiere pieno non prende altro")


func test_no_tools_no_work() -> void:
	var job := _job(&"letto_telaio")
	_give(&"asse", 4)
	_give(&"chiodi")
	RenovationRules.deliver(job, state, bag, P, 9.0)
	assert_eq(RenovationRules.missing_tools(job, bag), [&"sega", &"martello"] as Array[StringName])
	assert_eq(RenovationRules.work(job, state, bag, 1.0, 9.0), 0.0)
	assert_eq(RenovationRules.why_not(job, state, bag), "Mancano gli attrezzi.")
	_give(&"sega")
	_give(&"martello")
	assert_almost(RenovationRules.work(job, state, bag, 1.0, 9.0), 1.0)
	assert_eq(RenovationRules.status(job, state), RenovationRules.Status.UNDERWAY)
	assert_almost(RenovationRules.progress(job, state), 1.0 / 3.0)
	assert_almost(RenovationRules.work(job, state, bag, 5.0, 12.0), 2.0, 0.001, "non si lavora oltre la fine:")
	assert_true(state.is_done(job.id))
	assert_almost(float(state.done_at[job.id]), 12.0)
	assert_eq(RenovationRules.work(job, state, bag, 1.0, 13.0), 0.0, "un lavoro fatto è fatto")
	assert_almost(RenovationRules.level(catalog, state, RenovationRules.REST), 0.4)


func test_locked_job_waits_but_takes_materials() -> void:
	var job := _job(&"letto_materasso")
	_supply(job)
	assert_eq(RenovationRules.deliver(job, state, bag, P, 9.0), {&"paglia": 4, &"tela": 2}, "i materiali si possono già lasciare lì")
	assert_eq(RenovationRules.status(job, state), RenovationRules.Status.LOCKED)
	assert_eq(RenovationRules.blockers(job, state), [&"letto_telaio"] as Array[StringName])
	assert_eq(RenovationRules.work(job, state, bag, 1.0, 9.0), 0.0)
	_finish(&"letto_telaio")
	assert_eq(RenovationRules.status(job, state), RenovationRules.Status.READY)
	assert_eq(RenovationRules.next_job(catalog, state).id, &"tetto_travi", "il prossimo è il primo dell'elenco che si può toccare")


func test_some_jobs_cannot_be_finished_alone() -> void:
	var job := _job(&"tetto_travi")  # 6 ore, 2 almeno da un aiuto
	_supply(job)
	RenovationRules.deliver(job, state, bag, P, 9.0)
	assert_almost(RenovationRules.work(job, state, bag, 10.0, 9.0), 4.0, 0.001, "da solo arriva fin dove può:")
	assert_eq(RenovationRules.status(job, state), RenovationRules.Status.NEEDS_HELP)
	assert_eq(RenovationRules.why_not(job, state, bag), "Da solo più di così non si fa: serve una mano.")
	assert_false(state.is_done(job.id))
	# Rosa non è del mestiere: due ore sue ne valgono 1,2 e non bastano
	assert_almost(RenovationHelp.factor(job, &"rosa"), RenovationHelp.UNSKILLED)
	assert_almost(RenovationHelp.credit(job, state, &"rosa", 12.0), 1.2)
	assert_false(state.is_done(job.id))
	assert_almost(RenovationRules.help_owed(job, state), 0.8)
	# Ernesto sì: il suo aiuto chiude il lavoro, e non conta più di quello che restava
	assert_almost(RenovationHelp.factor(job, &"ernesto"), 1.5)
	assert_almost(RenovationHelp.credit(job, state, &"ernesto", 15.0), 0.8)
	assert_true(state.is_done(job.id))
	assert_eq(state.helpers_of(job.id), [&"ernesto", &"rosa"] as Array[StringName])
	assert_eq(RenovationHelp.credit(job, state, &"toni", 16.0), 0.0, "a lavoro finito l'aiuto non serve")


func test_help_first_leaves_less_to_the_player() -> void:
	var job := _job(&"tetto_travi")
	assert_eq(RenovationRules.add_help(job, state, &"ernesto", 2.0, 1.5, 9.0), 0.0, "senza materiali non c'è niente da aiutare")
	_supply(job)
	RenovationRules.deliver(job, state, bag, P, 9.0)
	assert_almost(RenovationRules.add_help(job, state, &"ernesto", 2.0, 1.5, 9.0), 3.0)
	assert_almost(RenovationRules.player_room(job, state), 3.0, 0.001, "l'aiuto in più toglie lavoro al giocatore:")
	assert_almost(RenovationRules.work(job, state, bag, 8.0, 10.0), 3.0)
	assert_true(state.is_done(job.id))


func test_children_do_not_help_and_help_is_asked_only_when_useful() -> void:
	var job := _job(&"tetto_travi")
	assert_false(RenovationHelp.can_help(job, state, &"ernesto", 70), "mancano i materiali")
	assert_true(RenovationHelp.askable(catalog, state).is_empty())
	_supply(job)
	RenovationRules.deliver(job, state, bag, P, 9.0)
	assert_true(RenovationHelp.can_help(job, state, &"ernesto", 70))
	assert_false(RenovationHelp.can_help(job, state, &"michele", 11), "un bambino sul tetto no")
	assert_false(RenovationHelp.can_help(job, state, P))
	var telaio := _job(&"letto_telaio")
	_supply(telaio)
	RenovationRules.deliver(telaio, state, bag, P, 9.0)
	var ask := RenovationHelp.askable(catalog, state)
	assert_eq(ask.size(), 2)
	assert_eq(ask[0].id, &"tetto_travi", "prima il lavoro che da soli non si finisce")


func test_help_is_a_favour_that_goes_through_the_agenda() -> void:
	var job := _job(&"tetto_travi")
	_supply(job)
	RenovationRules.deliver(job, state, bag, P, 9.0)
	var def := RenovationHelp.favour(job)
	assert_eq(RenovationHelp.job_of(def.id), job.id)
	assert_eq(RenovationHelp.job_of(&"favore_cipolle"), &"")
	assert_eq(def.ask_text, job.ask_help)
	assert_almost(def.min_rapport, job.help_rapport)
	var book := GoalBook.new()
	var agenda := Agenda.new()
	book.learn(def)
	var goal := book.start(def.id, 1)
	goal.about = P
	book.plan(agenda, null, 7.0)
	assert_eq(agenda.entries.size(), 1)
	var entry: Dictionary = agenda.entries[0]
	assert_eq(entry["place"], String(RenovationHelp.HOUSE_PLACE), "la voce dice dove: a casa del giocatore")
	assert_eq(entry["actions"], [String(RenovationHelp.VISIT_ACTION)])
	assert_almost(float(entry["duration"]), job.help_session)
	assert_true(String(entry["label"]).contains("travetti"), entry["label"])
	# ci va e ci resta: l'obiettivo riesce e le sue ore entrano nel lavoro
	agenda.note_progress(RenovationHelp.VISIT_ACTION, float(entry["start"]), float(entry["duration"]))
	var events: Array = []
	for closed in agenda.resolve(Agenda.deadline(entry) + 0.1):
		events.append_array(book.on_resolved(closed))
	assert_eq(events[-1][0], GoalBook.Event.ACHIEVED)
	assert_almost(RenovationHelp.credit(job, state, &"ernesto", 12.0), 3.0)
	assert_eq(state.all_helpers(), [&"ernesto"] as Array[StringName])


func test_a_villager_who_promised_walks_to_the_house_unless_it_is_locked() -> void:
	var job := _job(&"letto_telaio")
	var npc := NpcDefinition.new()
	npc.id = &"ernesto"
	npc.personality = Personality.new()
	var mind := NpcMind.from_definition(npc)
	var visit := NpcAction.new()
	visit.id = RenovationHelp.VISIT_ACTION
	visit.base_weight = 0.0
	mind.actions = [visit]
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 9.0
	ctx.places[RenovationHelp.HOUSE_PLACE] = PlaceInfo.create(RenovationHelp.HOUSE_PLACE, Vector3.ZERO)
	var goal := mind.give_goal(RenovationHelp.favour(job), ctx.day)
	goal.about = P
	mind.tick(0.05, ctx)
	var entry: Dictionary = mind.agenda.entries[-1]
	assert_eq(entry["place"], String(RenovationHelp.HOUSE_PLACE))
	ctx.hour = float(entry["start"])
	ctx.locked_places[RenovationHelp.HOUSE_PLACE] = P
	assert_true(mind.choose_action(ctx) == null, "se il giocatore ha chiuso a chiave non entra")
	ctx.locked_places.clear()
	mind.tick(0.05, ctx)
	assert_eq(mind.current.id, RenovationHelp.VISIT_ACTION)
	assert_eq(mind.current_target, RenovationHelp.HOUSE_PLACE, "a porta aperta ci va")


func test_state_survives_a_save() -> void:
	_finish(&"letto_telaio", 30.5)
	var job := _job(&"tetto_travi")
	_give(&"asse", 3)
	RenovationRules.deliver(job, state, bag, P, 31.0)
	_give(&"asse", 1)
	_give(&"chiodi", 2)
	_give(&"martello")
	_give(&"sega")
	RenovationRules.deliver(job, state, bag, P, 32.0)
	RenovationRules.work(job, state, bag, 1.25, 33.0)
	RenovationHelp.credit(job, state, &"rosa", 34.0)
	var json := JSON.stringify(SaveCodec.plain(state.to_dict()))
	var back := HouseState.from_dict(JSON.parse_string(json))
	assert_true(back.is_done(&"letto_telaio"))
	assert_almost(float(back.done_at[&"letto_telaio"]), 30.5)
	assert_eq(back.delivered_of(&"tetto_travi", &"asse"), 4)
	assert_eq(typeof(back.delivered[&"tetto_travi"][&"asse"]), TYPE_INT, "i pezzi tornano interi")
	assert_almost(back.player_hours_on(&"tetto_travi"), 1.25)
	assert_almost(back.help_hours_on(&"tetto_travi"), 1.2)
	assert_eq(back.helpers_of(&"tetto_travi"), [&"rosa"] as Array[StringName])
	assert_eq(RenovationRules.describe(catalog, back), RenovationRules.describe(catalog, state))
	assert_eq(JSON.stringify(SaveCodec.plain(back.to_dict())), json, "andata e ritorno identici")
	# un salvataggio vecchio, senza la sezione: la casa è quella dell'inizio
	var old := HouseState.from_dict({})
	assert_eq(RenovationRules.done_count(catalog, old), 0)


func test_describe_for_the_debug_panel() -> void:
	var text := RenovationRules.describe(catalog, state)
	assert_true(text.begins_with("0/10 lavori"), text)
	assert_true(text.contains("prossimo: Rinforzare i travetti del tetto: mancano i materiali (asse 4, chiodi 2)"), text)
	_finish(&"tetto_travi")
	text = RenovationRules.describe(catalog, state)
	assert_true(text.contains("riparo 30%"), text)
	assert_true(text.contains("hanno dato una mano: ernesto"), text)
