extends TestCase
## Ogni lavoro finito della casa della zia si vede e si sente (scheda 21, passo C4): il
## modello ha una versione prima e una dopo, il letto riposa di più, l'acqua disseta di più.

const Build := preload("res://tools/build_renovation.gd")
const PIECES := "res://assets/modelli/casa_giocatore_lavori.glb"
const CLEAR := Weather.Kind.SERENO

var catalog: RenovationCatalog
var state := HouseState.new()


func _init() -> void:
	catalog = RenovationCatalog.new()
	for j in Build.jobs():
		catalog.add(j)


func _finish(ids: Array) -> void:
	for id: StringName in ids:
		state.done_at[id] = 1.0


func _finish_all() -> void:
	_finish(catalog.jobs.keys())


func _player() -> AgentState:
	var a := AgentState.create(AgentState.PLAYER_ID)
	a.needs = NeedRules.player_needs()
	return a


func test_every_job_changes_something_you_can_see() -> void:
	var model := (load(PIECES) as PackedScene).instantiate()
	for job in catalog.ordered():
		var changed := 0
		for piece in model.get_children():
			var before := HouseComfort.shows(piece.name, state)
			state.done_at[job.id] = 1.0
			if HouseComfort.shows(piece.name, state) != before:
				changed += 1
			state.done_at.erase(job.id)
		assert_true(changed > 0, "%s: finito il lavoro non cambia niente da vedere" % job.id)
	for piece in model.get_children():
		var id := String(piece.name).split("_prima")[0].split("_dopo")[0]
		assert_not_null(catalog.find(StringName(id)), "%s: non è di nessun lavoro" % piece.name)
	model.free()


func test_every_job_makes_life_better() -> void:
	for job in catalog.ordered():
		var sleep := HouseComfort.sleep_factor(catalog, state, CLEAR)
		var water := HouseComfort.water_factor(catalog, state)
		state.done_at[job.id] = 1.0
		assert_true(HouseComfort.sleep_factor(catalog, state, CLEAR) > sleep or HouseComfort.water_factor(catalog, state) > water, "%s non serve a niente" % job.id)
		assert_true(HouseComfort.benefit_text(job) != "", "%s: non dice a cosa serve" % job.id)
		state.done_at.erase(job.id)


func test_a_finished_house_rests_and_quenches_more() -> void:
	var bed: NpcAction = load("res://data/attivita/dormire.tres")
	var tap: NpcAction = load("res://data/attivita/bere.tres")
	var bad_bed := HouseComfort.adapted(bed, catalog, state, CLEAR)
	var bad_tap := HouseComfort.adapted(tap, catalog, state, CLEAR)
	_finish_all()
	var good_bed := HouseComfort.adapted(bed, catalog, state, CLEAR)
	var good_tap := HouseComfort.adapted(tap, catalog, state, CLEAR)
	var normal := float(bed.satisfies[&"energia"])
	assert_true(float(bad_bed.satisfies[&"energia"]) < normal and normal < float(good_bed.satisfies[&"energia"]))
	assert_true(float(bad_tap.satisfies[&"sete"]) < float(good_tap.satisfies[&"sete"]))
	assert_eq(float(good_tap.satisfies[&"bagno"]), float(tap.satisfies[&"bagno"]), "cambia solo il bisogno principale")
	assert_eq(float(bed.satisfies[&"energia"]), normal, "il modello condiviso non si tocca")
	var tired := _player()
	tired.needs[&"energia"].value = 30.0
	assert_true(NeedRules.hours_needed(tired, good_bed) < NeedRules.hours_needed(tired, bad_bed), "in un buon letto si dorme meno per lo stesso riposo")


func test_even_the_ruin_lets_you_get_by() -> void:
	var tired := _player()
	tired.needs[&"energia"].value = 20.0
	var bed := HouseComfort.adapted(load("res://data/attivita/dormire.tres"), catalog, state, Weather.Kind.NEBBIOSO)
	NeedRules.step(tired, bed.duration_hours, bed)
	assert_true((tired.needs[&"energia"] as Need).value > 70.0, "una notte in rovina basta per la giornata")


func test_waking_up() -> void:
	var a := _player()
	assert_eq(HouseComfort.wake_up(a, 1.0, catalog, state, CLEAR), "", "un pisolino non cambia niente")
	HouseComfort.wake_up(a, 7.0, catalog, state, CLEAR)
	assert_true(a.mood_bonus < 0.0 and a.rested_hours == 0.0, "sul materasso sfondato ci si alza storti")
	_finish_all()
	var b := _player()
	b.condition.health = 50.0
	HouseComfort.wake_up(b, 7.0, catalog, state, CLEAR)
	assert_true(b.mood_bonus > 0.0 and b.rested_hours > 0.0 and b.condition.health > 60.0)
	var c := _player()
	NeedRules.step(b, 5.0)
	NeedRules.step(c, 5.0)
	assert_true((b.needs[&"energia"] as Need).value > (c.needs[&"energia"] as Need).value, "riposati ci si stanca meno")
	var again := AgentState.create(AgentState.PLAYER_ID)
	again.load_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_almost(again.rested_hours, b.rested_hours, 0.001)


func test_fog_comes_in_only_through_an_open_roof() -> void:
	assert_true(HouseComfort.sleep_factor(catalog, state, Weather.Kind.NEBBIOSO) < HouseComfort.sleep_factor(catalog, state, CLEAR))
	_finish([&"tetto_travi", &"tetto_piode"])
	assert_almost(HouseComfort.sleep_factor(catalog, state, Weather.Kind.NEBBIOSO), HouseComfort.sleep_factor(catalog, state, CLEAR), 0.001)


func test_the_fire_heals_and_cheers_up_to_a_point() -> void:
	_finish_all()
	var a := _player()
	a.condition.health = 40.0
	for i in 50:
		HouseComfort.by_the_fire(a, 0.2, catalog, state)
	assert_almost(a.condition.health, 70.0, 0.5)
	assert_true(a.mood_bonus > 0.0 and a.mood_bonus <= HouseComfort.FIRE_MOOD_MAX + 1.0)
