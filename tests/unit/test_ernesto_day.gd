extends TestCase
## Simula due giornate di Ernesto senza scena: il "corpo" è perfetto e
## arriva subito dove la mente vuole andare.


func _simulate(hours: float, step := 0.05) -> Dictionary:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	var mind := NpcMind.from_definition(def)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng(7)
	var t := GameTime.starting_at(1, 7.0)
	var log := {}  # action_id -> ore di gioco in cui è stata iniziata
	mind.action_changed.connect(func(a: NpcAction) -> void:
		if a != null:
			log.get_or_add(a.id, []).append(t.hour()))
	var elapsed := 0.0
	while elapsed < hours:
		ctx.hour = t.hour()
		ctx.npc_places[&"ernesto"] = mind.current.target_place if mind.current else &""
		mind.tick(step, ctx)
		t.total_hours += step
		elapsed += step
	return log


func test_definition_loads() -> void:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	assert_not_null(def)
	assert_eq(def.id, &"ernesto")
	assert_true(def.actions.size() >= 4, "almeno 4 azioni")


func test_ernesto_lives_a_varied_day() -> void:
	var log := _simulate(48.0)
	assert_true(log.size() >= 4, "almeno 4 azioni diverse in due giorni: %s" % [log.keys()])
	assert_true(log.has(&"dormire"), "dorme")
	var sleeps_at_night := false
	for h: float in log.get(&"dormire", []):
		if h >= 20.0 or h <= 5.0:
			sleeps_at_night = true
	assert_true(sleeps_at_night, "va a dormire di notte: %s" % [log.get(&"dormire")])
