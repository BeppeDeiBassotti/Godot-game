extends TestCase
## Aspetto: Ernesto ha il barbone, gli altri non hanno barba (NpcDefinition.beard).


func test_ernesto_has_long_beard() -> void:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	assert_eq(def.beard, 2, "Ernesto ha il barbone")


func test_default_is_no_beard() -> void:
	for id: String in ["rosa", "giulia"]:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		assert_eq(def.beard, 0, "%s non ha la barba" % id)
