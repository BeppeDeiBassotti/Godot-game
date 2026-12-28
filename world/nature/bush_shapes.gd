class_name BushShapes
extends RefCounted
## Gli arbusti nello stile cartoon di `NatureShapes`: rametti in vista alla base, una massa scura
## all'interno e sopra tante foglie grosse e piene (solidi chiusi, mai piani), chiare in cima e
## scure sotto. Ogni specie ha la sua sagoma, le sue foglie e i suoi fiori o frutti.
## `far` = stessa sagoma fatta solo di grumi, per quando si è lontani.

const BARK := Color(0.2, 0.14, 0.1)


## Arbusto di una specie ("nocciolo", "rovo"... senza "arbusto_"), alto circa `size` metri.
## Una specie sconosciuta dà il cespuglio basso e tondo dei prati.
static func bush(species: String, seed_value: int, size: float, far := false) -> ArrayMesh:
	var st := NatureShapes._begin(seed_value)
	match species:
		"nocciolo":
			_stems(st, size, 0.5, 5, far)
			_crown(st, _ring(size, 5, 0.36, 0.56, 0.34), size, Color(0.1, 0.25, 0.04), Color(0.45, 0.63, 0.13), 15, 0.27, 0.8, far)
		"sambuco":
			_stems(st, size, 0.45, 4, far)
			var lobes := _ring(size, 4, 0.36, 0.56, 0.36)
			_crown(st, lobes, size, Color(0.07, 0.22, 0.06), Color(0.3, 0.52, 0.14), 16, 0.27, 0.5, far)
			_on_top(st, lobes, 2, func(p: Vector3, n: Vector3) -> void: _umbel(st, p + n * size * 0.05, n, size * 0.115, Color(0.88, 0.85, 0.66)))
		"rododendro":
			var lobes := _ring(size, 4, 0.34, 0.4, 0.4)
			_crown(st, lobes, size, Color(0.04, 0.17, 0.07), Color(0.17, 0.4, 0.13), 18, 0.25, 0.42, far)
			_on_top(st, lobes, 3, func(p: Vector3, n: Vector3) -> void: _cluster(st, p + n * size * 0.03, n, size * 0.075, Color(0.93, 0.3, 0.52)))
		"rovo":
			var lobes := _ring(size, 5, 0.5, 0.3, 0.36)
			_crown(st, lobes, size, Color(0.06, 0.2, 0.05), Color(0.27, 0.47, 0.12), 15, 0.22, 0.62, far)
			if not far:
				_canes(st, size, 4)
				_on_top(st, lobes, 2, func(p: Vector3, n: Vector3) -> void: _cluster(st, p + n * size * 0.02, n, size * 0.05, Color(0.32, 0.04, 0.13)))
		"ginepro":
			_flames(st, size, 4 if far else 7, far)
		_:
			_crown(st, _ring(size, 4, 0.36, 0.34, 0.38), size, Color(0.08, 0.23, 0.04), Color(0.38, 0.58, 0.12), 24, 0.27, 0.62, far)
	return NatureShapes._commit_leafy(st, size)


## I grumi della chioma: uno in mezzo più alto e `around` attorno. Ognuno è [centro, raggio].
static func _ring(size: float, around: int, reach: float, height: float, radius: float) -> Array:
	var rng := NatureShapes._rng
	var lobes: Array = [[Vector3(0, size * (height + 0.14), 0), size * radius]]
	var turn := rng.randf() * TAU
	for k in around:
		var a := turn + TAU * k / around + rng.randf_range(-0.25, 0.25)
		var r := size * reach * rng.randf_range(0.85, 1.15)
		lobes.append([Vector3(cos(a) * r, size * height * (rng.randf_range(0.62, 0.78) if k % 2 == 0 else rng.randf_range(0.95, 1.12)), sin(a) * r), size * radius * rng.randf_range(0.68, 0.88)])
	return lobes


## La chioma: per ogni grumo la massa interna e, da vicino, `leaves` foglie che la coprono come
## tegole, dalla cima verso il basso. `leaf` = lunghezza della foglia, `wide` = quanto è larga.
static func _crown(st: SurfaceTool, lobes: Array, size: float, dark: Color, light: Color, leaves: int, leaf: float, wide: float, far: bool) -> void:
	var rng := NatureShapes._rng
	for lobe: Array in lobes:
		var c: Vector3 = lobe[0]
		var r: float = lobe[1]
		if far:
			NatureShapes._blob(st, c, Vector3(r, r * 0.86, r) * 1.12, dark, dark.lerp(light, 0.6), 0.0, size, 0.12)
			continue
		NatureShapes._blob(st, c, Vector3(r, r * 0.86, r) * 0.8, dark.darkened(0.25), dark.lerp(light, 0.3), 0.0, size, 0.08)
		var turn := rng.randf() * TAU
		for k in leaves:
			var y := lerpf(0.97, -0.45, (k + 0.5) / leaves)
			var a := turn + k * 2.39996
			var flat := sqrt(1.0 - y * y)
			var n := Vector3(cos(a) * flat, y, sin(a) * flat)
			var p := c + Vector3(n.x, n.y * 0.86, n.z) * r * 0.76
			if _buried(p, lobe, lobes) or p.y < size * 0.04:
				continue
			# la foglia scende lungo il grumo e in punta si stacca un po'
			var down := (Vector3.DOWN + Vector3(cos(a), 0, sin(a)) * 1.1).slide(n).normalized()
			down = down.rotated(n, rng.randf_range(-0.45, 0.45))
			var dir := (down + n * rng.randf_range(0.45, 0.85)).normalized()
			var t := clampf(p.y / size, 0.0, 1.0) * 0.55 + maxf(n.y, 0.0) * 0.45 + rng.randf_range(-0.1, 0.12)
			_leaf(st, p - dir * size * leaf * 0.25, dir, n, size * leaf * rng.randf_range(0.85, 1.15), wide, dark.lerp(light, clampf(t, 0.05, 1.0)))


## Il punto è dentro un altro grumo? (lì la foglia non si vedrebbe)
static func _buried(p: Vector3, own: Array, lobes: Array) -> bool:
	for other: Array in lobes:
		if other != own and p.distance_to(other[0]) < float(other[1]) * 0.8:
			return true
	return false


## Una foglia piena: rombo allungato con la costa in rilievo sopra e chiuso sotto.
static func _leaf(st: SurfaceTool, base: Vector3, dir: Vector3, up: Vector3, length: float, wide: float, col: Color) -> void:
	var side := dir.cross(up).normalized()
	var top := side.cross(dir).normalized()
	var tip := base + dir * length
	var mid := base + dir * length * 0.45
	var left := mid - side * length * wide * 0.5
	var right := mid + side * length * wide * 0.5
	var ridge := mid + top * length * 0.13
	var belly := mid - top * length * 0.05
	# le due metà hanno un tono diverso: la costa si legge anche in ombra
	var bright := col.lightened(0.07)
	var dim := col.darkened(0.1)
	_out_tri(st, base, right, ridge, top, bright)
	_out_tri(st, right, tip, ridge, top, bright)
	_out_tri(st, base, ridge, left, top, dim)
	_out_tri(st, left, ridge, tip, top, dim)
	var under := col.darkened(0.4)
	_out_tri(st, base, belly, right, -top, under)
	_out_tri(st, right, belly, tip, -top, under)
	_out_tri(st, base, left, belly, -top, under)
	_out_tri(st, left, tip, belly, -top, under)


## Un triangolo girato in modo da guardare verso `outward`.
static func _out_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).dot(outward) < 0.0:
		NatureShapes._tri(st, a, c, b, col)
	else:
		NatureShapes._tri(st, a, b, c, col)


## Rametti che partono insieme da terra e si aprono dentro la chioma.
static func _stems(st: SurfaceTool, size: float, up_to: float, count: int, far: bool) -> void:
	var rng := NatureShapes._rng
	for k in 1 if far else count:
		var a := TAU * k / count + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var top := d * size * (0.0 if far else 0.3) + Vector3(0, size * up_to, 0)
		NatureShapes._trunk(st, d * size * 0.05 - Vector3(0, 0.12, 0), top, size * (0.07 if far else 0.035), size * 0.02, BARK, BARK.lightened(0.12), 5, d * size * -0.04, 1 if far else 2)


## Tralci del rovo: escono dal mucchio, fanno un arco e ricadono verso terra.
static func _canes(st: SurfaceTool, size: float, count: int) -> void:
	var rng := NatureShapes._rng
	var bark := Color(0.2, 0.1, 0.08)
	var green := Color(0.24, 0.45, 0.12)
	for k in count:
		var a := TAU * k / count + rng.randf_range(-0.35, 0.35)
		var d := Vector3(cos(a), 0, sin(a))
		var from := d * size * 0.3 + Vector3(0, size * 0.45, 0)
		var to := d * size * rng.randf_range(0.95, 1.15) + Vector3(0, size * rng.randf_range(0.12, 0.3), 0)
		var arch := Vector3(0, size * rng.randf_range(0.28, 0.4), 0)
		NatureShapes._trunk(st, from, to, size * 0.028, size * 0.016, bark, bark, 4, arch, 4)
		for j in 5:
			var t := 0.3 + j * 0.17
			var p := from.lerp(to, t) + arch * sin(t * PI)
			var out := (d.rotated(Vector3.UP, 1.1 if j % 2 == 0 else -1.1) + Vector3.DOWN * 0.25).normalized()
			_leaf(st, p, out, Vector3.UP, size * 0.17, 0.6, green.lightened(rng.randf() * 0.12))


## Mette qualcosa in `each` punti della parte alta di ogni grumo, dove non lo copre un altro.
static func _on_top(_st: SurfaceTool, lobes: Array, each: int, put: Callable) -> void:
	var rng := NatureShapes._rng
	for lobe: Array in lobes:
		for k in each:
			var a := TAU * k / each + rng.randf() * 1.5
			var y := rng.randf_range(0.5, 0.92)
			var flat := sqrt(1.0 - y * y)
			var n := Vector3(cos(a) * flat, y, sin(a) * flat)
			var p := (lobe[0] as Vector3) + Vector3(n.x, n.y * 0.86, n.z) * float(lobe[1])
			if not _buried(p, lobe, lobes):
				put.call(p, n)


## Ombrella del sambuco: un cuscino di fiori largo e basso, col bordo mosso.
static func _umbel(st: SurfaceTool, p: Vector3, n: Vector3, r: float, col: Color) -> void:
	var rng := NatureShapes._rng
	# guarda un po' verso l'esterno, come il punto della chioma da cui spunta
	var up := (Vector3.UP + n * 0.8).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var ring: Array[Vector3] = []
	for s in 7:
		ring.append(p + side.rotated(up, TAU * s / 7.0) * r * rng.randf_range(0.82, 1.12))
	for s in 7:
		var s2 := (s + 1) % 7
		_out_tri(st, p + up * r * 0.6, ring[s], ring[s2], up, col.darkened(0.08 * (s % 2)))
		_out_tri(st, p - up * r * 0.5, ring[s], ring[s2], -up, col.darkened(0.45))


## Mazzetto di fiori o di more: quattro bocci vicini.
static func _cluster(st: SurfaceTool, p: Vector3, n: Vector3, r: float, col: Color) -> void:
	var side := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
	NatureShapes._bud(st, p + n * r * 0.5, r, col.lightened(0.12))
	for k in 3:
		NatureShapes._bud(st, p + side.rotated(n, TAU * k / 3.0) * r * 1.1, r, col.darkened(0.06 * k))


## Ginepro: fiamme strette e dritte, una accanto all'altra, la più alta in mezzo.
static func _flames(st: SurfaceTool, size: float, count: int, far: bool) -> void:
	var rng := NatureShapes._rng
	var dark := Color(0.04, 0.16, 0.12)
	var light := Color(0.2, 0.4, 0.28)
	for k in count:
		var a := k * 2.39996
		var out := 0.0 if k == 0 else size * rng.randf_range(0.16, 0.26)
		var h := size * (1.0 if k == 0 else rng.randf_range(0.5, 0.82))
		var r := size * (0.17 if k == 0 else 0.13)
		var base := Vector3(cos(a) * out, -0.05, sin(a) * out)
		var tip := base + Vector3(cos(a) * out * 0.5, h, sin(a) * out * 0.5)
		var rings: Array = []
		var turn := rng.randf()
		for level: Array in ([[0.3, 1.0]] if far else [[0.12, 0.8], [0.4, 1.0], [0.7, 0.62]]):
			var pts: Array[Vector3] = []
			for s in 6:
				var b := TAU * s / 6.0 + turn
				pts.append(base.lerp(tip, float(level[0])) + Vector3(cos(b), 0, sin(b)) * r * float(level[1]) * rng.randf_range(0.85, 1.12))
			rings.append(pts)
		var last: Array[Vector3] = rings[rings.size() - 1]
		for s in 6:
			var s2 := (s + 1) % 6
			NatureShapes._tri(st, base, rings[0][s], rings[0][s2], dark.darkened(0.3))
			for i in rings.size() - 1:
				var col := NatureShapes._shade(dark, light, (i + 0.6) / rings.size(), 0.03)
				NatureShapes._tri(st, rings[i][s], rings[i + 1][s2], rings[i][s2], col)
				NatureShapes._tri(st, rings[i][s], rings[i + 1][s], rings[i + 1][s2], col.lightened(0.04))
			NatureShapes._tri(st, tip, last[s2], last[s], NatureShapes._shade(dark, light, 0.95, 0.03))
