class_name AnimalRagdoll
extends Node3D
## La bestia morta che cade come un fantoccio, come gli abitanti (Ragdoll): un pezzo
## rigido per tronco, collo, testa, coda e per ogni mezza zampa, legati da giunti a cono,
## e a ogni passo le ossa dello scheletro copiano i pezzi. Vale per tutte le bestie,
## che hanno ossa con gli stessi nomi.

const TORSO := &"torso"
## I pezzi, genitore prima del figlio: nome -> genitore.
const PARENTS := {
	&"torso": &"", &"Neck": &"torso", &"Head": &"Neck", &"Tail1": &"torso", &"Tail2": &"Tail1",
	&"FrontUpLeg.L": &"torso", &"FrontLowLeg.L": &"FrontUpLeg.L", &"FrontUpLeg.R": &"torso", &"FrontLowLeg.R": &"FrontUpLeg.R",
	&"BackUpLeg.L": &"torso", &"BackLowLeg.L": &"BackUpLeg.L", &"BackUpLeg.R": &"torso", &"BackLowLeg.R": &"BackUpLeg.R",
}
const SWING_DEG := 45.0
## Le zampe cedono di più, se no tengono su il corpo come quattro puntelli.
const LEG_SWING_DEG := 75.0
const TWIST_DEG := 15.0
## Peso per metro cubo delle scatole (le scatole sono più grandi della bestia).
const DENSITY := 500.0
const MIN_SIDE := 0.05
## La spinta che rovescia il tronco (rad/s).
const ROLL := 4.5

var _skeleton: Skeleton3D
var _bodies := {}
## Le ossa nell'ordine in cui si mettono in posa: prima il tronco, poi pezzo per pezzo.
## La prima di ogni pezzo (`_heads`) gira col pezzo ma resta attaccata all'osso di prima
## (`_hook`), così la bestia non si allunga mai anche se la fisica stacca un giunto; le
## altre seguono la prima.
var _order: Array[int] = []
var _heads := {}
var _hook := {}
## Il posto di ogni osso: la prima sul suo pezzo, le altre rispetto alla prima.
var _offset := {}
var _pose := {}


## A quale pezzo appartiene un osso (le ossa senza pezzo proprio vanno col tronco).
static func segment_of(bone: String) -> StringName:
	var n := bone.trim_suffix("_end")
	if n in ["Tail3", "Tail4"]:
		return &"Tail2"
	n = n.replace("Foot.", "LowLeg.")
	return StringName(n) if PARENTS.has(StringName(n)) else TORSO


## Costruisce i pezzi dalla posa di adesso. `velocity` spinge tutta la bestia, `kick` va
## in più al pezzo più vicino a `point` (dove è arrivato il colpo).
func build(model: Node3D, velocity: Vector3, point: Vector3, kick: Vector3) -> bool:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return false
	_skeleton = skeletons[0]
	for p: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		p.stop()
		p.active = false
	# gli assi della bestia (senza la scala del modello): le scatole stanno dritte con lei
	var basis_now := model.global_basis.orthonormalized()
	var points := _skin_points(model, basis_now)
	for segment: StringName in PARENTS:
		var bone := _skeleton.find_bone("Body" if segment == TORSO else String(segment))
		if bone < 0 or not points.has(segment):
			continue
		var origin := (_skeleton.global_transform * _skeleton.get_bone_global_pose(bone)).origin
		var cloud: PackedVector3Array = points[segment]
		var box := AABB(basis_now.inverse() * origin, Vector3.ZERO)
		var first := true
		for p in cloud:
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
		var local := box.get_center() - basis_now.inverse() * origin
		var body := RigidBody3D.new()
		body.top_level = true
		body.collision_layer = Ragdoll.LAYER
		body.collision_mask = 1
		body.linear_damp = 0.3
		body.angular_damp = 3.0
		body.continuous_cd = true
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (box.size * 0.85).max(Vector3.ONE * MIN_SIDE)
		shape.shape = bs
		shape.position = local
		body.add_child(shape)
		add_child(body)
		body.global_transform = Transform3D(basis_now, origin)
		body.linear_velocity = velocity
		# un pezzo leggerissimo schiacciato da uno pesante scappa via: non troppo sbilanciati
		var lightest: float = (_bodies[TORSO] as RigidBody3D).mass * 0.05 if _bodies.has(TORSO) else 0.3
		body.mass = clampf(bs.size.x * bs.size.y * bs.size.z * DENSITY, lightest, 300.0)
		for other: RigidBody3D in _bodies.values():
			body.add_collision_exception_with(other)
		var parent: StringName = PARENTS[segment]
		if _bodies.has(parent):
			_link(_bodies[parent], body, local, LEG_SWING_DEG if String(segment).contains("Leg") else SWING_DEG)
		_bodies[segment] = body
	if not _bodies.has(TORSO):
		return false
	_map_bones()
	var best: RigidBody3D = _bodies[TORSO]
	for b: RigidBody3D in _bodies.values():
		if (b.get_child(0) as Node3D).global_position.distance_to(point) < (best.get_child(0) as Node3D).global_position.distance_to(point):
			best = b
	best.linear_velocity += kick
	# e si rovescia su un fianco, dalla parte in cui va il colpo, invece di restare in piedi sulle zampe
	var side := -1.0 if kick.dot(basis_now.x) > 0.0 else 1.0
	(_bodies[TORSO] as RigidBody3D).angular_velocity = basis_now.z * side * ROLL
	return true


func torso_position() -> Vector3:
	return (_bodies[TORSO] as RigidBody3D).global_position if _bodies.has(TORSO) else global_position


func piece_count() -> int:
	return _bodies.size()


## I vertici del modello nella posa di adesso, divisi per pezzo, negli assi della bestia.
func _skin_points(model: Node3D, basis_now: Basis) -> Dictionary:
	var out := {}
	var back := basis_now.inverse()
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null:
			continue
		var skin := mi.skin
		var bones: Array[int] = []
		var at: Array[Transform3D] = []
		for i in skin.get_bind_count():
			var b := skin.get_bind_bone(i)
			if b < 0:
				b = _skeleton.find_bone(skin.get_bind_name(i))
			bones.append(b)
			at.append(_skeleton.global_transform * _skeleton.get_bone_global_pose(b) * skin.get_bind_pose(i))
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			if vertices.is_empty() or binds.is_empty():
				continue
			@warning_ignore("integer_division")
			var per := binds.size() / vertices.size()
			for v in vertices.size():
				var top := 0
				for k in range(1, per):
					if weights[v * per + k] > weights[v * per + top]:
						top = k
				var bind := binds[v * per + top]
				var segment := segment_of(_skeleton.get_bone_name(bones[bind]))
				if not out.has(segment):
					out[segment] = PackedVector3Array()
				var cloud: PackedVector3Array = out[segment]
				cloud.append(back * (at[bind] * vertices[v]))
				out[segment] = cloud
	return out


func _map_bones() -> void:
	var by_segment := {}
	var queue: Array[int] = []
	queue.assign(Array(_skeleton.get_parentless_bones()))
	while not queue.is_empty():
		var bone: int = queue.pop_front()
		queue.append_array(Array(_skeleton.get_bone_children(bone)))
		var segment := segment_of(_skeleton.get_bone_name(bone))
		# se il pezzo non c'è (niente vertici suoi), l'osso va col genitore del pezzo
		while not _bodies.has(segment):
			segment = PARENTS[segment]
		if not by_segment.has(segment):
			by_segment[segment] = []
		by_segment[segment].append(bone)
	for segment: StringName in PARENTS:
		if not by_segment.has(segment):
			continue
		var bones: Array = by_segment[segment]
		var head := _skeleton.find_bone("Body" if segment == TORSO else String(segment))
		bones.erase(head)
		bones.push_front(head)
		var body: RigidBody3D = _bodies[segment]
		var at := _skeleton.global_transform * _skeleton.get_bone_global_pose(head)
		for bone: int in bones:
			_order.append(bone)
			_heads[bone] = head
			_offset[bone] = (body.global_transform if bone == head else at).affine_inverse() \
					* _skeleton.global_transform * _skeleton.get_bone_global_pose(bone)
		if segment != TORSO:
			var parent := _skeleton.get_bone_parent(head)
			_hook[head] = [parent, (_skeleton.global_transform * _skeleton.get_bone_global_pose(parent)).affine_inverse() * at.origin]


func _physics_process(_delta: float) -> void:
	if _skeleton == null:
		return
	var inverse := _skeleton.global_transform.affine_inverse()
	for bone in _order:
		var head: int = _heads[bone]
		var at: Transform3D
		if bone == head:
			var segment := segment_of(_skeleton.get_bone_name(head))
			at = (_bodies[segment] as RigidBody3D).global_transform * (_offset[bone] as Transform3D)
			if _hook.has(head):
				at.origin = (_pose[_hook[head][0]] as Transform3D) * (_hook[head][1] as Vector3)
		else:
			at = (_pose[head] as Transform3D) * (_offset[bone] as Transform3D)
		_pose[bone] = at
		_skeleton.set_bone_global_pose(bone, inverse * at)


## Giunto a cono all'attacco del figlio, con l'asse lungo il pezzo.
func _link(parent: RigidBody3D, child: RigidBody3D, center: Vector3, swing: float) -> void:
	var joint := ConeTwistJoint3D.new()
	add_child(joint)
	var axis := child.global_basis * center
	if axis.length() < 0.01:
		axis = child.global_basis.y
	axis = axis.normalized()
	var up := Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	var z := axis.cross(up).normalized()
	joint.global_transform = Transform3D(Basis(axis, z.cross(axis), z), child.global_position)
	joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(swing))
	joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(TWIST_DEG))
	joint.node_a = joint.get_path_to(parent)
	joint.node_b = joint.get_path_to(child)
	joint.exclude_nodes_from_collision = true
