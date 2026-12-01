class_name RocketProjectile
extends Node3D
## Un razzo in volo: va dritto (con un filo di caduta), lascia la scia a pixel e
## scoppia contro la prima cosa che tocca o a fine gittata (Explosion.at).
## Lo crea chi spara (actors/player/hands_weapons.gd) con launch().

const MODEL := "res://assets/modelli/oggetti/razzo.glb"
## Caduta in m/s² (poca: è un razzo a propulsione).
const DROP := 2.0

var weapon: WeaponData
var shooter_id: StringName
var velocity := Vector3.ZERO
var _travelled := 0.0
var _exclude: Array[RID] = []
var _trail: CPUParticles3D
var _done := false


## Mette il razzo nel mondo in `pos`, diretto verso `dir`.
static func launch(world: Node, pos: Vector3, dir: Vector3, w: WeaponData, shooter: StringName, exclude: Array[RID]) -> RocketProjectile:
	var r := RocketProjectile.new()
	r.weapon = w
	r.shooter_id = shooter
	r.velocity = dir.normalized() * w.projectile_speed
	r._exclude = exclude
	world.add_child(r)
	r.global_position = pos
	r.look_at(pos + dir, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.FORWARD)
	return r


func _ready() -> void:
	if ResourceLoader.exists(MODEL):
		var model := (load(MODEL) as PackedScene).instantiate() as Node3D
		# il modello del razzo di scorta è coricato lungo X con la punta verso −X
		model.rotation.y = -PI / 2.0
		add_child(model)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.3)
	light.light_energy = 2.0
	light.omni_range = 4.0
	light.position = Vector3(0, 0, 0.4)
	add_child(light)
	_trail = PixelFx.trail(self)
	_trail.position = Vector3(0, 0, 0.35)


func _physics_process(delta: float) -> void:
	if _done:
		return
	velocity.y -= DROP * delta
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = _exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		_explode(hit.position + (hit.normal as Vector3) * 0.2)
		return
	global_position = to
	if velocity.length() > 0.1:
		look_at(to + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.99 else Vector3.FORWARD)
	_travelled += velocity.length() * delta
	if _travelled >= weapon.range_m:
		_explode(global_position)


func _explode(pos: Vector3) -> void:
	_done = true
	PixelFx.stop_trail(_trail)
	Explosion.at(self, pos, weapon, shooter_id)
	queue_free()
