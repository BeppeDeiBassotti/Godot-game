class_name TerrainZones
extends RefCounted
## Zone della valle: quota, torrente, pascoli e alberi vicini a un punto.
## I dati vengono da data/terreno/valle.json (generato da tools/modelli/valle.py), gli stessi
## usati per costruire il terreno e piantare gli alberi: quello che dice questa classe è
## quello che si vede nel gioco. Logica pura: si può usare dai test e da sim/.
##
## Quote: altitude_at() è in metri di gioco sopra la piazza (piazza = 0);
## altitude_slm() la converte in metri sul livello del mare (paese a 800 m, 1 m di gioco = 4 m).

const DEFAULT_PATH := "res://data/terreno/valle.json"
const SLM_BASE := 800.0
const SLM_SCALE := 4.0
## Lato delle celle della griglia che indicizza gli alberi (metri).
const TREE_CELL := 16.0

var size := 1000.0
var cell := 8.0
var n := 0
var heights := PackedFloat32Array()
## Punti del torrente: Vector3(x, quota dell'acqua, z).
var river: Array[Vector3] = []
var river_half_width := 2.5
## Pascoli concimati: Vector3(x, z, raggio).
var pastures: Array[Vector3] = []
var village_radius := 34.0
## [nome, quota massima] delle fasce, dalla più bassa.
var bands: Array = []
## Specie di ogni modello d'albero (&"faggio", &"abete_rosso", ...).
var species: Array[StringName] = []
## Alberi: posizione e indice della specie.
var tree_positions := PackedVector3Array()
var tree_kinds := PackedInt32Array()
var _tree_grid: Dictionary = {}

static var _shared: TerrainZones


## Istanza condivisa, caricata la prima volta che serve.
static func shared() -> TerrainZones:
	if _shared == null:
		_shared = TerrainZones.load_from(DEFAULT_PATH)
	return _shared


static func load_from(path: String) -> TerrainZones:
	var z := TerrainZones.new()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		z.setup(data)
	else:
		push_error("TerrainZones: non riesco a leggere %s" % path)
	return z


## Riempie i campi da un Dictionary con lo stesso formato del JSON (utile anche nei test).
func setup(data: Dictionary) -> void:
	size = float(data.get("size", 1000.0))
	cell = float(data.get("cell", 8.0))
	n = int(data.get("n", 0))
	heights = PackedFloat32Array(data.get("heights", []))
	river.clear()
	for p: Array in data.get("river", []):
		river.append(Vector3(p[0], p[1], p[2]))
	river_half_width = float(data.get("river_half_width", 2.5))
	pastures.clear()
	for p: Array in data.get("pastures", []):
		pastures.append(Vector3(p[0], p[1], p[2]))
	village_radius = float(data.get("village_radius", 34.0))
	bands = data.get("bands", [])
	species.clear()
	for s: Variant in data.get("species", []):
		species.append(StringName(s))
	tree_positions = PackedVector3Array()
	tree_kinds = PackedInt32Array()
	_tree_grid.clear()
	for t: Array in data.get("trees", []):
		var i := tree_positions.size()
		var pos := Vector3(t[0], t[1], t[2])
		tree_positions.append(pos)
		tree_kinds.append(int(t[3]))
		var key := _grid_key(pos)
		if not _tree_grid.has(key):
			_tree_grid[key] = PackedInt32Array()
		_tree_grid[key].append(i)


## Quota del terreno (metri di gioco sopra la piazza), interpolata sulla griglia.
func altitude_at(pos: Vector3) -> float:
	if n < 2:
		return 0.0
	var fx := clampf((pos.x + size / 2.0) / cell, 0.0, n - 1.001)
	var fz := clampf((pos.z + size / 2.0) / cell, 0.0, n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var h00 := heights[i * n + j]
	var h10 := heights[(i + 1) * n + j]
	var h01 := heights[i * n + j + 1]
	var h11 := heights[(i + 1) * n + j + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


## Quota in metri sul livello del mare.
func altitude_slm(pos: Vector3) -> float:
	return SLM_BASE + SLM_SCALE * altitude_at(pos)


## Distanza orizzontale (metri) dalla riva più vicina del torrente (0 = in acqua).
func distance_to_river(pos: Vector3) -> float:
	var best := INF
	var p := Vector2(pos.x, pos.z)
	for k in range(river.size() - 1):
		var a := Vector2(river[k].x, river[k].z)
		var b := Vector2(river[k + 1].x, river[k + 1].z)
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
		best = minf(best, d)
	return maxf(0.0, best - river_half_width)


func is_pasture(pos: Vector3) -> bool:
	for p in pastures:
		if Vector2(pos.x - p.x, pos.z - p.y).length() < p.z:
			return true
	return false


## Zona del punto: &"torrente", &"pascolo", &"paese", &"bassa", &"media", &"alta" o &"alpeggio".
func zone_at(pos: Vector3) -> StringName:
	var alt := altitude_at(pos)
	if distance_to_river(pos) < 12.0 - river_half_width and alt < 60.0:
		return &"torrente"
	if is_pasture(pos):
		return &"pascolo"
	if Vector2(pos.x, pos.z).length() < village_radius:
		return &"paese"
	for b: Array in bands:
		if alt < float(b[1]):
			return StringName(b[0])
	return &"alpeggio"


## Alberi entro `radius` metri: Array di {"species": StringName, "position": Vector3}, dal più vicino.
func trees_near(pos: Vector3, radius: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var r := int(ceil(radius / TREE_CELL))
	var center := _grid_key(pos)
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var key := center + Vector2i(dx, dz)
			if not _tree_grid.has(key):
				continue
			for i: int in _tree_grid[key]:
				var tp := tree_positions[i]
				var d := Vector2(tp.x - pos.x, tp.z - pos.z).length()
				if d <= radius:
					result.append({"species": species[tree_kinds[i]], "position": tp, "distance": d})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	return result


## Quante piante di ogni specie ci sono entro `radius`: {&"faggio": 3, ...}.
func species_near(pos: Vector3, radius: float) -> Dictionary:
	var counts := {}
	for t in trees_near(pos, radius):
		counts[t.species] = counts.get(t.species, 0) + 1
	return counts


func _grid_key(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / TREE_CELL), floori(pos.z / TREE_CELL))
