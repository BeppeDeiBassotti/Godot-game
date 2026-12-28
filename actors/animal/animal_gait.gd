class_name AnimalGait
extends RefCounted
## I passi delle bestie che non li hanno nel modello: quelle generate da codice
## (tools/modelli/bestie.py) e il maiale e la pecora di Quaternius, che hanno solo "fermo".
## Lo scheletro ha per tutti gli stessi nomi (FrontUpLeg.R, FrontLowLeg.R, FrontFoot.R…),
## quindi qui si fanno le animazioni mancanti, con i nomi che AnimalAnim si aspetta.

const PREFIX := "Armature|"
const KEYS := 16
## Di quanto oscilla una zampa al passo e in corsa (gradi), e di quanto si piega sotto.
const WALK_SWING := 22.0
const WALK_BEND := 40.0
const RUN_SWING := 36.0
const RUN_BEND := 65.0
## Sfasamento delle zampe (frazione di ciclo): al passo una alla volta, in corsa a coppie.
const WALK_PHASE := {"BackL": 0.0, "FrontL": 0.25, "BackR": 0.5, "FrontR": 0.75}
const RUN_PHASE := {"BackL": 0.0, "BackR": 0.1, "FrontL": 0.5, "FrontR": 0.6}


## Aggiunge al modello le animazioni che gli mancano. Restituisce il suo AnimationPlayer
## (null se il modello non ha lo scheletro).
static func ensure_clips(model: Node3D, walk_speed: float) -> AnimationPlayer:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton := skeletons[0] as Skeleton3D
	var found := model.find_children("*", "AnimationPlayer", true, false)
	var player: AnimationPlayer
	if found.is_empty():
		player = AnimationPlayer.new()
		player.name = "AnimationPlayer"
		model.add_child(player)
	else:
		player = found[0]
	var base := player.get_node(player.root_node) if player.is_inside_tree() else player.get_parent()
	var path := String(base.get_path_to(skeleton))
	var missing := {}
	if not player.has_animation(PREFIX + "Idle"):
		missing[PREFIX + "Idle"] = _idle(model, skeleton, path)
	if not player.has_animation(PREFIX + "Walk"):
		# il ciclo dura quanto serve perché gli zoccoli non scivolino troppo
		var leg := _leg_length(model, skeleton)
		var period := clampf(4.0 * leg * sin(deg_to_rad(WALK_SWING)) / maxf(walk_speed, 0.1), 0.45, 1.5)
		missing[PREFIX + "Walk"] = _gait(model, skeleton, path, period, WALK_SWING, WALK_BEND, WALK_PHASE)
		missing[PREFIX + "Run"] = _gait(model, skeleton, path, 0.5, RUN_SWING, RUN_BEND, RUN_PHASE)
	if not missing.is_empty():
		# una libreria nuova per questa bestia: quelle del file sono condivise tra tutte
		var library := AnimationLibrary.new()
		if player.has_animation_library(&""):
			var shared := player.get_animation_library(&"")
			for n in shared.get_animation_list():
				library.add_animation(n, shared.get_animation(n))
			player.remove_animation_library(&"")
		for n: String in missing:
			library.add_animation(n, missing[n])
		player.add_animation_library(&"", library)
	return player


## La trasformazione dello scheletro nello spazio del modello (che guarda verso −Z).
static func _to_model(model: Node3D, skeleton: Skeleton3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var node: Node3D = skeleton
	while node != model and node != null:
		out = node.transform * out
		node = node.get_parent() as Node3D
	return out


static func _leg_length(model: Node3D, skeleton: Skeleton3D) -> float:
	var up := skeleton.find_bone("BackUpLeg.L")
	if up < 0:
		return 0.3
	return absf((_to_model(model, skeleton) * skeleton.get_bone_global_rest(up).origin).y)


static func _new_clip(length: float) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	return a


## Una traccia di rotazione: `angle.call(t)` = di quanto è girato l'osso rispetto a
## riposo, attorno all'asse `axis` del modello, al momento t (0..1) del ciclo.
static func _turn(a: Animation, model: Node3D, skeleton: Skeleton3D, path: String, bone: int, axis: Vector3, angle: Callable) -> void:
	var x := _to_model(model, skeleton).basis
	var own := (x * skeleton.get_bone_global_rest(bone).basis).orthonormalized().get_rotation_quaternion()
	var parent := skeleton.get_bone_parent(bone)
	var up := Basis.IDENTITY if parent < 0 else skeleton.get_bone_global_rest(parent).basis
	var above := (x * up).orthonormalized().get_rotation_quaternion()
	var track := a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(track, "%s:%s" % [path, skeleton.get_bone_name(bone)])
	for i in KEYS + 1:
		var t := float(i) / KEYS
		var q := above.inverse() * Quaternion(axis, angle.call(t)) * own
		a.rotation_track_insert_key(track, t * a.length, q.normalized())


static func _idle(model: Node3D, skeleton: Skeleton3D, path: String) -> Animation:
	var a := _new_clip(4.0)
	var neck := skeleton.find_bone("Neck")
	if neck >= 0:
		_turn(a, model, skeleton, path, neck, Vector3.RIGHT, func(t: float) -> float: return sin(t * TAU) * 0.07)
	var tail := skeleton.find_bone("Tail1")
	if tail >= 0:
		_turn(a, model, skeleton, path, tail, Vector3.UP, func(t: float) -> float: return sin(t * TAU * 3.0) * 0.18)
	return a


static func _gait(model: Node3D, skeleton: Skeleton3D, path: String, period: float, swing: float, bend: float, phases: Dictionary) -> Animation:
	var a := _new_clip(period)
	var x := _to_model(model, skeleton)
	for leg: String in phases:
		var front := leg.begins_with("Front")
		var side := leg.right(1)
		var prefix := "Front" if front else "Back"
		var up := skeleton.find_bone("%sUpLeg.%s" % [prefix, side])
		var low := skeleton.find_bone("%sLowLeg.%s" % [prefix, side])
		if up < 0 or low < 0:
			continue
		var shift: float = phases[leg]
		var hip := func(t: float) -> float: return sin((t + shift) * TAU) * deg_to_rad(swing)
		# si piega mentre torna avanti: davanti il ginocchio va indietro, dietro il garretto in su
		var knee := func(t: float) -> float:
			return maxf(0.0, cos((t + shift) * TAU)) * deg_to_rad(bend) * (-1.0 if front else 0.7)
		_turn(a, model, skeleton, path, up, Vector3.RIGHT, hip)
		_turn(a, model, skeleton, path, low, Vector3.RIGHT, knee)
		# i modelli di Quaternius hanno il piede attaccato alla radice: segue la zampa
		var foot := skeleton.find_bone("%sFoot.%s" % [prefix, side])
		if foot < 0:
			continue
		var h := x * skeleton.get_bone_global_rest(up).origin
		var k := x * skeleton.get_bone_global_rest(low).origin
		var f := x * skeleton.get_bone_global_rest(foot).origin
		var parent := skeleton.get_bone_parent(foot)
		var to_local := (x * (Transform3D.IDENTITY if parent < 0 else skeleton.get_bone_global_rest(parent))).affine_inverse()
		var track := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(track, "%s:%s" % [path, skeleton.get_bone_name(foot)])
		for i in KEYS + 1:
			var t := float(i) / KEYS
			var u: float = hip.call(t)
			var knee_at := h + (k - h).rotated(Vector3.RIGHT, u)
			var p := knee_at + (f - k).rotated(Vector3.RIGHT, u + knee.call(t))
			a.position_track_insert_key(track, t * period, to_local * p)
		_turn(a, model, skeleton, path, foot, Vector3.RIGHT, func(t: float) -> float: return hip.call(t) + knee.call(t))
	return a
