class_name NatureShapes
extends RefCounted
## Forme della natura in stile "cartoon low-poly": alberi a grumi sfaccettati, abeti a balze,
## cespugli, sassi col muschio, fiori ed erba a "cornetto" (fili curvi e tondi).
## Le forme nascono da codice all'avvio (non sono glb): stesso seme = stessa forma. Ogni pianta
## ha una versione rifinita da vicino e una leggera da lontano con la stessa sagoma.
## Regole d'arte: solo volumi veri e chiusi, mai piani senza spessore; colore nei vertici.
## Ogni forma è un solido chiuso a facce piane, colori nei vertici (niente texture).

static var _rng := RandomNumberGenerator.new()


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.metallic_specular = 0.25
	return m


## Aggiunge un triangolo a facce piane. a, b, c in senso antiorario visti da fuori: la normale
## esce dal solido e i vertici si scrivono al contrario, perché per Godot il davanti è orario.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n == Vector3.ZERO:
		return
	for p: Vector3 in [a, c, b]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(p)


static func _shade(base: Color, top: Color, t: float, jitter: float) -> Color:
	var c := base.lerp(top, clampf(t, 0.0, 1.0))
	var j := _rng.randf_range(-jitter, jitter)
	return Color(clampf(c.r + j, 0, 1), clampf(c.g + j * 1.2, 0, 1), clampf(c.b + j * 0.6, 0, 1))


## Icosfera (suddivisa una volta) deformata: un "grumo" di chioma o un sasso.
static func _icosphere(subdiv := true) -> Array:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for i in v.size():
		v[i] = v[i].normalized()
	var f := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4],
		[11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	if not subdiv:
		return [v, f]
	var mid := {}
	var faces: Array = []
	for tri: Array in f:
		var m: Array[int] = []
		for k in 3:
			var a: int = tri[k]
			var b: int = tri[(k + 1) % 3]
			var key := "%d_%d" % [mini(a, b), maxi(a, b)]
			if not mid.has(key):
				v.append(((v[a] + v[b]) * 0.5).normalized())
				mid[key] = v.size() - 1
			m.append(mid[key])
		faces.append([tri[0], m[0], m[2]])
		faces.append([tri[1], m[1], m[0]])
		faces.append([tri[2], m[2], m[1]])
		faces.append([m[0], m[1], m[2]])
	return [v, faces]


## Un grumo di chioma: sfera deformata, scura sotto e chiara sopra.
static func _blob(st: SurfaceTool, center: Vector3, size: Vector3, dark: Color, light: Color, y0: float, y1: float, bumpy := 0.18, fine := false) -> void:
	var data := _icosphere(fine)
	var v: Array[Vector3] = []
	for p: Vector3 in data[0]:
		var r := 1.0 + _rng.randf_range(-bumpy, bumpy)
		v.append(center + Vector3(p.x * size.x, p.y * size.y, p.z * size.z) * r)
	for f: Array in data[1]:
		var a: Vector3 = v[f[0]]
		var b: Vector3 = v[f[1]]
		var c: Vector3 = v[f[2]]
		var mid := (a + b + c) / 3.0
		var n := (b - a).cross(c - a).normalized()
		# luce "dipinta": in alto e verso l'esterno più chiaro
		var t := inverse_lerp(y0, y1, mid.y) * 0.7 + maxf(n.y, 0.0) * 0.45
		_tri(st, a, b, c, _shade(dark, light, t, 0.025))


## Il profilo di un ciuffo, dall'alto in basso ([raggio, altezza] di ogni anello), e il suo fondo.
const TUFT_NEAR: Array = [[0.5, 0.88], [0.86, 0.52], [1.0, 0.06], [0.88, -0.38], [0.52, -0.68]]
const TUFT_FAR: Array = [[0.9, 0.42], [0.88, -0.34]]
const TUFT_LOW := -0.8


## Un ciuffo di chioma: una forma tonda e regolare, curva sopra e anche sotto (l'utente non la
## vuole tagliata piatta o a punte in basso). `size` = raggio, altezza, raggio. Nessun vertice a
## caso: la sagoma è netta e i ciuffi si leggono uno per uno. `far`: stessa forma con meno facce.
static func _tuft(st: SurfaceTool, center: Vector3, size: Vector3, dark: Color, light: Color, y0: float, y1: float, turn := 0.0, far := false, sides := 9) -> void:
	var n := 6 if far else sides
	# anelli dall'alto in basso: [raggio, altezza]
	var profile: Array = TUFT_FAR if far else TUFT_NEAR
	var rings: Array = []
	for i in profile.size():
		rings.append(_ring_at(center, size, float(profile[i][0]), float(profile[i][1]), n, turn + (i % 2) * PI / n))
	# luce "dipinta": ogni ciuffo va dallo scuro in basso al chiaro in cima, e quelli più in alto
	# nella chioma sono più chiari
	var lift := clampf(inverse_lerp(y0, y1, center.y), 0.0, 1.0) * 0.3
	var paint := func(y: float) -> Color:
		var level := clampf(inverse_lerp(TUFT_LOW, 1.0, y), 0.0, 1.0)
		return dark.darkened(0.25 * (1.0 - level)).lerp(light, clampf((lift + 0.7) * level * level, 0.0, 1.0))
	var top := center + Vector3(0, size.y, 0)
	var low := center + Vector3(0, size.y * TUFT_LOW, 0)
	var first: Array[Vector3] = rings[0]
	var last: Array[Vector3] = rings[rings.size() - 1]
	for k in n:
		_tri(st, top, first[(k + 1) % n], first[k], paint.call(1.0))
		_tri(st, last[k], last[(k + 1) % n], low, paint.call(TUFT_LOW))
	for i in rings.size() - 1:
		var a: Array[Vector3] = rings[i]
		var b: Array[Vector3] = rings[i + 1]
		var ya := float(profile[i][1])
		var yb := float(profile[i + 1][1])
		for k in n:
			var k2 := (k + 1) % n
			# gli anelli sono sfalsati di mezza faccia: triangoli tutti uguali
			var even := i % 2 == 0
			_tri(st, a[k], a[k2], b[k if even else k2], paint.call(lerpf(ya, yb, 0.35)))
			_tri(st, a[k2 if even else k], b[k2], b[k], paint.call(lerpf(ya, yb, 0.65)))


static func _ring_at(center: Vector3, size: Vector3, r: float, y: float, sides: int, turn: float) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for k in sides:
		var a := turn + TAU * k / sides
		pts.append(center + Vector3(cos(a) * r * size.x, y * size.y, sin(a) * r * size.z))
	return pts


## Prisma rastremato chiuso (tronco, ramo, stelo), leggermente piegato e liscio.
static func _trunk(st: SurfaceTool, from: Vector3, to: Vector3, r0: float, r1: float, col: Color, col_top: Color, sides := 6, bend := Vector3.ZERO, rings := 3) -> void:
	var axis := (to - from)
	var up := axis.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := up.cross(side).normalized()
	var ring_pts: Array = []
	for i in rings + 1:
		var t := float(i) / rings
		var c := from + axis * t + bend * sin(t * PI)
		var r := lerpf(r0, r1, t)
		var pts: Array[Vector3] = []
		for s in sides:
			var a := TAU * s / sides
			pts.append(c + (side * cos(a) + fwd * sin(a)) * r)
		ring_pts.append(pts)
	for i in rings:
		var t := (float(i) + 0.5) / rings
		var col_i := col.lerp(col_top, t)
		var A: Array[Vector3] = ring_pts[i]
		var B: Array[Vector3] = ring_pts[i + 1]
		for s in sides:
			var s2 := (s + 1) % sides
			_tri(st, A[s], B[s2], B[s], col_i)
			_tri(st, A[s], A[s2], B[s2], col_i)
	# tappi
	var bot: Array[Vector3] = ring_pts[0]
	var top: Array[Vector3] = ring_pts[rings]
	for s in range(1, sides - 1):
		_tri(st, bot[0], bot[s + 1], bot[s], col)
		_tri(st, top[0], top[s], top[s + 1], col_top)


## Una balza d'abete: una gonna a facce piane col bordo netto, chiusa sotto. Le facce di sopra
## alternano due toni, come pieghe, e il sotto è scuro: così le balze si staccano tra loro.
static func _tier(st: SurfaceTool, y: float, h: float, r: float, dark: Color, light: Color, sides: int, turn: float) -> void:
	var apex := Vector3(0, y + h, 0)
	var rim: Array[Vector3] = []
	for s in sides:
		var a := TAU * s / sides + turn
		rim.append(Vector3(cos(a) * r, y, sin(a) * r))
	var under := Vector3(0, y + h * 0.2, 0)
	for s in sides:
		var s2 := (s + 1) % sides
		_tri(st, apex, rim[s2], rim[s], dark.lerp(light, 0.55 + 0.2 * (s % 2)))
		_tri(st, rim[s], rim[s2], under, dark.darkened(0.45))


static var _mat: StandardMaterial3D
static var _grass_mat: ShaderMaterial
static var _leafy_mat: ShaderMaterial

const GRASS_SHADER := preload("res://world/nature/erba.gdshader")
const LEAFY_SHADER := preload("res://world/nature/fronde.gdshader")
## La parte bassa di una pianta che il vento non muove, e da che altezza si piega in pieno (metri).
const STIFF_PART := 0.12
const FULL_BEND_HEIGHT := 9.0


static func grass_material() -> ShaderMaterial:
	if _grass_mat == null:
		_grass_mat = ShaderMaterial.new()
		_grass_mat.shader = GRASS_SHADER
	return _grass_mat


static func _commit(st: SurfaceTool, grass := false) -> ArrayMesh:
	st.index()
	var mesh := st.commit()
	if _mat == null:
		_mat = material()
	var mat: Material = _mat
	if grass:
		mat = grass_material()
	mesh.surface_set_material(0, mat)
	return mesh


## Il materiale di alberi e cespugli: si muovono col vento (`fronde.gdshader`).
static func leafy_material() -> ShaderMaterial:
	if _leafy_mat == null:
		_leafy_mat = ShaderMaterial.new()
		_leafy_mat.shader = LEAFY_SHADER
	return _leafy_mat


## Quanto si piega col vento un punto alto `y` di una pianta alta `height` (0–1): il piede del
## tronco sta fermo, la cima si muove di più, e una pianta bassa si muove meno di un albero.
static func bend_at(y: float, height: float) -> float:
	var t := clampf((y / maxf(height, 0.01) - STIFF_PART) / (1.0 - STIFF_PART), 0.0, 1.0)
	return pow(t, 1.4) * clampf(height / FULL_BEND_HEIGHT, 0.12, 1.0)


## Chiude una pianta alta `height`: scrive nell'alfa dei vertici quanto si piegano.
static func _commit_leafy(st: SurfaceTool, height: float) -> ArrayMesh:
	st.index()
	var arrays := st.commit_to_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in points.size():
		colors[i].a = bend_at(points[i].y, height)
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, leafy_material())
	return mesh


static func tris(mesh: Mesh) -> int:
	var arr := mesh.surface_get_arrays(0)
	if arr[Mesh.ARRAY_INDEX] != null:
		return floori((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0)
	return floori((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3.0)


static func _begin(seed_value: int) -> SurfaceTool:
	_rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


# --- alberi ---------------------------------------------------------------

## Latifoglia grossa (quercia, castagno, faggio, tiglio): tronco scuro e contorto che si allarga
## in radici, rami in vista e una chioma larga fatta di ciuffi ordinati su tre piani: un giro largo
## in basso, uno più stretto sfalsato sopra, uno in cima.
## `far`: stessa sagoma con meno ciuffi e meno facce, tronco semplice, senza rami e radici.
static func broadleaf(seed_value: int, height: float, dark: Color, light: Color, wide := 1.0, far := false) -> ArrayMesh:
	var st := _begin(seed_value)
	var bark := Color(0.16, 0.11, 0.09)
	var bark_top := Color(0.27, 0.19, 0.14)
	var h := height
	var lean := Vector3(_rng.randf_range(-0.03, 0.03), 0, _rng.randf_range(-0.03, 0.03)) * h
	var fork := Vector3(0, h * 0.34, 0) + lean
	var turn := _rng.randf() * TAU
	# ciuffi: [centro, raggio]
	var low: Array = []
	for k in 6:
		var a := turn + TAU * k / 6.0
		var r := h * wide * (0.185 if k % 2 == 0 else 0.165) * _rng.randf_range(0.95, 1.05)
		var y := h * (0.55 if k % 2 == 0 else 0.62)
		low.append([lean + Vector3(cos(a), 0, sin(a)) * h * 0.27 * wide + Vector3(0, y, 0), r])
	var high: Array = []
	for k in 4:
		var a := turn + PI / 6.0 + TAU * k / 4.0
		high.append([lean + Vector3(cos(a), 0, sin(a)) * h * 0.15 * wide + Vector3(0, h * (0.725 if k % 2 == 0 else 0.755), 0), h * 0.155 * wide])
	if far:
		_trunk(st, Vector3(0, -0.3, 0), lean + Vector3(0, h * 0.6, 0), h * 0.075, h * 0.04, bark, bark_top, 5, Vector3.ZERO, 1)
	else:
		var twist := Vector3(_rng.randf_range(-1.0, 1.0), 0, _rng.randf_range(-1.0, 1.0)).normalized() * h * 0.04
		_trunk(st, Vector3(0, -0.3, 0), fork, h * 0.08, h * 0.052, bark, bark_top, 8, twist, 4)
		# radici che escono dal piede del tronco
		for k in 5:
			var a := turn + TAU * k / 5.0
			var d := Vector3(cos(a), 0, sin(a))
			_trunk(st, d * h * 0.035 + Vector3(0, h * 0.12, 0), d * h * 0.16 + Vector3(0, -0.2, 0), h * 0.04, h * 0.014, bark, bark, 6, d * h * -0.025, 2)
		# dalla forcella un ramo per ogni ciuffo più basso: entra nel ciuffo da sotto
		for k in range(0, low.size(), 2):
			var p: Vector3 = low[k][0]
			var side := Vector3(p.x - lean.x, 0, p.z - lean.z).normalized()
			_trunk(st, fork - Vector3(0, h * 0.05, 0), p + Vector3(0, h * 0.03, 0), h * 0.036, h * 0.018, bark_top, bark_top, 6, side * h * 0.03 - Vector3(0, h * 0.03, 0), 3)
		# il ramo maestro sale in mezzo
		_trunk(st, fork - Vector3(0, h * 0.03, 0), lean + Vector3(0, h * 0.68, 0), h * 0.05, h * 0.03, bark_top, bark_top, 6, Vector3.ZERO, 1)
	var y0 := h * 0.5
	var y1 := h * 0.9
	# il cuore riempie il centro, così tra un ciuffo e l'altro non si vede attraverso
	var heart := h * (0.27 if far else 0.25) * wide
	_tuft(st, lean + Vector3(0, h * 0.64, 0), Vector3(heart, heart * 0.75, heart), dark, light, y0, y1, turn, far)
	for k in low.size():
		var r: float = low[k][1]
		_tuft(st, low[k][0], Vector3(r, r * 0.8, r), dark, light, y0, y1, turn + k, far)
	if not far:
		for k in high.size():
			var r: float = high[k][1]
			_tuft(st, high[k][0], Vector3(r, r * 0.8, r), dark, light, y0, y1, turn + k * 1.3, false)
	var top := h * (0.2 if far else 0.165) * wide
	_tuft(st, lean + Vector3(0, h * (0.8 if far else 0.855), 0), Vector3(top, h * (0.2 if far else 0.145), top), dark, light, y0, y1, turn + 0.5, far)
	return _commit_leafy(st, height)


## I tre piani della chioma della betulla, dal basso: quanto sporge, a che altezza, quanto è grosso
## un grumo (parti dell'altezza).
const BIRCH_OUT: Array[float] = [0.12, 0.115, 0.07]
const BIRCH_Y: Array[float] = [0.52, 0.66, 0.79]
const BIRCH_SIZE: Array[float] = [0.125, 0.12, 0.095]


## Betulla: tronco chiaro e liscio con qualche segno scuro, corto e sottile, sparso qua e là
## (sono facce della corteccia, non fasce attorno al tronco); piede scuro e chioma leggera.
static func birch(seed_value: int, height: float, far := false) -> ArrayMesh:
	var st := _begin(seed_value)
	var crown := Vector3(_rng.randf_range(-0.04, 0.04), 0, _rng.randf_range(-0.04, 0.04)) * height
	_birch_trunk(st, height, crown, far)
	_rng.seed = seed_value * 7 + 2
	var g0 := Color(0.2, 0.36, 0.06)
	var g1 := Color(0.56, 0.7, 0.16)
	# chioma stretta e allungata: tre piani di tre ciuffi sfalsati e uno in cima
	var turn := _rng.randf() * TAU
	for k in 9:
		var level := floori(k / 3.0)
		var a := turn + TAU * k / 3.0 + level * PI / 3.0
		var out := height * BIRCH_OUT[level]
		var y := height * (BIRCH_Y[level] + 0.02 * (k % 3))
		var r := height * BIRCH_SIZE[level]
		var p := crown * (y / height) + Vector3(cos(a) * out, y, sin(a) * out)
		if not far:
			var fork := crown * (y / height) + Vector3(0, y - height * 0.13, 0)
			_trunk(st, fork, p, height * 0.01, height * 0.005, Color(0.45, 0.42, 0.38), Color(0.3, 0.26, 0.22), 5, Vector3.ZERO, 1)
		_tuft(st, p, Vector3(r, r * 1.05, r), g0, g1, height * 0.42, height * 0.95, turn + k, far, 8)
	var top := height * 0.085
	_tuft(st, crown * 0.88 + Vector3(0, height * 0.87, 0), Vector3(top, height * 0.13, top), g0, g1, height * 0.42, height * 0.95, turn, far, 8)
	return _commit_leafy(st, height)


## Il tronco della betulla: un solido unico a 8 lati. I segni scuri sono anelli bassi pochi
## centimetri dove solo uno o due lati sono scuri, stretti ai capi come una lente.
static func _birch_trunk(st: SurfaceTool, height: float, lean: Vector3, far: bool) -> void:
	var white := Color(0.86, 0.84, 0.78)
	var mark := Color(0.16, 0.14, 0.13)
	var sides := 5 if far else 8
	var top := height * 0.88
	# quote degli anelli: [altezza, primo lato scuro, quanti lati] (-1 = nessun segno sopra quell'anello)
	var levels: Array = [[-0.3, 0, sides], [height * 0.012, -1, 0]]
	if not far:
		var y := height * 0.07
		var turn := _rng.randi() % sides
		while y < height * 0.62:
			var thick := height * _rng.randf_range(0.005, 0.011)
			# girano attorno al tronco, così da ogni parte se ne vede qualcuno
			turn += 2 + _rng.randi() % 3
			levels.append([y, turn % sides, 1 + _rng.randi() % 2])
			levels.append([y + thick, -1, 0])
			y += thick + height * _rng.randf_range(0.01, 0.03)
	levels.append([top, -1, 0])
	var rings: Array = []
	for l: Array in levels:
		var y: float = l[0]
		var t := clampf(y / top, 0.0, 1.0)
		var r := height * lerpf(0.03, 0.008, t) * (1.35 if y < 0.0 else 1.0)
		var c := Vector3(0, y, 0) + lean * t
		var pts: Array[Vector3] = []
		for s in sides:
			var a := TAU * s / sides
			pts.append(c + Vector3(cos(a), 0, sin(a)) * r)
		rings.append(pts)
	for i in rings.size() - 1:
		var A: Array[Vector3] = rings[i]
		var B: Array[Vector3] = rings[i + 1]
		var first: int = levels[i][1]
		var count: int = levels[i][2]
		for s in sides:
			var s2 := (s + 1) % sides
			var dark := first >= 0 and posmod(s - first, sides) < count
			var col := mark if dark else white
			if i == 0:
				col = Color(0.3, 0.27, 0.24)
			_tri(st, A[s], B[s2], A[s2], col)
			_tri(st, A[s], B[s], B[s2], col)
	var bot: Array[Vector3] = rings[0]
	var cap: Array[Vector3] = rings[rings.size() - 1]
	for s in range(1, sides - 1):
		_tri(st, bot[0], bot[s], bot[s + 1], mark)
		_tri(st, cap[0], cap[s + 1], cap[s], white)


## I piani della chioma del pioppo, dal basso: altezza e raggio dei ciuffi (parti dell'altezza).
const POPLAR_Y: Array[float] = [0.24, 0.38, 0.52, 0.66]
const POPLAR_SIZE: Array[float] = [0.088, 0.092, 0.08, 0.06]


## Pioppo: alto e stretto come una fiamma, a piani di ciuffi raccolti attorno al tronco.
static func poplar(seed_value: int, height: float, far := false) -> ArrayMesh:
	var st := _begin(seed_value)
	var bark := Color(0.24, 0.19, 0.15)
	var h := height
	_trunk(st, Vector3(0, -0.3, 0), Vector3(0, h * 0.5, 0), h * 0.032, h * 0.02, bark, bark.lightened(0.12), 5 if far else 8, Vector3.ZERO, 1 if far else 2)
	var g0 := Color(0.12, 0.27, 0.05)
	var g1 := Color(0.44, 0.62, 0.15)
	var turn := _rng.randf() * TAU
	for level in POPLAR_Y.size():
		var y := h * POPLAR_Y[level]
		var r := h * POPLAR_SIZE[level]
		if far:
			_tuft(st, Vector3(0, y, 0), Vector3(r * 1.5, h * 0.2, r * 1.5), g0, g1, h * 0.2, h * 0.95, turn + level, true)
			continue
		for k in 3:
			var a := turn + TAU * k / 3.0 + level * PI / 3.0
			var p := Vector3(cos(a) * r * 0.62, y + h * 0.018 * k, sin(a) * r * 0.62)
			_tuft(st, p, Vector3(r, h * 0.15, r), g0, g1, h * 0.2, h * 0.95, a, false, 7)
	_tuft(st, Vector3(0, h * 0.8, 0), Vector3(h * 0.055, h * 0.2, h * 0.055), g0, g1, h * 0.2, h * 0.95, turn, far, 7)
	return _commit_leafy(st, height)


## Abete: tronco sottile e scuro, scoperto in basso, e tante balze che si stringono verso la punta.
static func fir(seed_value: int, height: float, dark: Color, light: Color, slim := 1.0, far := false) -> ArrayMesh:
	var st := _begin(seed_value)
	var bark := Color(0.17, 0.12, 0.1)
	_trunk(st, Vector3(0, -0.3, 0), Vector3(0, height * 0.45, 0), height * 0.03, height * 0.018, bark, bark.lightened(0.12), 4 if far else 6, Vector3.ZERO, 1 if far else 2)
	_rng.seed = seed_value * 7 + 2
	var tiers := 4 if far else 7
	var base := height * 0.17
	var span := height - base
	var step := span / (tiers + 0.9)
	for k in tiers:
		var t := float(k) / tiers
		var y := base + step * k
		var h := step * (2.0 if k < tiers - 1 else 1.9)
		var r := height * 0.2 * slim * (1.0 - t * 0.74)
		_tier(st, y, h, r, dark, light, 6 if far else 10, k * PI / 10.0)
	return _commit_leafy(st, height)


# --- sottobosco -----------------------------------------------------------

## Fiore: bipiramide a 4 punte, solido chiuso.
static func _bud(st: SurfaceTool, p: Vector3, r: float, col: Color) -> void:
	var top := p + Vector3(0, r * 0.6, 0)
	var bot := p - Vector3(0, r * 0.5, 0)
	var ring: Array[Vector3] = []
	for s in 4:
		var a := TAU * s / 4.0 + _rng.randf() * 0.3
		ring.append(p + Vector3(cos(a), 0, sin(a)) * r)
	for s in 4:
		var s2 := (s + 1) % 4
		_tri(st, top, ring[s2], ring[s], col.lightened(0.15))
		_tri(st, bot, ring[s], ring[s2], col.darkened(0.2))


## Filo d'erba a "cornetto": un corno curvo e tondo, panciuto in basso e a punta in cima.
## È un solido vero (sezione a `sides` lati lungo un arco), con le normali arrotondate così
## la luce ci scivola sopra senza spigoli. `dir` è il verso in cui si piega, `bend` di quanto (radianti).
static func _horn(st: SurfaceTool, base: Vector3, dir: Vector3, h: float, w: float, bend: float, dark: Color, light: Color, sides := 4, ts: Array = [0.0, 0.36, 0.7], cap := true) -> void:
	var side := Vector3.UP.cross(dir).normalized()
	var a0 := _rng.randf() * TAU
	var rings: Array = []
	var norms: Array = []
	var cols: Array = []
	for t: float in ts:
		var ang := bend * t
		var c := base + (dir * (1.0 - cos(ang)) + Vector3.UP * sin(ang)) * (h / bend)
		var tangent := dir * sin(ang) + Vector3.UP * cos(ang)
		var out := side.cross(tangent).normalized()
		var r := w * sin(PI * (0.3 + 0.7 * t))
		var pts: Array[Vector3] = []
		var ns: Array[Vector3] = []
		for s in sides:
			var a := a0 + TAU * s / sides
			var n := side * cos(a) + out * sin(a) * 0.7
			pts.append(c + n * r)
			ns.append((n + tangent * 0.25).normalized())
		rings.append(pts)
		norms.append(ns)
		cols.append(dark.lerp(light, pow(t, 1.25)))
	var tip := base + (dir * (1.0 - cos(bend)) + Vector3.UP * sin(bend)) * (h / bend)
	var tip_n := (dir * sin(bend) + Vector3.UP * cos(bend)).normalized()
	for i in rings.size() - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			_smooth_tri(st, rings[i][s], rings[i + 1][s], rings[i + 1][s2], norms[i][s], norms[i + 1][s], norms[i + 1][s2], cols[i], cols[i + 1], cols[i + 1])
			_smooth_tri(st, rings[i][s], rings[i + 1][s2], rings[i][s2], norms[i][s], norms[i + 1][s2], norms[i][s2], cols[i], cols[i + 1], cols[i])
	var last: int = rings.size() - 1
	for s in sides:
		var s2 := (s + 1) % sides
		_smooth_tri(st, rings[last][s], tip, rings[last][s2], norms[last][s], tip_n, norms[last][s2], cols[last], light, cols[last])
	# fondo chiuso (sta sotto terra; da lontano si risparmia)
	var cap_range: Array = range(1, sides - 1) if cap else []
	for s: int in cap_range:
		_smooth_tri(st, rings[0][0], rings[0][s], rings[0][s + 1], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, dark, dark, dark)


static func _smooth_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	# verso delle facce: sempre verso fuori (lo decide la normale media)
	var pts: Array[Vector3] = [a, b, c]
	var ns: Array[Vector3] = [na, nb, nc]
	var cs: Array[Color] = [ca, cb, cc]
	var order: Array[int] = [0, 1, 2]
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		order = [0, 2, 1]
	for i in order:
		st.set_color(cs[i])
		st.set_normal(ns[i])
		st.add_vertex(pts[i])


## Vecchio filo a piramide: resta per le foglioline dei fiori viste da lontano.
static func _blade(st: SurfaceTool, base: Vector3, h: float, w: float, lean: Vector3, dark: Color, light: Color) -> void:
	var d := Vector3(lean.x, 0, lean.z)
	if d.length() < 0.001:
		d = Vector3.RIGHT
	_horn(st, base, d.normalized(), h, w, clampf(d.length() / maxf(h, 0.01) * 1.6, 0.3, 1.5), dark, light, 3, [0.0, 0.5])


## Ciuffo d'erba: fili a cornetto che si aprono a ventaglio, i più alti al centro.
## `lod` 0 = da vicino (7 fili tondi), 1 = da lontano (5 fili più semplici, stessa sagoma).
static func grass_tuft(seed_value: int, size: float, lod := 0) -> ArrayMesh:
	var st := _begin(seed_value)
	var dark := Color(0.075, 0.3, 0.035)
	var light := Color(0.3, 0.62, 0.1)
	var n := 7
	var params: Array = []
	for k in n:
		var a := k * 2.399 + _rng.randf_range(-0.35, 0.35)
		var out := sqrt((k + 0.3) / n)
		params.append([a, out, _rng.randf_range(0.85, 1.15), _rng.randf(), _rng.randf()])
	var keep := n if lod == 0 else 4
	for j in keep:
		var k: int = j if lod == 0 else j * 2
		var p: Array = params[k]
		var a: float = p[0]
		var out: float = p[1]
		var d := Vector3(cos(a), 0, sin(a))
		var base := d * size * 0.24 * out - Vector3(0, 0.04, 0)
		var h := size * lerpf(1.0, 0.55, out) * float(p[2])
		var bend := lerpf(0.35, 1.25, out) + float(p[3]) * 0.25
		var tip_col := light.lerp(Color(0.52, 0.8, 0.16), float(p[4]) * 0.7)
		_rng.seed = seed_value * 31 + k
		if lod == 0:
			_horn(st, base, d, h, size * 0.078, bend, dark, tip_col, 4)
		else:
			_horn(st, base, d, h * 1.05, size * 0.105, bend, dark, tip_col, 3, [0.0, 0.5], false)
	return _commit(st, true)


## Felce: fronde lunghe e arcuate che ricadono verso fuori.
static func fern(seed_value: int, size: float, far := false) -> ArrayMesh:
	var st := _begin(seed_value)
	var dark := Color(0.12, 0.36, 0.12)
	var light := Color(0.42, 0.72, 0.2)
	for k in 5 if far else 7:
		var a := TAU * k / (5.0 if far else 7.0) + _rng.randf() * 0.4
		var d := Vector3(cos(a), 0, sin(a))
		if far:
			_horn(st, Vector3.ZERO, d, size * 1.05, size * 0.11, 1.7, dark, light, 3, [0.0, 0.5])
		else:
			_horn(st, Vector3.ZERO, d, size * 1.05, size * 0.1, 1.7 + _rng.randf() * 0.3, dark, light, 4, [0.0, 0.3, 0.6, 0.85])
	return _commit(st, true)


## Fiorellini di campo: stelo (prisma) e testa (bipiramide).
static func flowers(seed_value: int, size: float, col: Color) -> ArrayMesh:
	var st := _begin(seed_value)
	var stem := Color(0.25, 0.5, 0.15)
	for k in 3 + _rng.randi() % 3:
		var a := _rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * size * _rng.randf_range(0.05, 0.3)
		var h := size * _rng.randf_range(0.6, 1.0)
		var top := p + Vector3(_rng.randf_range(-0.05, 0.05), h, _rng.randf_range(-0.05, 0.05))
		_trunk(st, p - Vector3(0, 0.03, 0), top, size * 0.025, size * 0.018, stem, stem.lightened(0.2), 3, Vector3.ZERO, 1)
		_bud(st, top, size * 0.12, col)
		for j in 2:
			var b := _rng.randf() * TAU
			_blade(st, p, size * 0.4, size * 0.05, Vector3(cos(b), 0, sin(b)) * size * 0.22, stem.darkened(0.1), Color(0.6, 0.85, 0.25))
	return _commit(st, true)


## Sasso: sfera schiacciata e spigolosa, grigio caldo con muschio sopra.
static func rock(seed_value: int, size: float, moss := true) -> ArrayMesh:
	var st := _begin(seed_value)
	var data := _icosphere()
	var v: Array[Vector3] = []
	var sq := Vector3(_rng.randf_range(0.9, 1.3), _rng.randf_range(0.5, 0.75), _rng.randf_range(0.8, 1.1))
	for p: Vector3 in data[0]:
		var r := 1.0 + _rng.randf_range(-0.22, 0.22)
		var q := Vector3(p.x * sq.x, p.y * sq.y, p.z * sq.z) * r * size
		if q.y < -size * 0.15:
			q.y = -size * 0.15 - (q.y + size * 0.15) * 0.2
		v.append(q + Vector3(0, size * 0.1, 0))
	var grey0 := Color(0.46, 0.45, 0.44)
	var grey1 := Color(0.72, 0.7, 0.66)
	var moss0 := Color(0.3, 0.55, 0.14)
	var moss1 := Color(0.55, 0.78, 0.2)
	for f: Array in data[1]:
		var a: Vector3 = v[f[0]]
		var b: Vector3 = v[f[1]]
		var c: Vector3 = v[f[2]]
		var n := (b - a).cross(c - a).normalized()
		var col := _shade(grey0, grey1, n.y * 0.6 + 0.4, 0.04)
		if moss and n.y > 0.72:
			col = _shade(moss0, moss1, n.y, 0.04)
		_tri(st, a, b, c, col)
	return _commit(st)


# --- quale forma per quale pianta -------------------------------------------

const _GREEN0 := Color(0.07, 0.19, 0.03)
const _GREEN1 := Color(0.3, 0.5, 0.09)
const _LIME0 := Color(0.14, 0.29, 0.04)
const _LIME1 := Color(0.5, 0.66, 0.13)
const _TEAL0 := Color(0.03, 0.15, 0.13)
const _TEAL1 := Color(0.09, 0.29, 0.22)
const _AUTUMN0 := Color(0.6, 0.22, 0.05)
const _AUTUMN1 := Color(0.98, 0.56, 0.12)
## Quante varianti ha ogni specie d'albero (cambiano forma e, per alcune, colore d'autunno).
const VARIANTS := 3
## I ciuffi alti del bosco, rispetto al modello: poco più alti dell'erba del prato.
const TUFT_SHRUB := 0.6


## Albero di una specie (nome del modello: "abete_alto", "faggio"...), alto `height` metri.
static func tree(species: String, variant: int, height: float, far := false) -> ArrayMesh:
	var s := species.hash() % 1000 + variant * 7 + 1
	if species.begins_with("abete"):
		var dark := _GREEN0 if variant == 1 else _TEAL0
		var light := _GREEN1 if variant == 1 else _TEAL1
		return fir(s, height, dark, light, 0.85 if species == "abete_alto" else 1.0, far)
	match species:
		"larice":
			return fir(s, height, _LIME0, _AUTUMN1 if variant == 2 else _LIME1, 0.8, far)
		"betulla":
			return birch(s, height, far)
		"pioppo":
			return poplar(s, height, far)
		"tiglio":
			return broadleaf(s, height, _GREEN0, _GREEN1, 1.1, far)
	# faggio, castagno, quercia: una variante verde scuro, una chiara, una d'autunno (solo il castagno)
	var d := _GREEN0 if variant == 0 else (_LIME0 if variant == 1 else _AUTUMN0)
	var l := _GREEN1 if variant == 0 else (_LIME1 if variant == 1 else _AUTUMN1)
	if species != "castagno" and variant == 2:
		d = _GREEN0
		l = _GREEN1
	return broadleaf(s, height, d, l, 1.15 if species == "quercia" else 1.0, far)


## Arbusto del sottobosco (nome del modello: "arbusto_nocciolo"...), alto `size` metri.
## Le forme dei cespugli stanno in `BushShapes`; qui le felci e i ciuffi d'erba.
static func shrub(species: String, size: float, far := false) -> ArrayMesh:
	var s := 500 + species.hash() % 100
	match species.trim_prefix("arbusto_"):
		"felce":
			return fern(s, size, far)
		"ciuffo":
			return grass_tuft(s, size * TUFT_SHRUB, 1 if far else 0)
	return BushShapes.bush(species.trim_prefix("arbusto_"), s, size, far)
