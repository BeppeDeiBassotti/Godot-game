class_name Explosion
extends RefCounted
## Un'esplosione nel mondo (razzo, granata; in futuro bombole e mine). Solo il corpo:
## cerca chi c'è nel raggio, controlla che non sia dietro un muro e passa ogni colpo
## dalla porta unica take_hit (R6); quanto fa male lo dice BlastRules dai numeri
## dell'arma (WeaponData). Poi luce, particelle a pixel, suono, vista che trema e il
## botto che il paese sente (WorldState.report_shot).

## Altezza del "centro" di un corpo sopra i suoi piedi, per mirare il colpo al busto.
const BODY_CENTER := 1.0


static func at(world: Node3D, pos: Vector3, weapon: WeaponData, attacker_id: StringName, exclude: Array[RID] = []) -> void:
	if world == null or not world.is_inside_tree() or weapon == null:
		return
	var space := world.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = weapon.blast_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), pos)
	query.collide_with_areas = false
	query.exclude = exclude
	var seen := {}
	for r: Dictionary in space.intersect_shape(query, 64):
		var body := r.collider as Node3D
		if body == null or seen.has(body.get_instance_id()):
			continue
		seen[body.get_instance_id()] = true
		_hit(space, body, pos, weapon, attacker_id)
	_effects(world, pos, weapon)
	var world_state := world.get_node_or_null(^"/root/WorldState")
	if world_state != null:
		world_state.report_shot(attacker_id, pos, weapon.noise_radius, true)


static func _hit(space: PhysicsDirectSpaceState3D, body: Node3D, pos: Vector3, weapon: WeaponData, attacker_id: StringName) -> void:
	var center := body.global_position + (Vector3.UP * BODY_CENTER if body is CharacterBody3D else Vector3.ZERO)
	var dist := pos.distance_to(center)
	var falloff := BlastRules.falloff(dist, weapon.blast_radius)
	if falloff <= 0.0 or not _in_sight(space, pos, center, body):
		return
	var dir := (center - pos).normalized() if dist > 0.01 else Vector3.UP
	if body.has_method(&"take_hit"):
		body.take_hit(BlastRules.damage_at(dist, weapon.blast_radius, weapon.blast_damage), center, dir, weapon.item_id, attacker_id)
	if body is CharacterBody3D:
		(body as CharacterBody3D).velocity += (dir + Vector3.UP * 0.6).normalized() * BlastRules.push_at(dist, weapon.blast_radius)
	elif body is RigidBody3D:
		var rb := body as RigidBody3D
		rb.apply_central_impulse((dir + Vector3.UP * 0.5).normalized() * BlastRules.IMPULSE * falloff * maxf(rb.mass, 0.2))


## Un muro tra l'esplosione e il bersaglio lo protegge.
static func _in_sight(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, body: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var hit := space.intersect_ray(q)
	return hit.is_empty() or hit.collider == body


static func _effects(world: Node3D, pos: Vector3, weapon: WeaponData) -> void:
	var root := world.get_tree().current_scene
	if root == null:
		root = world
	var k := clampf(weapon.blast_radius / 6.0, 0.6, 1.6)
	PixelFx.burst(root, pos, Vector3.UP, &"esplosione", false, k)
	PixelFx.burst(root, pos, Vector3.UP, &"detriti", false, k)
	PixelFx.burst(root, pos + Vector3.UP * 0.5, Vector3.UP, &"fumo", false, k)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.35)
	light.light_energy = 9.0
	light.omni_range = weapon.blast_radius * 3.0
	root.add_child(light)
	light.global_position = pos + Vector3.UP
	var t := light.create_tween()
	t.tween_property(light, "light_energy", 0.0, 0.45)
	t.tween_callback(light.queue_free)
	var audio := world.get_node_or_null(^"/root/Audio")
	if audio != null:
		audio.play_at(&"esplosione", pos, 4.0, 400.0, 0.1)
	# chi guarda (le mani del giocatore) sente tremare la vista
	for hands: Node in world.get_tree().get_nodes_in_group(&"mani"):
		if hands.has_method(&"shake") and hands is Node3D:
			hands.shake(BlastRules.shake_at((hands as Node3D).global_position.distance_to(pos), weapon.blast_radius))
