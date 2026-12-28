extends TestCase
## I modelli di armi e attrezzi: solidi veri, senza lastre staccate dal pezzo (regola
## dell'utente), e con la linea di mira delle armi da fuoco dove la mette il gioco.

const GUNS: Array[String] = ["pistola", "fucile", "ak47", "fucile_cecchino", "lanciamissili"]
const OTHERS: Array[String] = ["granata", "coltello", "accetta", "roncola", "randello", "piccone", "falcetto", "machete",
	"katana", "spada", "martello", "sega", "pala", "forcone", "chiave_inglese", "cacciavite"]
## Quanto può distare il bordo di una faccia dal pezzo a cui appartiene (m).
const TOUCH := 0.0003


## I vertici del modello, tre per triangolo.
func _triangles(id: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var root := (load("res://assets/modelli/oggetti/%s.glb" % id) as PackedScene).instantiate()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		out.append_array((node as MeshInstance3D).mesh.get_faces())
	root.free()
	return out


## Il punto a metà di ogni lato che non è condiviso con un'altra faccia.
func _open_edges(tris: PackedVector3Array) -> PackedVector3Array:
	var seen := {}
	for i in range(0, tris.size(), 3):
		for k in 3:
			var a := Vector3i((tris[i + k] * 20000.0).round())
			var b := Vector3i((tris[i + (k + 1) % 3] * 20000.0).round())
			var key := [a, b] if a < b else [b, a]
			if not seen.has(key):
				seen[key] = [0, (tris[i + k] + tris[i + (k + 1) % 3]) / 2.0]
			seen[key][0] += 1
	var out := PackedVector3Array()
	for key: Array in seen:
		if seen[key][0] == 1:
			out.append(seen[key][1])
	return out


## Quanti triangoli passano per `p`.
func _touching(p: Vector3, tris: PackedVector3Array) -> int:
	var n := 0
	for i in range(0, tris.size(), 3):
		var a := tris[i]
		var b := tris[i + 1]
		var c := tris[i + 2]
		if p.x < minf(a.x, minf(b.x, c.x)) - TOUCH or p.x > maxf(a.x, maxf(b.x, c.x)) + TOUCH \
				or p.y < minf(a.y, minf(b.y, c.y)) - TOUCH or p.y > maxf(a.y, maxf(b.y, c.y)) + TOUCH \
				or p.z < minf(a.z, minf(b.z, c.z)) - TOUCH or p.z > maxf(a.z, maxf(b.z, c.z)) + TOUCH:
			continue
		if _near_triangle(p, a, b, c):
			n += 1
	return n


func _near_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	for side: Array in [[a, b], [b, c], [c, a]]:
		if Geometry3D.get_closest_point_to_segment(p, side[0], side[1]).distance_to(p) <= TOUCH:
			return true
	var n := (b - a).cross(c - a).normalized()
	if n == Vector3.ZERO or absf(n.dot(p - a)) > TOUCH:
		return false
	return Geometry3D.ray_intersects_triangle(p + n * 0.01, -n, a, b, c) != null


func test_nessuna_lastra_staccata() -> void:
	for id: String in GUNS + OTHERS:
		var tris := _triangles(id)
		assert_true(tris.size() > 0, "%s: modello vuoto" % id)
		var loose := 0
		for p in _open_edges(tris):
			if _touching(p, tris) < 2:
				loose += 1
		assert_eq(loose, 0, "%s: facce staccate dal solido" % id)


func test_il_mirino_sta_sulla_linea_di_mira_e_niente_la_copre() -> void:
	for id: String in GUNS:
		var w := load("res://data/armi/%s.tres" % id) as WeaponData
		if w.iron_sight == Vector3.ZERO:
			continue
		var tris := _triangles(id)
		var tip := false
		for p in tris:
			tip = tip or (p.z < w.iron_sight.z - 0.1 and absf(p.x - w.iron_sight.x) < 0.002 and absf(p.y - w.iron_sight.y) < 0.0005)
		assert_true(tip, "%s: la punta del mirino non è sulla linea di mira" % id)
		# un pelo sopra la punta, dall'occhio in avanti, si vede il bersaglio
		var eye := w.iron_sight + Vector3(0.0, 0.0007, w.sight_relief)
		var free := true
		for i in range(0, tris.size(), 3):
			free = free and Geometry3D.ray_intersects_triangle(eye, Vector3.FORWARD, tris[i], tris[i + 1], tris[i + 2]) == null
		assert_true(free, "%s: qualcosa copre la linea di mira" % id)
