extends TestCase
## Il suolo sfaccettato attorno al paese (tools/modelli/suolo.py): nessuna fessura dove una
## maglia fine incontra quella più larga, e niente di appoggiato resta sospeso o sepolto.
## Se fallisce dopo aver spostato case o arredo: rigenera il terreno con
## terreno_glb() in tools/modelli/genera_paesaggio.py, che spegne le gobbe sotto le cose.

const TERRAIN := "res://assets/modelli/paesaggio/terreno.glb"
const VILLAGE := "res://world/paese.tscn"
## Dove cambia la grandezza delle facce (NEAR e FAR in suolo.py), in metri dal centro.
const EDGES: Array[float] = [72.0, 120.0]
const NEAR := 72.0
const BUCKET := 4.0
## Di quanto la quota può saltare in STEP metri, oltre alla pendenza lì attorno.
const STEP := 0.02
const MAX_JUMP := 0.06
const RESTS := 0.12

static var _tris: PackedVector3Array
static var _grid := {}


func test_no_gaps_between_fine_and_wide_ground() -> void:
	_load_terrain()
	var holes := 0
	var jumps := 0
	var where := ""
	for edge in EDGES:
		for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var along := side.orthogonal()
			var t := -edge
			while t <= edge:
				var ys: Array[float] = []
				for k in range(-60, 61):
					var p := side * (edge + k * STEP) + along * t
					ys.append(_terrain_y(p.x, p.y))
					if is_nan(ys[-1]):  # sul filo tra due facce il raggio può sfuggire: un pelo più in là
						ys[-1] = _terrain_y(p.x + 0.004, p.y + 0.003)
					if is_nan(ys[-1]):
						holes += 1
						where = str(p)
				# uno scalino: un passo solo che sale molto più di quello prima e di quello dopo
				for k in range(2, ys.size() - 1):
					var around := maxf(absf(ys[k - 1] - ys[k - 2]), absf(ys[k + 1] - ys[k]))
					if absf(ys[k] - ys[k - 1]) > around + MAX_JUMP:
						jumps += 1
						where = str(side * edge + along * t)
				t += 3.7
	assert_eq(holes, 0, "punti senza terreno sotto, per esempio in " + where)
	assert_eq(jumps, 0, "scalini tra una maglia e l'altra, per esempio in " + where)


func test_things_rest_on_the_ground() -> void:
	_load_terrain()
	var wrong: PackedStringArray = []
	var checked := 0
	# la scena si legge come testo: caricarla vuole gli autoload, che nei test non ci sono
	var node := RegEx.create_from_string("(?m)^\\[node name=\"([^\"]+)\"[^\\n]*parent=\"Navigazione/(?:Arredo|Case)\"[^\\n]*\\]\\n(?:[a-z_]+ = [^\\n]*\\n)*?transform = Transform3D\\(([^)]+)\\)")
	for found in node.search_all(FileAccess.get_file_as_string(VILLAGE)):
		var v := found.get_string(2).split_floats(",")
		var at := Vector3(v[9], v[10], v[11])
		var y := _terrain_y(at.x, at.z)
		if maxf(absf(at.x), absf(at.z)) > NEAR or is_nan(y):
			continue
		checked += 1
		if absf(y - at.y) > RESTS:
			wrong.append("%s %.2f" % [found.get_string(1), at.y - y])
	assert_true(checked > 20, "guardate abbastanza cose (%d)" % checked)
	assert_eq(wrong.size(), 0, "cose sospese o sepolte: " + ", ".join(wrong))


func _load_terrain() -> void:
	if not _tris.is_empty():
		return
	var scene: Node = (load(TERRAIN) as PackedScene).instantiate()
	for node in scene.find_children("Terreno*", "MeshInstance3D", true, false):
		_tris.append_array((node as MeshInstance3D).mesh.get_faces())
	scene.free()
	for i in range(0, _tris.size(), 3):
		var box := AABB(_tris[i], Vector3.ZERO).expand(_tris[i + 1]).expand(_tris[i + 2])
		if maxf(absf(box.position.x), absf(box.position.z)) > 135.0:
			continue
		for gx in range(int(floorf(box.position.x / BUCKET)), int(floorf(box.end.x / BUCKET)) + 1):
			for gz in range(int(floorf(box.position.z / BUCKET)), int(floorf(box.end.z / BUCKET)) + 1):
				var key := Vector2i(gx, gz)
				if not _grid.has(key):
					_grid[key] = PackedInt32Array()
				_grid[key].append(i)


## Quota del terreno vero in (x, z), NAN se lì non c'è.
func _terrain_y(x: float, z: float) -> float:
	var from := Vector3(x, 500.0, z)
	for i: int in _grid.get(Vector2i(int(floorf(x / BUCKET)), int(floorf(z / BUCKET))), PackedInt32Array()):
		var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, _tris[i], _tris[i + 1], _tris[i + 2])
		if hit != null:
			return (hit as Vector3).y
	return NAN
