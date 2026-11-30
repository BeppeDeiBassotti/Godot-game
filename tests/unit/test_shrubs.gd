extends TestCase
## Arbusti del sottobosco (data/terreno/valle.json, "shrubs", da tools/modelli/valle.py):
## ce ne sono di ogni tipo, ogni tipo ha il suo modello, stanno appoggiati al terreno,
## fuori dal paese e mai sopra strade e sentieri.
## Se fallisce: place_shrubs() in tools/modelli/valle.py (poi rilancialo).

const VALLEY := "res://data/terreno/valle.json"
const MODELS := "res://assets/modelli/paesaggio/arbusto_%s.glb"


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(VALLEY))


func test_every_kind_has_a_model_and_some_plants() -> void:
	var data := _data()
	var kinds: Array = data.get("shrub_kinds", [])
	assert_true(kinds.size() >= 5, "almeno cinque tipi di arbusti")
	var counts := {}
	for s: Array in data.get("shrubs", []):
		counts[int(s[3])] = counts.get(int(s[3]), 0) + 1
	for i in kinds.size():
		assert_true(ResourceLoader.exists(MODELS % kinds[i]), "modello di %s" % kinds[i])
		assert_true(counts.get(i, 0) > 50, "%s piantato almeno 50 volte" % kinds[i])


func test_shrubs_sit_on_the_ground_outside_the_village() -> void:
	var data := _data()
	var zones := TerrainZones.load_from(VALLEY)
	var radius: float = data["village_radius"]
	var shrubs: Array = data.get("shrubs", [])
	assert_true(shrubs.size() > 3000, "il sottobosco è fitto")
	var bad := 0
	for s: Array in shrubs:
		var pos := Vector3(s[0], s[1], s[2])
		if Vector2(pos.x, pos.z).length() < radius:
			bad += 1
		# la griglia delle quote è di 4 m e sulle scarpate dei pianori l'interpolazione
		# sbaglia di qualche metro; nel gioco world/sottobosco.gd appoggia ogni arbusto
		# sul terreno vero con un raggio entro SNAP metri da questa quota
		if absf(zones.altitude_at(pos) - pos.y) > Sottobosco.SNAP:
			bad += 1
	assert_eq(bad, 0, "arbusti nel paese o staccati dal terreno")


func test_no_shrub_on_roads_or_paths() -> void:
	var data := _data()
	var on_strip := 0
	# griglia di 8 m con i tratti di strada e sentiero, per non confrontare tutto con tutto
	var grid := {}
	for strip: Array in data.get("strips", []):
		var pts: Array = strip[0]
		var half: float = strip[1]
		for k in pts.size() - 1:
			var a := Vector2(pts[k][0], pts[k][2])
			var b := Vector2(pts[k + 1][0], pts[k + 1][2])
			var key := Vector2i(floori((a.x + b.x) / 16.0), floori((a.y + b.y) / 16.0))
			if not grid.has(key):
				grid[key] = []
			grid[key].append([a, b, half])
	for s: Array in data.get("shrubs", []):
		var p := Vector2(s[0], s[2])
		var key := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for seg: Array in grid.get(key + Vector2i(dx, dz), []):
					var q := Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])
					if p.distance_to(q) < float(seg[2]):
						on_strip += 1
	assert_eq(on_strip, 0, "arbusti sopra strade o sentieri")
