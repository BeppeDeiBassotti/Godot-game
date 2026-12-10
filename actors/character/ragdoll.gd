class_name Ragdoll
extends Node3D
## Il corpo che cade da morto: un pezzo rigido (RigidBody3D) per ogni giuntura
## dell'omino low-poly (CharacterModel), legati da giunti a cono, e ogni fotogramma le
## giunture del modello copiano i pezzi. Lo crea Character.start_ragdoll() quando
## muore; il corpo (CharacterBody3D) smette di camminare e segue il bacino, così la
## posizione del cadavere (WorldState.corpses, il salvataggio, il mirino) resta giusta.
## Trascinare: pull() tira il busto verso un punto (il giocatore che lo tiene con E).

## Le giunture che diventano pezzi rigidi, genitore prima del figlio.
const BONES: Array[StringName] = [&"Hips", &"Spine", &"Head", &"ShoulderL", &"ElbowL",
		&"ShoulderR", &"ElbowR", &"LegL", &"KneeL", &"LegR", &"KneeR"]
## Livello fisico dei pezzi: urtano il mondo (livello 1) ma non i personaggi.
const LAYER := 256
## Massa totale del corpo (kg), divisa tra i pezzi secondo il volume.
const MASS := 70.0
## Quanto può piegarsi una giuntura (gradi) e girare su sé stessa.
const SWING_DEG := 55.0
const TWIST_DEG := 25.0
## Trascinare: quanto forte il busto insegue la presa (1/s) e la velocità massima (m/s).
const PULL := 7.0
const PULL_MAX := 3.5

var _model: Node3D
var _joints: Array[Node3D] = []
var _bodies: Array[RigidBody3D] = []
var _scales: Array[Vector3] = []


## Costruisce i pezzi dalla posa attuale del modello; `velocity` = la spinta del colpo.
func build(model: Node3D, velocity: Vector3) -> void:
	_model = model
	var anim := model.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if anim != null:
		anim.stop()
		anim.active = false
	var by_name := {}
	var volumes: Array[float] = []
	for bone in BONES:
		var j := model.find_child(String(bone), true, false) as Node3D
		if j == null:
			continue
		var gt := j.global_transform
		var sc := gt.basis.get_scale()
		var box := _segment_box(j)
		var body := RigidBody3D.new()
		body.top_level = true
		body.collision_layer = LAYER
		body.collision_mask = 1
		body.linear_damp = 0.3
		body.angular_damp = 2.0
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (box.size * sc).max(Vector3.ONE * 0.06)
		shape.shape = bs
		shape.position = box.get_center() * sc
		body.add_child(shape)
		add_child(body)
		body.global_transform = Transform3D(gt.basis.orthonormalized(), gt.origin)
		body.linear_velocity = velocity
		_joints.append(j)
		_bodies.append(body)
		_scales.append(sc)
		volumes.append(bs.size.x * bs.size.y * bs.size.z)
		by_name[bone] = body
		var parent := _parent_body(j, by_name)
		if parent != null:
			_link(parent, body, box.get_center() * sc)
	for a in _bodies.size():
		for b in range(a + 1, _bodies.size()):
			_bodies[a].add_collision_exception_with(_bodies[b])
	var total := 0.0
	for v in volumes:
		total += v
	for i in _bodies.size():
		_bodies[i].mass = maxf(MASS * volumes[i] / maxf(total, 0.001), 1.0)


## Dove sta il bacino (per il corpo che lo segue).
func hips_position() -> Vector3:
	return _bodies[0].global_position if not _bodies.is_empty() else global_position


## Il corpo disteso come segmento, dalla testa alle ginocchia: serve al mirino del
## giocatore per trovare il morto ovunque lo guardi (Player._npc_in_aim).
func span() -> Array[Vector3]:
	var head := hips_position()
	var knees := Vector3.ZERO
	var n := 0
	for i in _joints.size():
		match _joints[i].name:
			&"Head":
				head = _bodies[i].global_position
			&"KneeL", &"KneeR":
				knees += _bodies[i].global_position
				n += 1
	return [head, knees / n if n > 0 else hips_position()]


## Tira il busto verso `point` (chi trascina). Chiamata a ogni fotogramma di fisica.
func pull(point: Vector3) -> void:
	var torso := _bodies[1] if _bodies.size() > 1 else (_bodies[0] if not _bodies.is_empty() else null)
	if torso == null:
		return
	var v := (point - torso.global_position) * PULL
	torso.linear_velocity = v.limit_length(PULL_MAX)


func _physics_process(_delta: float) -> void:
	for i in _bodies.size():
		var b := _bodies[i]
		_joints[i].global_transform = Transform3D(b.global_basis.scaled_local(_scales[i]), b.global_position)


## La scatola dei pezzi di mesh appesi direttamente alla giuntura (nel suo spazio).
func _segment_box(j: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in j.get_children():
		var m := c as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		var b := m.transform * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(Vector3(-0.05, -0.15, -0.05), Vector3(0.1, 0.15, 0.1))
	return box


## Il pezzo della giuntura genitore più vicina già costruita.
func _parent_body(j: Node3D, by_name: Dictionary) -> RigidBody3D:
	var p := j.get_parent()
	while p != null and p != _model:
		if by_name.has(StringName(p.name)):
			return by_name[StringName(p.name)]
		p = p.get_parent()
	return null


## Giunto a cono all'attacco del figlio, con l'asse lungo il pezzo (verso `center`).
func _link(parent: RigidBody3D, child: RigidBody3D, center: Vector3) -> void:
	var joint := ConeTwistJoint3D.new()
	add_child(joint)
	var axis := child.global_basis * center
	if axis.length() < 0.01:
		axis = child.global_basis.y
	axis = axis.normalized()
	var up := Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	var z := axis.cross(up).normalized()
	joint.global_transform = Transform3D(Basis(axis, z.cross(axis), z), child.global_position)
	joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(SWING_DEG))
	joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(TWIST_DEG))
	joint.node_a = joint.get_path_to(parent)
	joint.node_b = joint.get_path_to(child)
	joint.exclude_nodes_from_collision = true
