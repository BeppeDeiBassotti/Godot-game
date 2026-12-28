class_name GrassShapes
extends RefCounted
## L'erba del prato, scelta dall'utente il 28/12/2026 tra dieci prove: un tappeto di fili corti
## e fitti con sopra ciuffi a ventaglio sparsi. Sono fili **piatti** (l'unico posto del gioco
## dove si può: per l'erba li ha chiesti l'utente), senza texture né trasparenze. Il colore lo
## mette lo shader `prato.gdshader` dal terreno sotto: qui i vertici dicono solo quanto sono alti
## lungo il filo (rosso) e il tono del filo (verde).

const SHADER := preload("res://world/nature/prato.gdshader")
## Raggio di una zolla del tappeto (metri) e quanti fili ha da vicino e da lontano.
const CARPET_RADIUS := 0.42
const CARPET_BLADES := 60
const CARPET_BLADES_FAR := 20
## Un ciuffo: piani incrociati e fili per piano, da vicino e da lontano.
const FANS := 3
const FAN_BLADES := 11
const FANS_FAR := 2
const FAN_BLADES_FAR := 5
## Il piede dei fili sta un po' sotto terra: su una gobba non resta sospeso.
const SUNK := 0.03

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


## Una zolla di fili corti sparsi, alti 9–17 cm.
static func carpet(seed_value: int, far := false) -> ArrayMesh:
	var rng := _rng(seed_value)
	var st := _begin()
	for k in CARPET_BLADES_FAR if far else CARPET_BLADES:
		var a := rng.randf() * TAU
		var foot := Vector3(cos(a), 0.0, sin(a)) * sqrt(rng.randf()) * CARPET_RADIUS
		var b := rng.randf() * TAU
		var lean := Vector3(cos(b), 0.0, sin(b))
		_blade(st, foot, lean, lean.cross(Vector3.UP), rng.randf_range(0.09, 0.17), 0.02 if far else 0.0115, rng.randf_range(0.3, 0.95), rng.randf(), 0 if far else 1)
	return _commit(st)


## Un ciuffo alto `size` metri: piani incrociati, su ognuno i fili si aprono a ventaglio.
static func fan(seed_value: int, size: float, far := false) -> ArrayMesh:
	var rng := _rng(seed_value)
	var st := _begin()
	var planes := FANS_FAR if far else FANS
	var blades := FAN_BLADES_FAR if far else FAN_BLADES
	for p in planes:
		var a := PI * p / planes + 0.3
		var along := Vector3(cos(a), 0.0, sin(a))
		for k in blades:
			var u := (k + 0.5) / blades * 2.0 - 1.0
			var height := size * (1.0 - 0.45 * pow(absf(u), 1.5)) * rng.randf_range(0.8, 1.0)
			var bend := u * 0.95 + rng.randf_range(-0.15, 0.15)
			_blade(st, along * u * size * 0.5, along * signf(bend), along, height, size * (0.1 if far else 0.055), absf(bend), rng.randf(), 0 if far else 2)
	return _commit(st)


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Un filo piatto: dal piede sale e si piega verso `lean`; `side` è la direzione della larghezza,
## `joints` quante volte si spezza prima della punta (0 = un triangolo solo).
static func _blade(st: SurfaceTool, foot: Vector3, lean: Vector3, side: Vector3, height: float, half_width: float, bend: float, tone: float, joints: int) -> void:
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	var heights: Array[float] = []
	for i in joints + 1:
		var t := float(i) / (joints + 1)
		var w := side * half_width * (1.0 - 0.45 * t * t)
		var p := foot + _along(lean, height, bend, t)
		left.append(p - w)
		right.append(p + w)
		heights.append(t)
	for i in joints:
		_corner(st, left[i], heights[i], tone)
		_corner(st, left[i + 1], heights[i + 1], tone)
		_corner(st, right[i], heights[i], tone)
		_corner(st, right[i], heights[i], tone)
		_corner(st, left[i + 1], heights[i + 1], tone)
		_corner(st, right[i + 1], heights[i + 1], tone)
	_corner(st, left[joints], heights[joints], tone)
	_corner(st, foot + _along(lean, height, bend, 1.0), 1.0, tone)
	_corner(st, right[joints], heights[joints], tone)


static func _along(lean: Vector3, height: float, bend: float, t: float) -> Vector3:
	return Vector3(0.0, height * (t - 0.3 * bend * t * t) - SUNK * (1.0 - t), 0.0) + lean * height * bend * 0.6 * t * t


static func _corner(st: SurfaceTool, p: Vector3, t: float, tone: float) -> void:
	st.set_color(Color(t, tone, 0.0))
	st.set_normal(Vector3.UP)
	st.add_vertex(p)


static func _commit(st: SurfaceTool) -> ArrayMesh:
	st.index()
	var mesh := st.commit()
	mesh.surface_set_material(0, material())
	return mesh
