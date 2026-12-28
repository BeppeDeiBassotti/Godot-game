extends TestCase
## Strade e sentieri seguono il terreno: lungo ogni striscia (data/terreno/valle.json,
## "strips") si prendono punti al centro e vicino ai due bordi e si confronta la cima
## della striscia con il terreno vero (i triangoli di terreno.glb). Il terreno non deve
## mai spuntare sopra la strada (compenetrazione) e i fianchi devono arrivare fino a
## terra (niente bordi sospesi nel vuoto; sopra un tornante più basso fanno da muretto).
## Se fallisce: CORRIDOR_FLAT, ROAD_LIFT, PATH_LIFT, SKIRT in tools/modelli/terreno.py.

const TERRAIN := "res://assets/modelli/paesaggio/terreno.glb"
const VALLEY := "res://data/terreno/valle.json"
## Il terreno può arrivare al massimo fin qui sotto la cima della striscia.
const MIN_CLEARANCE := 0.02
const BUCKET := 4.0

var _tris: PackedVector3Array
var _grid := {}


func test_strips_follow_the_terrain() -> void:
	_load_terrain()
	assert_true(_tris.size() > 30000, "letti i triangoli del terreno")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VALLEY))
	var strips: Array = data.get("strips", [])
	assert_true(strips.size() >= 5, "strade e sentieri esportati in valle.json")
	var buried := 0
	var floating := 0
	var checked := 0
	var examples: PackedStringArray = []
	for strip: Array in strips:
		var pts: Array = strip[0]
		var half: float = strip[1]
		for k in pts.size() - 1:
			var a := Vector3(pts[k][0], pts[k][1], pts[k][2])
			var b := Vector3(pts[k + 1][0], pts[k + 1][1], pts[k + 1][2])
			var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
			if along.length() < 0.01:
				continue
			var side := Vector3(-along.z, 0.0, along.x).normalized()
			for t: float in [0.25, 0.75]:
				var c := a.lerp(b, t)
				# un po' dentro i bordi: agli angoli la sezione è sulla bisettrice
				for s: float in [-0.85, 0.0, 0.85]:
					var p := c + side * half * s
					var ground := _terrain_y(p.x, p.z)
					if is_nan(ground):
						continue
					checked += 1
					if ground > p.y - MIN_CLEARANCE:
						buried += 1
						if examples.size() < 5:
							examples.append("terreno sopra la striscia di %.2f m in (%.1f, %.1f)" % [ground - p.y, p.x, p.z])
				# i fianchi: sotto il bordo il terreno deve stare più in alto del fondo del fianco
				for s: float in [-1.0, 1.0]:
					var e := c + side * half * s
					var ground := _terrain_y(e.x, e.z)
					var col := 3 if s < 0.0 else 4
					var bottom := lerpf(pts[k][col], pts[k + 1][col], t)
					if not is_nan(ground) and ground < bottom:
						floating += 1
						if examples.size() < 5:
							examples.append("fianco sospeso di %.2f m in (%.1f, %.1f)" % [bottom - ground, e.x, e.z])
	assert_true(checked > 2000, "controllati abbastanza punti (%d)" % checked)
	assert_eq(buried, 0, "punti dove il terreno buca la strada. " + "; ".join(examples))
	assert_eq(floating, 0, "punti dove il fianco non arriva a terra. " + "; ".join(examples))


func _load_terrain() -> void:
	var scene: Node = (load(TERRAIN) as PackedScene).instantiate()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if String(mi.name).begins_with("Terreno"):
			_tris.append_array(mi.mesh.get_faces())
	scene.free()
	for i in range(0, _tris.size(), 3):
		var a := _tris[i]
		var b := _tris[i + 1]
		var c := _tris[i + 2]
		var x0 := int(floorf(minf(a.x, minf(b.x, c.x)) / BUCKET))
		var x1 := int(floorf(maxf(a.x, maxf(b.x, c.x)) / BUCKET))
		var z0 := int(floorf(minf(a.z, minf(b.z, c.z)) / BUCKET))
		var z1 := int(floorf(maxf(a.z, maxf(b.z, c.z)) / BUCKET))
		for gx in range(x0, x1 + 1):
			for gz in range(z0, z1 + 1):
				var key := Vector2i(gx, gz)
				if not _grid.has(key):
					_grid[key] = PackedInt32Array()
				_grid[key].append(i)


## Quota del terreno vero in (x, z): il triangolo che contiene il punto.
func _terrain_y(x: float, z: float) -> float:
	var key := Vector2i(int(floorf(x / BUCKET)), int(floorf(z / BUCKET)))
	for i: int in _grid.get(key, PackedInt32Array()):
		var a := _tris[i]
		var b := _tris[i + 1]
		var c := _tris[i + 2]
		var det := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(det) < 1e-9:
			continue
		var l1 := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / det
		var l2 := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / det
		var l3 := 1.0 - l1 - l2
		if l1 >= -1e-5 and l2 >= -1e-5 and l3 >= -1e-5:
			return l1 * a.y + l2 * b.y + l3 * c.y
	return NAN
