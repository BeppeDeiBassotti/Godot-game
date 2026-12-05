class_name CharacterFace
extends Node3D
## Il viso low-poly di un NPC, costruito da codice sulla testa dell'omino (nodo
## "Hips/Spine/Head" di CharacterModel): occhi con pupille, sopracciglia e bocca a
## tre pezzi. Non decide niente: segue l'espressione che gli dà FaceRules (sim/) con
## una piccola dissolvenza, sbatte le palpebre e muove le pupille verso dove guardare.
## Vedi docs/schede/10_facce_e_carattere.md, sezione 4.

## Davanti alla testa è -Z; la faccia della testa è a z = -0.11 (tools/build_character_model.gd).
const FRONT := -0.112
const EYE_Y := 0.19
const EYE_X := 0.05
const BROW_Y := 0.224
const MOUTH_Y := 0.078
## Quanto in fretta la faccia raggiunge l'espressione (1/s): veloce, per la micro-espressione.
const FOLLOW_SPEED := 18.0
## Spostamento massimo delle pupille (metri sulla faccia).
const PUPIL_RANGE := Vector2(0.011, 0.006)
const BLINK_SECONDS := 0.12
const EYE_WHITE := Color(0.85, 0.82, 0.74)
const PUPIL := Color(0.08, 0.07, 0.06)
const LIPS := Color(0.36, 0.2, 0.18)

var _eyes: Array[MeshInstance3D] = []
var _pupils: Array[MeshInstance3D] = []
var _brows: Array[MeshInstance3D] = []
var _mouth: MeshInstance3D
var _corners: Array[MeshInstance3D] = []
var _now := NEUTRAL_FACE.duplicate()
var _pupil := Vector2.ZERO
var _blink_in := 2.0
var _blink_left := 0.0
var _glance := 0.0
var _glance_side := 1.0
## Secondi reali dall'ultima reazione vista (per la micro-espressione).
var reaction_age := 99.0
var _serial := 0

const NEUTRAL_FACE := FaceRules.NEUTRAL


## Costruisce i pezzi. `brow_color` = colore dei capelli (e della barba, se c'è);
## `beard` = 0 niente, 1 corta, 2 barbone.
func build(brow_color: Color, beard: int = 0) -> void:
	var white := _material(EYE_WHITE)
	var dark := _material(PUPIL)
	var brow := _material(brow_color.darkened(0.15))
	var lips := _material(LIPS)
	for side: float in [-1.0, 1.0]:
		var eye := _box(Vector3(0.042, 0.028, 0.006), Vector3(side * EYE_X, EYE_Y, FRONT + 0.001), white)
		_eyes.append(eye)
		_pupils.append(_box(Vector3(0.017, 0.021, 0.006), Vector3(side * EYE_X, EYE_Y, FRONT - 0.002), dark))
		_brows.append(_box(Vector3(0.052, 0.013, 0.012), Vector3(side * EYE_X, BROW_Y, FRONT - 0.001), brow))
		_corners.append(_box(Vector3(0.022, 0.011, 0.008), Vector3(side * 0.03, MOUTH_Y, FRONT - 0.001), lips))
	_mouth = _box(Vector3(0.04, 0.011, 0.008), Vector3(0, MOUTH_Y, FRONT - 0.001), lips)
	if beard > 0:
		_build_beard(brow_color.darkened(0.05), beard)


## Barba a volumi: il mento e la mascella sotto la bocca (la bocca resta libera), le
## basette lungo le guance e i baffi che scendono ai lati.
func _build_beard(color: Color, size: int) -> void:
	var tris: Array = []
	if size >= 2:
		# barbone: parte dalle guance e scende a punta sul petto
		BodyMesh.loft_y(tris, [[0.068, 0.205, 0.2, -0.018], [0.02, 0.19, 0.18, -0.03], [-0.04, 0.15, 0.14, -0.05], [-0.1, 0.08, 0.07, -0.07]], 0.3)
		for side: float in [-1.0, 1.0]:
			BodyMesh.loft_y(tris, [[0.06, 0.05, 0.16, -0.035, side * 0.085], [0.12, 0.04, 0.13, -0.025, side * 0.095], [0.175, 0.03, 0.09, -0.01, side * 0.104]], 0.3)
	else:
		BodyMesh.loft_y(tris, [[0.066, 0.19, 0.19, -0.015], [0.035, 0.16, 0.16, -0.025], [0.015, 0.1, 0.1, -0.03]], 0.3)
		for side: float in [-1.0, 1.0]:
			BodyMesh.loft_y(tris, [[0.06, 0.03, 0.12, -0.03, side * 0.09], [0.16, 0.022, 0.08, -0.01, side * 0.104]], 0.3)
	# baffi: dal centro verso i lati, con le punte che scendono
	for side: float in [-1.0, 1.0]:
		BodyMesh.loft_between(tris, Vector3(0, MOUTH_Y + 0.024, FRONT - 0.012), Vector3(side * 0.05, MOUTH_Y + 0.008, FRONT - 0.004),
			[[0.0, 0.02, 0.024], [0.6, 0.018, 0.02], [1.0, 0.012, 0.012]], 0.3)
	var mi := MeshInstance3D.new()
	mi.mesh = BodyMesh.to_mesh(tris)
	mi.material_override = _material(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"part", &"face")
	add_child(mi)


## A ogni frame: l'espressione e lo sguardo dalla mente. `look_at_point` è dove si
## trova il giocatore (o chi gli parla), in coordinate globali; null = nessuno.
func follow(mind: NpcMind, look_at_point: Variant, delta: float) -> void:
	if mind.reaction != null and mind.reaction.serial != _serial:
		_serial = mind.reaction.serial
		reaction_age = 0.0
	reaction_age += delta
	var target := FaceRules.expression(mind, reaction_age)
	var k := clampf(FOLLOW_SPEED * delta, 0.0, 1.0)
	for key: String in _now:
		_now[key] = lerpf(float(_now[key]), float(target[key]), k)
	_update_blink(delta, float(target["lids"]) >= 0.9)
	_pupil = _pupil.lerp(_gaze_offset(FaceRules.gaze(mind), look_at_point, delta), clampf(10.0 * delta, 0.0, 1.0))
	_apply()


func _gaze_offset(style: FaceRules.Gaze, point: Variant, delta: float) -> Vector2:
	var toward := Vector2.ZERO
	if point is Vector3:
		var local := global_transform.affine_inverse() * (point as Vector3)
		local -= Vector3(0, EYE_Y, 0)
		if local.z < -0.05:  # sta davanti: le pupille si spostano dalla sua parte
			toward = Vector2(clampf(local.x / -local.z, -1.0, 1.0), clampf(local.y / -local.z, -1.0, 1.0))
	_glance -= delta
	match style:
		FaceRules.Gaze.FOLLOW:
			return Vector2(toward.x * PUPIL_RANGE.x, toward.y * PUPIL_RANGE.y)
		FaceRules.Gaze.SIDEWAYS:
			# guarda di lato e ogni tanto ti lancia un'occhiata
			if _glance <= 0.0:
				_glance = randf_range(1.2, 2.6)
				_glance_side = -_glance_side
			if _glance < 0.4:
				return Vector2(toward.x * PUPIL_RANGE.x, toward.y * PUPIL_RANGE.y)
			return Vector2(_glance_side * PUPIL_RANGE.x, -0.3 * PUPIL_RANGE.y)
		FaceRules.Gaze.DOWN:
			return Vector2(0.0, -PUPIL_RANGE.y)
		FaceRules.Gaze.WANDER:
			if _glance <= 0.0:
				_glance = randf_range(0.6, 1.6)
				_glance_side = randf_range(-1.0, 1.0)
			return Vector2(_glance_side * PUPIL_RANGE.x, sin(_glance * 3.0) * 0.5 * PUPIL_RANGE.y)
	return Vector2.ZERO


func _update_blink(delta: float, closed: bool) -> void:
	if closed:
		_blink_left = 0.0
		return
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink_in = randf_range(2.5, 5.0)
		_blink_left = BLINK_SECONDS
	_blink_left = maxf(_blink_left - delta, 0.0)


func _apply() -> void:
	var lids := float(_now["lids"])
	if _blink_left > 0.0:
		lids = 1.0
	var eye_h := clampf(1.0 - lids * 0.55, 0.12, 1.3) if lids < 0.95 else 0.12
	var lift := float(_now["brow_lift"]) * 0.016 - maxf(float(_now["brow_angle"]), 0.0) * 0.004
	var angle := float(_now["brow_angle"]) * 0.35
	var curve := float(_now["mouth_curve"])
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_eyes[i].scale = Vector3(1.0, eye_h, 1.0)
		_pupils[i].scale = Vector3(1.0, minf(eye_h, 1.0), 1.0)
		_pupils[i].visible = eye_h > 0.3
		_pupils[i].position = Vector3(side * EYE_X + _pupil.x, EYE_Y + _pupil.y * minf(eye_h, 1.0), FRONT - 0.002)
		_brows[i].position = Vector3(side * EYE_X, BROW_Y + lift, FRONT - 0.001)
		# aggrottate: la punta interna scende (a sinistra ruota in un verso, a destra nell'altro)
		_brows[i].rotation.z = side * angle
		_corners[i].position = Vector3(side * 0.029, MOUTH_Y + curve * 0.006, FRONT - 0.001)
		_corners[i].rotation.z = side * curve * 0.55
	_mouth.scale = Vector3(1.0 - float(_now["mouth_open"]) * 0.2, 1.0 + float(_now["mouth_open"]) * 1.8, 1.0)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"part", &"face")  # CharacterModel.apply_appearance() non lo ricolora
	add_child(mi)
	return mi


static func _material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m
