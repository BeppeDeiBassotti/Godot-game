class_name ItemIcons
extends Node
## Le icone degli oggetti, fotografate dai loro modelli 3D (ItemDefinition.scene_path)
## la prima volta che servono, una per fotogramma, in un mondo 3D a parte con lo
## sfondo trasparente. Restano in memoria per tutta la partita. Un oggetto nuovo
## ha la sua icona da solo: non ci sono immagini da disegnare o rigenerare.
##
## Uso: ItemIcons.get_icon(tree, definizione) dà la texture, oppure null se non è
## ancora pronta; quando lo diventa, il nodo emette icon_ready(item_id).
## Senza schermo (test, CI headless) non fotografa niente e restituisce sempre null:
## le caselle mostrano allora l'iniziale del nome.

signal icon_ready(item_id: StringName)

const SIZE := 128
## Da che parte si guarda l'oggetto nell'icona (come nella vista 3D).
const ANGLE := Vector3(deg_to_rad(18.0), deg_to_rad(-35.0), 0.0)

static var _instance: ItemIcons
static var _cache: Dictionary = {}  # item_id -> Texture2D (o null se non si può fare)

var _queue: Array[ItemDefinition] = []
var _current: ItemDefinition
var _frames_left := 0
var _viewport: SubViewport
var _pivot: Node3D
var _camera: Camera3D


## Il nodo unico delle icone (lo crea la prima volta, sotto la radice dell'albero).
static func shared(tree: SceneTree) -> ItemIcons:
	if _instance == null or not is_instance_valid(_instance):
		_instance = ItemIcons.new()
		_instance.name = "IconeOggetti"
		tree.root.add_child.call_deferred(_instance)
	return _instance


## L'icona del tipo di oggetto, o null se non c'è (ancora).
static func get_icon(tree: SceneTree, def: ItemDefinition) -> Texture2D:
	if def == null or tree == null:
		return null
	if _cache.has(def.id):
		return _cache[def.id]
	if not can_render():
		return null
	shared(tree)._enqueue(def)
	return null


## L'icona se è già pronta, senza chiederla.
static func cached(def: ItemDefinition) -> Texture2D:
	return _cache.get(def.id) if def != null else null


## Vero se c'è un vero schermo su cui disegnare.
static func can_render() -> bool:
	return DisplayServer.get_name() != "headless"


## Il riquadro che contiene tutte le mesh di un modello, nelle coordinate del modello.
## Lo usano le icone e la vista 3D per inquadrare l'oggetto.
static func model_bounds(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var local := _transform_in(node, m) * m.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box


## Una copia "solo immagine" della scena di un oggetto: niente script né fisica,
## così non si registra come oggetto del mondo. null se il tipo non ha una scena.
static func model_of(def: ItemDefinition) -> Node3D:
	if def == null or def.scene_path == "" or not ResourceLoader.exists(def.scene_path):
		return null
	var scene := load(def.scene_path) as PackedScene
	if scene == null:
		return null
	var node := scene.instantiate()
	if node.has_method(&"shape_for") and node.get_node_or_null(^"Forma") == null:
		node.call(&"shape_for", def)  # scena condivisa (i vestiti): il modello lo fa il tipo
	node.set_script(null)
	if node is RigidBody3D:
		(node as RigidBody3D).freeze = true
	if not node is Node3D:
		node.free()
		return null
	return node as Node3D


static func _transform_in(root: Node, child: Node3D) -> Transform3D:
	var t := child.transform
	var p := child.get_parent()
	while p != null and p != root:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 0.7
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 1.1
	_viewport.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -150, 0)
	fill.light_energy = 0.35
	_viewport.add_child(fill)
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.near = 0.01
	_viewport.add_child(_camera)


func _enqueue(def: ItemDefinition) -> void:
	if def == _current or _queue.has(def):
		return
	_queue.append(def)


func _process(_delta: float) -> void:
	if _current != null:
		_frames_left -= 1
		if _frames_left <= 0:
			_finish()
		return
	if _queue.is_empty():
		return
	_current = _queue.pop_front()
	var node := model_of(_current)
	if node == null:
		_cache[_current.id] = null
		_current = null
		return
	_pivot.rotation = ANGLE
	_pivot.add_child(node)
	var box := model_bounds(node)
	node.position = -box.get_center()
	# abbastanza lontano da farci stare la diagonale del modello, con un po' di margine
	var radius := maxf(box.size.length() * 0.5, 0.03)
	_camera.position = Vector3(0, 0, radius / tan(deg_to_rad(_camera.fov * 0.5)) * 1.05)
	_camera.look_at(Vector3.ZERO)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_frames_left = 2


func _finish() -> void:
	var image := _viewport.get_texture().get_image()
	var tex: Texture2D = null
	if image != null and not image.is_empty():
		tex = ImageTexture.create_from_image(image)
	_cache[_current.id] = tex
	var done: StringName = _current.id
	for child in _pivot.get_children():
		child.queue_free()
	_current = null
	icon_ready.emit(done)
