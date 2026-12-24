extends TestCase
## Cartelli e insegne: ogni scritta usa un carattere che esiste e sta dentro la sua tavola.

const SCENES := ["cartello_paese", "segnavia", "cartello_divieto"]


func test_every_lettering_has_its_font() -> void:
	for hand: StringName in Scritta.LETTERINGS:
		var path := Scritta.DIR + String(Scritta.LETTERINGS[hand]["font"])
		assert_true(ResourceLoader.exists(path), "manca il carattere %s" % path)


func test_sign_scenes_have_real_letters() -> void:
	for id: String in SCENES:
		var sign_node: Node = (load("res://world/cartelli/%s.tscn" % id) as PackedScene).instantiate()
		var count := 0
		for child in sign_node.get_children():
			assert_true(not child is Label3D, "%s: %s è un Label3D, serve una Scritta" % [id, child.name])
			var words := child as Scritta
			if words == null:
				continue
			count += 1
			assert_true(Scritta.LETTERINGS.has(words.lettering), "%s: carattere sconosciuto %s" % [id, words.lettering])
			assert_true(words.max_width > 0.0, "%s: %s può uscire dalla tavola" % [id, words.name])
		assert_true(count > 0, "%s è senza scritte" % id)
		sign_node.free()


func test_village_signs_are_not_flat_labels() -> void:
	var text := FileAccess.get_file_as_string("res://world/paese.tscn")
	assert_true(not text.contains('type="Label3D"'), "in paese.tscn le scritte sono Scritta, non Label3D")
