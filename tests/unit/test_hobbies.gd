extends TestCase
## Gli hobby scelti dal carattere (sim/character/hobby_*.gd).

const IDS := ["ernesto", "rosa", "don_livio", "giulia", "ottavio"]


func _mind(id: String) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_catalog_actions_have_existing_animations() -> void:
	var model: CharacterModel = load("res://actors/character/character_model.tscn").instantiate()
	var anim: AnimationPlayer = model.get_node("AnimationPlayer")
	for h in HobbyCatalog.load_default().hobbies:
		assert_not_null(h.action, "%s ha un'attività" % h.id)
		assert_true(anim.has_animation(h.action.animation), "%s: animazione %s" % [h.id, h.action.animation])
		assert_true(h.at_home or h.action.target_place != &"", "%s: si fa da qualche parte" % h.id)
	model.free()


func test_each_villager_picks_hobbies_that_suit_them() -> void:
	assert_true(_mind("ernesto").hobbies.has(&"intaglio"), "Ernesto intaglia")
	assert_true(_mind("giulia").hobbies.has(&"fotografia"), "Giulia fotografa")
	assert_true(_mind("rosa").hobbies.has(&"piazza"), "Rosa chiacchiera in piazza")
	assert_true(_mind("don_livio").hobbies.has(&"preghiera"), "don Livio prega, per abitudine")
	assert_false(_mind("ottavio").hobbies.has(&"piazza"), "Ottavio non va in piazza a chiacchierare")
	for id: String in IDS:
		var m := _mind(id)
		assert_true(m.hobbies.size() >= 1 and m.hobbies.size() <= HobbyChooser.HOBBIES, "%s: %s" % [id, m.hobbies])


func test_choice_is_deterministic_and_follows_character() -> void:
	var cat := HobbyCatalog.load_default()
	var p := Personality.new()
	p.sociability = 95.0
	p.traits = [&"caloroso"]
	assert_eq(HobbyChooser.pick(p, cat)[0].id, &"piazza")
	var q := Personality.new()
	q.values = {&"fede": 100.0}
	q.traits = [&"gentile"]
	assert_eq(HobbyChooser.pick(q, cat)[0].id, &"preghiera")
	assert_eq(HobbyChooser.pick(p, cat).map(func(h: HobbyDefinition) -> StringName: return h.id), HobbyChooser.pick(p, cat).map(func(h: HobbyDefinition) -> StringName: return h.id))


func test_hobby_actions_are_added_once_and_at_home_when_needed() -> void:
	var e := _mind("ernesto")
	var carving := e.actions.filter(func(a: NpcAction) -> bool: return a.animation == &"intagliare")
	assert_eq(carving.size(), 1, "Ernesto intagliava già: l'hobby non aggiunge un doppione")
	var reading := e.actions.filter(func(a: NpcAction) -> bool: return a.id == &"hobby_lettura")
	if not reading.is_empty():
		assert_eq((reading[0] as NpcAction).target_place, e.home_place, "legge a casa sua")
	var cat := HobbyCatalog.load_default()
	assert_eq(cat.find(&"lettura").action.target_place, &"", "il modello del catalogo non cambia")


func test_hobbies_only_in_free_time() -> void:
	var cat := HobbyCatalog.load_default()
	for h in cat.hobbies:
		var has_window := h.action.considerations.any(func(c: Consideration) -> bool: return c is TimeWindowConsideration)
		assert_true(has_window, "%s solo in certe ore" % h.id)
		assert_true(h.action.satisfies.has(&"divertimento"), "%s diverte" % h.id)
