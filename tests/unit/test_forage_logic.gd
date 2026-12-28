extends TestCase
## Dove e quando nascono funghi, fiori e frutti (sim/nature/forage_logic.gd).


func _porcino() -> NatureSpecies:
	var s := NatureSpecies.new()
	s.item_id = &"porcino"
	s.months = [8, 9, 10]
	s.min_altitude = 800.0
	s.max_altitude = 1600.0
	s.hosts = [&"faggio", &"castagno", &"abete_rosso"]
	return s


func test_needs_month_altitude_and_host_tree() -> void:
	var s := _porcino()
	var beech := Habitat.make(1000.0, [&"faggio"])
	assert_true(ForageLogic.weight(s, beech, 9) > 0.0, "porcino sotto il faggio a settembre")
	assert_eq(ForageLogic.weight(s, beech, 4), 0.0, "ad aprile no")
	assert_eq(ForageLogic.weight(s, Habitat.make(1000.0, [&"betulla"]), 9), 0.0, "sotto la betulla no")
	assert_eq(ForageLogic.weight(s, Habitat.make(1800.0, [&"faggio"]), 9), 0.0, "troppo in alto")


func test_more_host_trees_more_mushrooms() -> void:
	var s := _porcino()
	var one := ForageLogic.weight(s, Habitat.make(1200.0, [&"faggio"]), 9)
	var many := ForageLogic.weight(s, Habitat.make(1200.0, [&"faggio", &"faggio", &"castagno"]), 9)
	assert_true(many > one)


func test_pasture_and_river_rules() -> void:
	var psilo := NatureSpecies.new()
	psilo.months = [10]
	psilo.needs_pasture = true
	assert_eq(ForageLogic.weight(psilo, Habitat.make(900.0), 10), 0.0, "fuori dal pascolo no")
	assert_true(ForageLogic.weight(psilo, Habitat.make(900.0, [], INF, true), 10) > 0.0)
	var wet := NatureSpecies.new()
	wet.months = [10]
	wet.river = NatureSpecies.River.NEAR
	wet.river_distance = 30.0
	assert_true(ForageLogic.weight(wet, Habitat.make(900.0, [], 10.0), 10) > 0.0)
	assert_eq(ForageLogic.weight(wet, Habitat.make(900.0, [], 200.0), 10), 0.0)


func test_pick_is_deterministic_and_skips_truffles() -> void:
	var s := _porcino()
	var truffle := NatureSpecies.new()
	truffle.item_id = &"tartufo_bianco"
	truffle.months = [9]
	truffle.found_by = &"maiale_tartufo"
	truffle.abundance = 100.0
	var h := Habitat.make(1000.0, [&"faggio"])
	for i in 20:
		assert_eq(ForageLogic.pick([s, truffle], h, 9, seeded_rng(i)), s, "il tartufo non nasce da solo")
	assert_eq(ForageLogic.pick([s], h, 3, seeded_rng()), null, "a marzo niente")
	assert_true(ForageLogic.candidates([truffle], h, 9, true).has(truffle), "il maiale lo trova")


func test_real_data_every_species_has_item_and_label() -> void:
	var all := NatureSpecies.all()
	assert_true(all.size() >= 27, "specie in data/natura: %d" % all.size())
	for s in all:
		var def := ItemDefinition.find(s.item_id)
		assert_not_null(def, "manca data/items/%s.tres" % s.item_id)
		if def == null:
			continue
		assert_eq(def.display_name, s.label(), "nome a schermo di %s" % s.item_id)
		assert_true(s.label().contains(" - "), "Nome scientifico - nome comune")
		assert_true(ResourceLoader.exists(def.scene_path), "scena di %s" % s.item_id)
		assert_false(s.months.is_empty(), "mesi di %s" % s.item_id)
		if s.edibility == &"mortale":
			assert_true(s.damage > 100.0, "%s deve poter uccidere" % s.item_id)


func test_real_data_seasons_make_sense() -> void:
	# A settembre in un castagneto basso: porcini, ovoli, castagne; il porcino nero è raro.
	var h := Habitat.make(850.0, [&"castagno", &"quercia", &"faggio"], 200.0)
	var c := ForageLogic.candidates(NatureSpecies.all(), h, 9)
	var ids: Array = c.keys().map(func(s: NatureSpecies) -> StringName: return s.item_id)
	for id: StringName in [&"porcino", &"ovolo_buono", &"castagna", &"tignosa_verdognola", &"chiodino"]:
		assert_true(ids.has(id), "%s a settembre nel castagneto" % id)
	assert_false(ids.has(&"laricino"), "il laricino vuole il larice")
	assert_false(ids.has(&"tartufo_bianco"), "il tartufo lo trova solo il maiale")
	var nero: NatureSpecies = NatureSpecies.for_item(&"porcino_nero")
	var edulis: NatureSpecies = NatureSpecies.for_item(&"porcino")
	assert_true(c[nero] < c[edulis] * 0.2, "il porcino nero è molto raro")
	# In alto sotto i larici, ad agosto: laricino e mirtilli.
	var high := Habitat.make(1400.0, [&"larice", &"abete_rosso"], 300.0)
	var c2 := ForageLogic.candidates(NatureSpecies.all(), high, 8)
	var ids2: Array = c2.keys().map(func(s: NatureSpecies) -> StringName: return s.item_id)
	assert_true(ids2.has(&"laricino"))
	assert_true(ids2.has(&"mirtilli"))
	assert_false(ids2.has(&"castagna"))


func test_calendar_fallback() -> void:
	assert_eq(NatureCalendar.month_for_day(1), NatureCalendar.START_MONTH)
	assert_eq(NatureCalendar.month_for_day(1 + NatureCalendar.DAYS_PER_MONTH), NatureCalendar.START_MONTH % 12 + 1)
	assert_eq(NatureCalendar.month_name(10), "ottobre")


func test_month_follows_the_game_calendar() -> void:
	# il gioco comincia il 1 ottobre: funghi e fiori devono seguire ottobre, non settembre
	var time := GameTime.new()
	assert_eq(NatureCalendar.month_name(NatureCalendar.month_of(time)), GameTime.MONTHS[time.month()])
