extends TestCase
## Simula due giornate di Ernesto senza scena: il "corpo" è perfetto e
## arriva subito dove la mente vuole andare.


func _simulate(hours: float, step := 0.05) -> Dictionary:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	var mind := NpcMind.from_definition(def)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng(7)
	var t := GameTime.starting_at(1, 7.0)
	var starts := {}  # action_id -> ore di gioco in cui è stata iniziata
	mind.action_changed.connect(func(a: NpcAction) -> void:
		if a != null:
			starts.get_or_add(a.id, []).append(t.hour()))
	ctx.places = TestPlaces.village()
	var elapsed := 0.0
	while elapsed < hours:
		ctx.hour = t.hour()
		ctx.day = t.day()
		ctx.npc_places[&"ernesto"] = mind.current_target if mind.current else &""
		ctx.npc_positions[&"ernesto"] = TestPlaces.position_of(ctx.places, mind.current_target)
		mind.tick(step, ctx)
		t.total_hours += step
		elapsed += step
	return starts


func test_definition_loads() -> void:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	assert_not_null(def)
	assert_eq(def.id, &"ernesto")
	assert_true(def.actions.size() >= 4, "almeno 4 azioni")


func test_ernesto_lives_a_varied_day() -> void:
	var starts := _simulate(48.0)
	assert_true(starts.size() >= 4, "almeno 4 azioni diverse in due giorni: %s" % [starts.keys()])
	assert_true(starts.has(&"dormire"), "dorme")
	var sleeps_at_night := false
	for h: float in starts.get(&"dormire", []):
		if h >= 20.0 or h <= 5.0:
			sleeps_at_night = true
	assert_true(sleeps_at_night, "va a dormire di notte: %s" % [starts.get(&"dormire")])
	assert_true(starts.has(&"bere"), "beve")
	assert_true(starts.has(&"lavarsi"), "si lava")


func test_needs_stay_reasonable() -> void:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	var mind := NpcMind.from_definition(def)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng(11)
	ctx.places = TestPlaces.village()
	var t := GameTime.starting_at(1, 7.0)
	for i in range(int(72.0 / 0.05)):
		ctx.hour = t.hour()
		ctx.npc_places[&"ernesto"] = mind.current_target if mind.current else &""
		ctx.npc_positions[&"ernesto"] = TestPlaces.position_of(ctx.places, mind.current_target)
		mind.tick(0.05, ctx)
		t.total_hours += 0.05
	assert_true(mind.needs[&"sete"].value > 10.0, "dopo 3 giorni non muore di sete: %.0f" % mind.needs[&"sete"].value)
	assert_true(mind.satisfaction > 30.0, "dopo 3 giorni è ragionevolmente soddisfatto: %.0f" % mind.satisfaction)
