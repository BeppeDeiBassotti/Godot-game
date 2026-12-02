extends TestCase
## Nessuna scena ha due nodi con lo stesso nome sotto lo stesso genitore.
## Godot li rinomina da solo all'apertura e mostra "Il nome di un nodo in arrivo si scontra
## con ..." nell'editor: è successo con le credenze doppie degli edifici della 0.7.
## Il test legge il testo delle scene, così trova i doppioni anche in headless.

const DIRS: Array[String] = ["res://world", "res://actors", "res://ui", "res://tools"]


func test_no_duplicate_node_names_in_scenes() -> void:
	var scenes: Array[String] = []
	for dir in DIRS:
		_collect_scenes(dir, scenes)
	assert_true(scenes.has("res://world/paese.tscn"), "trovata la scena del paese")
	for path in scenes:
		for dup in _duplicates(FileAccess.get_file_as_string(path)):
			assert_true(false, "%s: nodo doppio %s" % [path, dup])


func test_container_ids_are_unique_in_the_village() -> void:
	var text := FileAccess.get_file_as_string("res://world/paese.tscn")
	var seen: Dictionary = {}
	for line in text.split("\n"):
		if not line.begins_with("container_id = "):
			continue
		assert_false(seen.has(line), "contenitore doppio: %s" % line)
		seen[line] = true
	assert_true(seen.size() > 10, "il paese ha i suoi contenitori")


func test_detects_a_duplicate() -> void:
	var text := '[node name="A" type="Node3D"]\n\n[node name="b" parent="."]\n\n[node name="b" parent="."]\n'
	assert_eq(_duplicates(text), ["./b"] as Array[String])


## Le chiavi "genitore/nome" che compaiono più di una volta nel testo di una scena.
func _duplicates(text: String) -> Array[String]:
	var seen: Dictionary = {}
	var out: Array[String] = []
	for line in text.split("\n"):
		if not line.begins_with("[node "):
			continue
		var name := _attr(line, "name")
		var parent := _attr(line, "parent")
		if parent.is_empty():
			continue  # la radice
		var key := parent + "/" + name
		if seen.has(key):
			out.append(key)
		seen[key] = true
	return out


func _attr(line: String, attr: String) -> String:
	var start := line.find(' %s="' % attr)
	if start < 0:
		return ""
	start += attr.length() + 3
	return line.substr(start, line.find('"', start) - start)


func _collect_scenes(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".tscn"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		_collect_scenes(dir + "/" + sub, out)
