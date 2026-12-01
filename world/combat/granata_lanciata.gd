class_name ThrownGrenade
extends RigidBody3D
## Una granata lanciata: rimbalza (corpo fisico) e dopo `weapon.fuse` secondi scoppia
## (Explosion.at). La crea chi lancia (actors/player/hands_weapons.gd) con throw().

const MODEL := "res://assets/modelli/oggetti/granata.glb"

var weapon: WeaponData
var thrower_id: StringName
var _left := 3.0
var _bounces := 0


static func throw(world: Node, pos: Vector3, vel: Vector3, w: WeaponData, thrower: StringName, exclude: PhysicsBody3D = null) -> ThrownGrenade:
	var g := ThrownGrenade.new()
	g.weapon = w
	g.thrower_id = thrower
	g._left = w.fuse
	world.add_child(g)
	g.global_position = pos
	g.linear_velocity = vel
	# gira su sé stessa in avanti, come lanciata col polso
	g.angular_velocity = Vector3(vel.z, 0.0, -vel.x).normalized() * 9.0
	if exclude != null:
		g.add_collision_exception_with(exclude)
	return g


func _ready() -> void:
	mass = 0.4
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	collision_layer = Pickup.ITEM_LAYER
	collision_mask = 1 | Pickup.ITEM_LAYER
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.045
	shape.shape = sphere
	add_child(shape)
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.35
	mat.friction = 0.8
	physics_material_override = mat
	if ResourceLoader.exists(MODEL):
		add_child((load(MODEL) as PackedScene).instantiate())
	body_entered.connect(_on_bounce)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		set_physics_process(false)
		Explosion.at(self, global_position + Vector3.UP * 0.15, weapon, thrower_id, [get_rid()])
		queue_free()


func _on_bounce(_body: Node) -> void:
	_bounces += 1
	if _bounces <= 4 and linear_velocity.length() > 1.0:
		var audio := get_node_or_null(^"/root/Audio")
		if audio != null:
			audio.play_at(&"granata_rimbalzo", global_position, -6.0, 20.0)
