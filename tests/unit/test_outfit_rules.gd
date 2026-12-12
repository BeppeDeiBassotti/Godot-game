extends TestCase
## Cambio d'abito: pigiama per dormire e la sera in casa, lavoro per legna e orto,
## grembiule solo per intagliare, e la scheda che non ha l'abito resta com'è.


func test_rules() -> void:
	assert_eq(OutfitRules.look_for(&"dormire", 3.0, true), &"pigiama")
	assert_eq(OutfitRules.look_for(&"", 23.0, true), &"pigiama")
	assert_eq(OutfitRules.look_for(&"", 23.0, false), &"")
	assert_eq(OutfitRules.look_for(&"intagliare", 15.0, true), &"lavoro_grembiule")
	assert_eq(OutfitRules.look_for(&"spaccare_legna", 15.0, true), &"lavoro")
	assert_eq(OutfitRules.look_for(&"zappare", 10.0, false), &"lavoro")
	assert_eq(OutfitRules.look_for(&"", 12.0, true), &"")


func test_ernesto_has_three_looks() -> void:
	var d: NpcDefinition = load("res://data/npcs/ernesto.tres")
	for l: StringName in [&"lavoro", &"lavoro_grembiule", &"pigiama"]:
		assert_true(d.looks.has(l), "Ernesto ha l'abito %s" % l)
		for g in d.with_look(l).outfit:
			assert_true(CharacterOutfit.GARMENTS.has(g), "capo noto: %s" % g)
	assert_eq(OutfitRules.look_for_def(d, &"zappare", 10.0, false), &"lavoro")
	assert_true(d.with_look(&"lavoro").outfit.has(&"stivali"))
	assert_true(d.outfit.has(&"gilet_v"), "la scheda condivisa non cambia")


func test_def_without_looks_keeps_its_look() -> void:
	var d: NpcDefinition = load("res://data/npcs/rosa.tres")
	assert_eq(OutfitRules.look_for_def(d, &"zappare", 10.0, false), &"")
	assert_true(d.with_look(&"lavoro") == d)
