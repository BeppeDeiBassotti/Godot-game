extends Node3D
## Una "fonte" di oggetti nel mondo: la catasta di legna nel bosco, l'albero di
## mele... Tiene attorno a sé fino a `count` oggetti e ne fa ricomparire uno
## ogni `respawn_hours` ore di gioco quando qualcuno li prende.

@export var item_scene: PackedScene
@export var count: int = 3
## Raggio (m) in cui sparpagliare gli oggetti.
@export var radius: float = 1.5
@export var respawn_hours: float = 6.0

var _spawned: Array[Pickup] = []
var _hours_since_spawn := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if item_scene == null:
		push_warning("%s: manca item_scene" % name)
		return
	for i in count:
		_spawn()
	var clock := get_node_or_null(^"/root/GameClock")
	if clock != null:
		clock.hour_changed.connect(_on_hour_changed)


func _on_hour_changed(_day: int, _hour: int) -> void:
	_hours_since_spawn += 1.0
	# Gli oggetti presi (liberati dalla scena) o portati lontano non contano più.
	_spawned = _spawned.filter(func(p: Pickup) -> bool:
		return is_instance_valid(p) and p.global_position.distance_to(global_position) < radius * 3.0)
	if _spawned.size() < count and _hours_since_spawn >= respawn_hours:
		_spawn()


func _spawn() -> void:
	var p := item_scene.instantiate() as Pickup
	if p == null:
		push_warning("%s: item_scene non è un Pickup" % name)
		return
	add_child(p)
	var angle := _rng.randf() * TAU
	var dist := _rng.randf_range(0.2, radius)
	p.position = Vector3(cos(angle) * dist, 0.25, sin(angle) * dist)
	p.rotation.y = _rng.randf() * TAU
	_spawned.append(p)
	_hours_since_spawn = 0.0
