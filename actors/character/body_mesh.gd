class_name BodyMesh
extends RefCounted
## Solidi a facce piene per il corpo dei personaggi: una serie di sezioni (ottagoni
## ricavati da un rettangolo con gli spigoli smussati) unite tra loro. Così un braccio si
## assottiglia verso il polso, il busto ha petto e vita, una scarpa ha tacco e punta.
## Lo usano tools/build_character_model.gd (il corpo), CharacterOutfit (capelli, cappelli,
## capi) e CharacterFace (barba). Le normali sono piatte: lo stile è low-poly (docs/STILE.md).
##
## Si raccolgono triangoli in un Array di Vector3 (tre per triangolo, girati verso
## fuori) e alla fine `to_mesh()` li trasforma in una ArrayMesh.

## Quanto si smussano gli spigoli delle sezioni (frazione del lato più corto).
const BEVEL := 0.28


## Gli 8 punti di un rettangolo w × d con gli spigoli smussati.
static func ring(w: float, d: float, bevel: float) -> Array[Vector2]:
	var hw := w * 0.5
	var hd := d * 0.5
	var c := minf(w, d) * bevel
	return [Vector2(hw - c, -hd), Vector2(hw, -hd + c), Vector2(hw, hd - c), Vector2(hw - c, hd),
		Vector2(-hw + c, hd), Vector2(-hw, hd - c), Vector2(-hw, -hd + c), Vector2(-hw + c, -hd)]


## Aggiunge un triangolo girato verso `outward`.
static func tri(tris: Array, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot(outward) < 0.0:
		tris.append_array([a, c, b])
	else:
		tris.append_array([a, b, c])


## Unisce anelli di punti (stesso numero di punti) e chiude i due capi.
static func skin(tris: Array, rings: Array, centers: Array[Vector3]) -> void:
	for i in rings.size() - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var mid := (centers[i] + centers[i + 1]) * 0.5
		var n := r0.size()
		for k in n:
			var a: Vector3 = r0[k]
			var b: Vector3 = r0[(k + 1) % n]
			var c: Vector3 = r1[k]
			var d: Vector3 = r1[(k + 1) % n]
			var out := (a + b + c + d) * 0.25 - mid
			tri(tris, a, b, d, out)
			tri(tris, a, d, c, out)
	var first: Array = rings[0]
	var last: Array = rings[rings.size() - 1]
	var c0 := centers[0]
	var c1 := centers[centers.size() - 1]
	var dir_first := c0 - centers[1]
	var dir_last := c1 - centers[centers.size() - 2]
	for k in first.size():
		tri(tris, c0, first[k], first[(k + 1) % first.size()], dir_first)
		tri(tris, c1, last[k], last[(k + 1) % last.size()], dir_last)


## Solido lungo l'asse Y. Ogni sezione: [y, larghezza (x), profondità (z), spostamento z,
## spostamento x]. Il davanti del personaggio è -Z.
static func loft_y(tris: Array, sections: Array, bevel := BEVEL) -> void:
	var rings: Array = []
	var centers: Array[Vector3] = []
	for s: Array in sections:
		var c := Vector3(s[4] if s.size() > 4 else 0.0, s[0], s[3] if s.size() > 3 else 0.0)
		var r: Array[Vector3] = []
		for p: Vector2 in ring(s[1], s[2], bevel):
			r.append(c + Vector3(p.x, 0.0, p.y))
		rings.append(r)
		centers.append(c)
	skin(tris, rings, centers)


## Solido lungo l'asse Z (scarpe, visiere). Ogni sezione: [z, larghezza (x), altezza (y),
## spostamento y].
static func loft_z(tris: Array, sections: Array, bevel := BEVEL) -> void:
	var rings: Array = []
	var centers: Array[Vector3] = []
	for s: Array in sections:
		var c := Vector3(0.0, s[3] if s.size() > 3 else 0.0, s[0])
		var r: Array[Vector3] = []
		for p: Vector2 in ring(s[1], s[2], bevel):
			r.append(c + Vector3(p.x, p.y, 0.0))
		rings.append(r)
		centers.append(c)
	skin(tris, rings, centers)


## Solido tra due punti qualsiasi (pollice, orecchie, codino): sezioni
## [t da 0 a 1, larghezza, profondità, spostamento z facoltativo].
static func loft_between(tris: Array, from: Vector3, to: Vector3, sections: Array, bevel := BEVEL) -> void:
	var axis := (to - from).normalized()
	var ref := Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var side := axis.cross(ref).normalized()
	var up := side.cross(axis).normalized()
	var rings: Array = []
	var centers: Array[Vector3] = []
	for s: Array in sections:
		var c := from.lerp(to, s[0])
		if s.size() > 3:
			c.z += s[3]
		var r: Array[Vector3] = []
		for p: Vector2 in ring(s[1], s[2], bevel):
			r.append(c + side * p.x + up * p.y)
		rings.append(r)
		centers.append(c)
	skin(tris, rings, centers)


## Striscia continua lungo un percorso di punti (bretelle, cinghie): un solo solido con
## sezione w × d che segue la curva senza giunture. La larghezza resta lungo X.
static func sweep(tris: Array, points: Array[Vector3], w: float, d: float, bevel := BEVEL) -> void:
	var rings: Array = []
	var centers: Array[Vector3] = []
	for i in points.size():
		var t := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := Vector3.RIGHT - t * Vector3.RIGHT.dot(t)
		side = side.normalized()
		var nrm := t.cross(side).normalized()
		var r: Array[Vector3] = []
		for p: Vector2 in ring(w, d, bevel):
			r.append(points[i] + side * p.x + nrm * p.y)
		rings.append(r)
		centers.append(points[i])
	skin(tris, rings, centers)


## Un parallelepipedo smussato centrato in `pos` (per i pezzi piccoli).
static func block(tris: Array, size: Vector3, pos: Vector3, bevel := BEVEL) -> void:
	loft_y(tris, [[pos.y - size.y * 0.5, size.x, size.z, pos.z, pos.x], [pos.y + size.y * 0.5, size.x, size.z, pos.z, pos.x]], bevel)


## Trasforma i triangoli raccolti in una mesh con le normali piatte.
static func to_mesh(tris: Array, material: Material = null) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		var n := (b - a).cross(c - a).normalized()
		# in Godot il davanti di un triangolo è in senso orario visto da fuori
		for v: Vector3 in [a, c, b]:
			st.set_normal(n)
			st.add_vertex(v)
	var mesh := st.commit()
	if material != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, material)
	return mesh
