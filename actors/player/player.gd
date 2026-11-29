extends Character
## Il giocatore: un Character il cui "cervello" sono tastiera e mouse.
## WASD muoversi, mouse guardarsi intorno, Shift correre, Ctrl accovacciarsi,
## Spazio saltare, E interagire/raccogliere, G posare, Tab inventario, Esc libera il mouse.
## Corpo, inventario e azioni sono gli stessi degli NPC (vedi actors/character/).

signal interacted(target: Node)

@export var mouse_sensitivity := 0.0025
@export var stand_eye_height := 1.6
@export var crouch_eye_height := 1.0

@onready var head: Node3D = $Head
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay

var _locks: Dictionary = {}  # sorgente -> true (es. &"inventario", &"dialogo")


## Blocca i comandi (movimento, visuale, interazione) finché almeno una sorgente
## li tiene bloccati; il mouse è libero per l'interfaccia. Usato da inventario e dialoghi.
func lock_controls(source: StringName, locked: bool) -> void:
	if locked:
		_locks[source] = true
	else:
		_locks.erase(source)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if controls_locked() else Input.MOUSE_MODE_CAPTURED


func controls_locked() -> bool:
	return not _locks.is_empty()


func _ready() -> void:
	super._ready()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Il raggio non deve colpire il proprio corpo.
	interact_ray.add_exception(self)


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked():
		return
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
	elif event.is_action_pressed("drop"):
		drop()


func _physics_process(delta: float) -> void:
	# Il cervello del giocatore: trasforma i tasti in intenzioni per Character.
	if controls_locked():
		move_input = Vector3.ZERO
		wants_sprint = false
		wants_crouch = false
	else:
		var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		move_input = transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
		wants_sprint = Input.is_action_pressed("sprint")
		wants_crouch = Input.is_action_pressed("crouch")
		if Input.is_action_just_pressed("jump"):
			jump()
	super._physics_process(delta)
	var eye := crouch_eye_height if is_crouching else stand_eye_height
	if is_busy():
		eye -= 0.35  # mentre raccoglie si china un po' anche la visuale
	head.position.y = move_toward(head.position.y, eye, delta * 4.0)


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
