extends TestCase
## Nessun edificio o arredo del paese galleggia sopra il terreno: per ogni nodo in
## Navigazione/Case e Navigazione/Arredo si prendono gli angoli in basso dei suoi
## modelli e si confrontano con la quota del terreno (data/terreno/valle.json, la stessa
## griglia del modello del terreno). Affondare un po' va bene (case nel pendio),
## restare sospesi no. Se fallisce: un pianoro in FLATS di tools/modelli/terreno.py
## o la quota in tools/modelli/genera_paese.py.

const SCENE := "res://world/paese.tscn"
## Quanto un angolo può stare sopra il terreno (metri): la griglia è di 4 m e il
## terreno vero è fatto di triangoli, quindi un po' di margine serve.
const MAX_GAP := 0.35
## Alberi: la chioma è più larga del tronco, si guarda solo il punto del tronco.
const CENTER_ONLY_PREFIXES: Array[String] = ["Albero", "Tiglio", "Lampione"]


func test_nothing_floats_above_the_terrain() -> void:
	var terrain := TerrainZones.load_from("res://data/terreno/valle.json")
	var placed := _placed_models()
	assert_true(placed.size() > 20, "trovati gli edifici e l'arredo di %s" % SCENE)
	var problems: PackedStringArray = []
	for entry: Dictionary in placed:
		var model: Node3D = (load(entry.path) as PackedScene).instantiate()
		for p: Vector3 in _base_points(model, entry.name, entry.xf):
			var gap := p.y - terrain.altitude_at(p)
			if gap > MAX_GAP:
				problems.append("%s sospeso di %.2f m in (%.1f, %.1f)" % [entry.name, gap, p.x, p.z])
				break
		model.free()
	assert_true(problems.is_empty(), "\n".join(problems))


## Legge la scena come testo (caricarla compilerebbe script che vogliono gli autoload):
## nome, modello e posizione di ogni figlio diretto di Navigazione/Case e Navigazione/Arredo.
func _placed_models() -> Array[Dictionary]:
	var text := FileAccess.get_file_as_string(SCENE)
	var ext := {}
	var re_ext := RegEx.create_from_string('\\[ext_resource type="PackedScene" path="([^"]+)" id="([^"]+)"\\]')
	for m in re_ext.search_all(text):
		ext[m.get_string(2)] = m.get_string(1)
	var out: Array[Dictionary] = []
	var re_node := RegEx.create_from_string('\\[node name="([^"]+)" parent="Navigazione/(?:Case|Arredo)" instance=ExtResource\\("([^"]+)"\\)\\]\\ntransform = Transform3D\\(([^)]+)\\)')
	for m in re_node.search_all(text):
		var v := m.get_string(3).split_floats(",")
		var xf := Transform3D(Vector3(v[0], v[3], v[6]), Vector3(v[1], v[4], v[7]), Vector3(v[2], v[5], v[8]), Vector3(v[9], v[10], v[11]))
		out.append({"name": m.get_string(1), "path": ext[m.get_string(2)], "xf": xf})
	return out


## Angoli in basso dei modelli del nodo (in coordinate del paese).
func _base_points(node: Node3D, node_name: String, xf: Transform3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for prefix in CENTER_ONLY_PREFIXES:
		if node_name.begins_with(prefix):
			out.append(xf.origin)
			return out
	var box := AABB()
	var first := true
	for mi in _meshes(node):
		var local := _relative_xf(mi, node) * mi.mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	if first:
		return out
	var y := box.position.y
	for cx: float in [box.position.x, box.end.x]:
		for cz: float in [box.position.z, box.end.z]:
			out.append(xf * Vector3(cx, y, cz))
	return out


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in node.get_children():
		var mi := child as MeshInstance3D
		if mi != null and mi.mesh != null and mi.visible:
			out.append(mi)
		if not (child is Label3D):
			out.append_array(_meshes(child))
	return out


func _relative_xf(node: Node3D, ancestor: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != ancestor and n != null:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf
