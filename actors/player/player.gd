extends CharacterBody3D
## Controller in prima persona minimale: WASD, mouse, corsa, accovacciarsi,
## salto e interazione (E) con tutto ciò che ha un metodo interact(player).
## Esc libera il mouse, un clic lo ricattura.

signal interacted(target: Node)

@export var walk_speed := 3.5
@export var sprint_speed := 6.0
@export var crouch_speed := 1.8
@export var jump_velocity := 4.2
@export var mouse_sensitivity := 0.0025
@export var stand_height := 1.6
@export var crouch_height := 1.0

@onready var head: Node3D = $Head
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var is_crouching := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact"):
		_try_interact()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching:
		velocity.y = jump_velocity

	is_crouching = Input.is_action_pressed("crouch")
	var target_height := crouch_height if is_crouching else stand_height
	head.position.y = move_toward(head.position.y, target_height, delta * 4.0)

	var speed := walk_speed
	if is_crouching:
		speed = crouch_speed
	elif Input.is_action_pressed("sprint"):
		speed = sprint_speed

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
	move_and_slide()


## Rumore che fa il giocatore (0..1): servirà alla percezione degli NPC.
func noise_level() -> float:
	if is_crouching:
		return 0.2
	if Input.is_action_pressed("sprint"):
		return 1.0
	return 0.5


## Ciò che il giocatore sta guardando (entro la portata del raggio), o null.
func looked_at() -> Node:
	if interact_ray.is_colliding():
		return interact_ray.get_collider()
	return null


func _try_interact() -> void:
	var target := looked_at()
	if target != null and target.has_method("interact"):
		target.interact(self)
		interacted.emit(target)
