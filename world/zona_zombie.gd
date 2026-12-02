class_name ZombieZone
extends Node3D
## La zona lontana dal paese dove girano gli zombie (release 0.3). Mette `count`
## zombie in punti a caso entro `radius` metri (a terra, trovata con un raggio dall'alto),
## un cartello all'ingresso, e quando uno muore ne fa arrivare un altro dopo
## ZombieData.respawn_seconds, lontano dal giocatore. Gli abitanti non ci vengono: non
## è un luogo (nessun PlaceMarker) e nessuna azione ci porta.
## Quando il regista lo chiede (evento zombie_in_paese, segnale Director.zombie_sent)
## ne manda uno in più giù verso il paese: uno scorridore (Zombie.raider) che parte a
## metà strada, gira in piazzetta e all'alba torna su. Non viene rimpiazzato.

const ZOMBIE_SCENE := preload("res://actors/zombie/zombie.tscn")
## Un nuovo zombie non compare più vicino di così al giocatore.
const SPAWN_AWAY_FROM_PLAYER := 30.0
## Lo scorridore parte da questo punto della strada tra la zona e la meta (0 = zona).
const RAID_START := 0.55
## Ora del giorno in cui uno scorridore torna nel bosco, al più tardi.
const RAID_DAWN := 6.0

@export var count := 8
@export var radius := 30.0
@export var data: ZombieData
## Dove mettere il cartello (relativo al centro) e da che parte guarda.
@export var sign_offset := Vector3(24.0, 0.0, 28.0)

var _rng := RandomNumberGenerator.new()
var _made := 0


func _ready() -> void:
	if data == null:
		data = ZombieData.load_default()
	_rng.seed = 7419
	await get_tree().physics_frame
	await get_tree().physics_frame
	_build_sign()
	for i in count:
		_spawn()
	var director := get_node_or_null(^"/root/Director")
	if director != null:
		director.zombie_sent.connect(send_raider)


## Manda uno zombie giù fino al luogo `place` per `hours` ore di gioco (non oltre l'alba).
func send_raider(place: StringName, hours: float) -> Zombie:
	var target := WorldState.place_position(place, Vector3.ZERO)
	_made += 1
	var z: Zombie = ZOMBIE_SCENE.instantiate()
	z.character_id = data.body_id(_made)
	z.data = data
	z.raider = true
	z.raid_target = target
	z.zone_home = global_position
	z.home = target
	var now: float = GameClock.time.total_hours
	var to_dawn := fposmod(RAID_DAWN - fposmod(now, 24.0), 24.0)
	z.leave_at = now + minf(hours, to_dawn)
	get_parent().add_child(z)
	z.global_position = _ground(global_position.lerp(target, RAID_START)) + Vector3.UP * 0.1
	z.look_at(Vector3(target.x, z.global_position.y, target.z), Vector3.UP)
	return z


func _spawn() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var pos := Vector3.ZERO
	for attempt in 12:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * radius
		pos = _ground(global_position + Vector3(cos(a) * r, 0.0, sin(a) * r))
		if player == null or pos.distance_to(player.global_position) > SPAWN_AWAY_FROM_PLAYER:
			break
	_made += 1
	var z: Zombie = ZOMBIE_SCENE.instantiate()
	z.character_id = data.body_id(_made)
	z.data = data
	z.home = global_position
	z.roam_radius = radius
	z.died.connect(_on_died)
	get_parent().add_child(z)
	z.global_position = pos + Vector3.UP * 0.1
	z.rotation.y = _rng.randf() * TAU


func _on_died(_z: Zombie) -> void:
	await get_tree().create_timer(data.respawn_seconds).timeout
	if is_inside_tree():
		_spawn()


## Il punto a terra sotto `p` (raggio dall'alto); se non trova niente, la quota della zona.
func _ground(p: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, global_position.y + 120.0, p.z), Vector3(p.x, global_position.y - 120.0, p.z))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	return hit.position if not hit.is_empty() else Vector3(p.x, global_position.y, p.z)


## Un palo con una tavola e la scritta, sulla strada che arriva dal paese.
func _build_sign() -> void:
	var base := _ground(global_position + sign_offset)
	var root := Node3D.new()
	root.name = "Cartello"
	add_child(root)
	root.global_position = base
	root.look_at(Vector3(0.0, base.y, 0.0), Vector3.UP)  # verso il paese
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.25, 0.15)
	var post := MeshInstance3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.12, 2.2, 0.12)
	post.mesh = post_mesh
	post.material_override = wood
	post.position = Vector3(0, 1.1, 0)
	root.add_child(post)
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(1.6, 0.7, 0.06)
	board.mesh = board_mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.55, 0.42, 0.26)
	board.material_override = paint
	board.position = Vector3(0, 1.85, -0.08)
	root.add_child(board)
	var label := Label3D.new()
	label.text = "NON PROSEGUIRE\nquelli che c'erano\nnon sono più loro"
	label.font_size = 40
	# piccola abbastanza da restare dentro la tavola (1,6 × 0,7 m), con un margine
	label.pixel_size = 0.003
	label.modulate = Color(0.6, 0.06, 0.05)
	label.outline_size = 0
	label.double_sided = false  # da dietro la tavola è vuota, non scritta a specchio
	label.position = Vector3(0, 1.85, -0.115)
	label.rotation.y = PI
	root.add_child(label)
