extends TestCase
## I tre tipi di oggetti (sim/property/ownership.gd): unici, anonimi, comuni, e chi
## riconosce cosa.

const P := AgentState.PLAYER_ID

var registry := ItemRegistry.new()


func _mind(id: String) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func _item(id: StringName, owner: StringName) -> ItemInstance:
	return registry.create(ItemDefinition.find(id), owner)


func test_kinds_come_from_the_tags() -> void:
	assert_eq(Ownership.kind(ItemDefinition.find(&"foto_nonno")), Ownership.Kind.UNIQUE, "una foto")
	assert_eq(Ownership.kind(ItemDefinition.find(&"diario_parroco")), Ownership.Kind.UNIQUE, "un diario")
	assert_eq(Ownership.kind(ItemDefinition.find(&"mela")), Ownership.Kind.ANONYMOUS, "una mela")
	assert_eq(Ownership.kind(ItemDefinition.find(&"legna")), Ownership.Kind.ANONYMOUS, "un pezzo di legno")
	assert_eq(Ownership.kind(ItemDefinition.find(&"rastrello")), Ownership.Kind.COMMON, "un rastrello")
	assert_eq(Ownership.kind(ItemDefinition.find(&"chiave_inglese")), Ownership.Kind.COMMON, "una chiave inglese è un attrezzo")
	assert_eq(Ownership.kind(ItemDefinition.find(&"accetta")), Ownership.Kind.COMMON, "un'accetta")
	for path in DirAccess.get_files_at("res://data/items"):
		if path.begins_with("chiave_") and path.ends_with(".tres") and path != "chiave_inglese.tres":
			assert_eq(Ownership.kind(load("res://data/items/" + path)), Ownership.Kind.UNIQUE, path)
		if path.begins_with("munizioni") and path.ends_with(".tres"):
			assert_eq(Ownership.kind(load("res://data/items/" + path)), Ownership.Kind.ANONYMOUS, path)


func test_everyone_recognises_a_unique_thing_and_nobody_an_anonymous_one() -> void:
	var giulia := _mind("giulia")
	var ernesto := _mind("ernesto")
	assert_true(Ownership.recognises(giulia, _item(&"foto_nonno", &"ernesto")))
	assert_true(Ownership.recognises(ernesto, _item(&"foto_nonno", &"ernesto")))
	assert_false(Ownership.recognises(giulia, _item(&"mela", &"ernesto")))
	assert_false(Ownership.recognises(ernesto, _item(&"mela", &"ernesto")), "nemmeno il padrone")
	assert_false(Ownership.recognises(giulia, _item(&"mela", &"")), "roba di nessuno")


func test_who_knows_of_the_theft_puts_two_and_two_together() -> void:
	var ernesto := _mind("ernesto")
	var apple := _item(&"mela", &"ernesto")
	var gone := Memory.new()
	gone.subject = &"qualcuno"
	gone.verb = &"missing_item"
	gone.object = &"mela"
	ernesto.memory.add(gone)
	assert_true(Ownership.recognises(ernesto, apple), "gli sono sparite delle mele")
	assert_false(Ownership.recognises(ernesto, _item(&"legna", &"ernesto")), "ma non la legna")


func test_attachment_comes_from_what_the_owner_does() -> void:
	var ernesto := _mind("ernesto")
	var giulia := _mind("giulia")
	var axe := ItemDefinition.find(&"accetta")
	var rake := ItemDefinition.find(&"rastrello")
	assert_true(Ownership.uses(ernesto, &"accetta"), "Ernesto spacca la legna")
	assert_almost(Ownership.attachment(ernesto, axe), Ownership.USES_IT)
	assert_false(Ownership.uses(giulia, &"rastrello"), "Giulia non rastrella")
	assert_almost(Ownership.attachment(giulia, rake), Ownership.BARELY_KNOWS)
	giulia.attachments[&"rastrello"] = 1.0
	assert_almost(Ownership.attachment(giulia, rake), 1.0, 0.001, "scritto a mano vince")


func test_owner_recognises_most_of_what_he_uses_and_little_of_the_rest() -> void:
	var ernesto := _mind("ernesto")
	var giulia := _mind("giulia")
	var his := 0
	var hers := 0
	for i in 100:
		var axe := _item(&"accetta", &"ernesto")
		if Ownership.recognises(ernesto, axe):
			his += 1
		assert_eq(Ownership.owner_knows(ernesto, axe), Ownership.owner_knows(ernesto, axe), "sempre uguale per lo stesso oggetto")
		if Ownership.recognises(giulia, _item(&"rastrello", &"giulia")):
			hers += 1
	assert_true(his >= 85, "Ernesto la sua accetta la riconosce: %d su 100" % his)
	assert_true(hers <= 45, "Giulia il suo rastrello quasi mai: %d su 100" % hers)


func test_others_recognise_a_common_thing_only_if_they_know_the_owner_well() -> void:
	var giulia := _mind("giulia")
	giulia.relationship_with(&"ernesto").affection = -30.0
	var seen := 0
	for i in 60:
		if Ownership.recognises(giulia, _item(&"accetta", &"ernesto")):
			seen += 1
	assert_eq(seen, 0, "non lo conosce abbastanza")
	giulia.relationship_with(&"ernesto").affection = 80.0
	for i in 60:
		if Ownership.recognises(giulia, _item(&"accetta", &"ernesto")):
			seen += 1
	assert_true(seen >= 15 and seen <= 45, "da amica, una volta su due: %d su 60" % seen)


func test_owner_notices_missing_things_by_kind() -> void:
	var giulia := _mind("giulia")
	var noticed := 0
	for i in 100:
		var rake := _item(&"rastrello", &"giulia")
		HomeTheft.record(giulia, rake, 10.0)
		noticed += HomeTheft.newly_noticed(giulia, 20.0, true, {}).size()
	assert_true(noticed <= 45, "un rastrello che non sapeva di avere: %d su 100" % noticed)
	var photo := _item(&"foto_nonno", &"giulia")
	HomeTheft.record(giulia, photo, 10.0)
	assert_eq(HomeTheft.newly_noticed(giulia, 20.0, true, {}).size(), 1, "una foto sempre")
	assert_true(giulia.stolen_items.is_empty(), "e non ci ripensa")
