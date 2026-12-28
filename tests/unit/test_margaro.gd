extends TestCase
## Il margaro Tóni e la capra Bianchina (scheda 14, N7): la baita è casa sua, la capra lo
## segue, le sue abitudini (canna e pipa) hanno di che andare avanti.


func _def() -> NpcDefinition:
	return load("res://data/npcs/toni.tres")


func _action(d: NpcDefinition, id: StringName) -> NpcAction:
	for a in d.actions:
		if a.id == id:
			return a
	return null


func test_the_baita_is_his_home() -> void:
	var d := _def()
	assert_eq(d.home_place, &"baita_margaro")
	assert_eq(NpcMind.from_definition(d).first_name(), "Tóni")
	var text := FileAccess.get_file_as_string("res://world/paese.tscn")
	assert_true(text.contains('place_id = &"baita_margaro"\ntags = Array[StringName]([&"acqua", &"casa", &"bagno"])\nowner_id = &"toni"'), "la baita è casa di Tóni")
	assert_true(text.contains('place_id = &"letto_toni"'), "il suo letto")
	assert_true(text.contains('place_id = &"alpeggio"') and text.contains('place_id = &"canapaia"'), "l'alpeggio e le piante")
	var keys := d.starting_items.filter(func(i: ItemDefinition) -> bool: return i.opens_lock == &"baita_margaro")
	assert_eq(keys.size(), 1, "ha la chiave della baita")


func test_bianchina_follows_toni() -> void:
	var b: AnimalDefinition = load("res://data/animali/bianchina.tres")
	assert_eq(b.owner_id, &"toni")
	assert_true(b.follows_owner, "lo segue dappertutto")


func test_his_habits_have_something_to_smoke() -> void:
	var d := _def()
	var canna := _action(d, &"canna")
	var pipa := _action(d, &"pipa")
	var piante := _action(d, &"piante")
	assert_eq(canna.consumes_item, &"canna")
	assert_eq(pipa.consumes_item, &"cime_canapa")
	assert_eq(piante.pick_up_item, &"cime_canapa", "le cime le raccoglie dalle sue piante")
	var ids := d.starting_items.map(func(i: ItemDefinition) -> StringName: return i.id)
	assert_true(ids.has(&"pipa"), "la pipa ce l'ha in tasca (serve per le cime)")
	assert_true(ids.has(&"canna"), "e qualche canna già fatta")
	assert_true(d.personality.likes.has(&"canapa"), "chi fuma non giudica chi fuma")


func test_comes_down_twice_a_week() -> void:
	var d := _def()
	var down := d.schedule.filter(func(c: Commitment) -> bool: return c.action_id in [&"toma_pina", &"osteria"])
	assert_eq(down.size(), 2, "la toma alla Pina e il bicchiere")
	for c: Commitment in down:
		assert_eq(c.days, [1, 5] as Array[int], "il martedì e il sabato")
	# la toma si porta a bottega aperta: prima delle 15:30 la porta è chiusa e lui se ne va
	var pina := load("res://data/npcs/pina.tres") as NpcDefinition
	var opens := 24.0
	for c: Commitment in pina.schedule:
		if c.action_id == &"bottega" and c.start_hour > 12.0:
			opens = minf(opens, c.start_hour)
	for c: Commitment in down:
		if c.action_id == &"toma_pina":
			assert_true(c.start_hour >= opens, "la Pina apre alle %.2f, lui arriva alle %.2f" % [opens, c.start_hour])
