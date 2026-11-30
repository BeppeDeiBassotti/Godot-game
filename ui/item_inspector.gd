class_name ItemInspector
extends Control
## Vista 3D di un oggetto, aperta da "Esamina" nell'inventario: l'oggetto gira
## da solo; trascinando col mouse lo si ruota, con la rotellina si avvicina o
## si allontana. Usa la scena del tipo (ItemDefinition.scene_path) in un mondo
## 3D a parte, così non tocca la scena di gioco. Esc o "Chiudi" la chiude.

signal closed

const VIEW_SIZE := Vector2i(520, 400)
const DRAG_SPEED := 0.01
const AUTO_SPIN := 0.4  # radianti al secondo quando non lo si tocca

var _viewport: SubViewport
var _view: SubViewportContainer
var _pivot: Node3D
var _camera: Camera3D
var _title: Label
var _desc: Label
var _distance := 1.0
var _min_distance := 0.2
var _max_distance := 5.0
var _dragging := false
var _idle := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.09, 0.97)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	box.add_child(_title)

	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.custom_minimum_size = VIEW_SIZE
	_view.gui_input.connect(_on_view_input)
	box.add_child(_view)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.size = VIEW_SIZE
	_viewport.msaa_3d = Viewport.MSAA_4X
	_view.add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.2
	_viewport.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, -150, 0)
	fill.light_energy = 0.4
	_viewport.add_child(fill)
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_camera.near = 0.01
	_viewport.add_child(_camera)

	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(VIEW_SIZE.x, 0)
	_desc.add_theme_font_size_override("font_size", 13)
	_desc.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	box.add_child(_desc)
	var bottom := HBoxContainer.new()
	box.add_child(bottom)
	var help := Label.new()
	help.text = "Trascina per girarlo  ·  rotellina: zoom  ·  Esc: chiudi"
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help.add_theme_font_size_override("font_size", 12)
	help.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	bottom.add_child(help)
	var close_button := Button.new()
	close_button.text = "Chiudi"
	close_button.pressed.connect(close)
	bottom.add_child(close_button)


func _process(delta: float) -> void:
	if not visible:
		return
	_idle += delta
	if not _dragging and _idle > 1.5:
		_pivot.rotate_y(AUTO_SPIN * delta)
	_camera.position = Vector3(0, 0, _distance)
	_camera.look_at(Vector3.ZERO)


## Mostra il tipo di oggetto `def`. Restituisce false se non ha una scena.
func show_item(def: ItemDefinition) -> bool:
	_clear()
	if def == null or def.scene_path == "" or not ResourceLoader.exists(def.scene_path):
		return false
	var scene := load(def.scene_path) as PackedScene
	if scene == null:
		return false
	var node := scene.instantiate()
	# Solo l'immagine: niente script (non deve registrarsi come oggetto del mondo) né fisica.
	node.set_script(null)
	if node is RigidBody3D:
		(node as RigidBody3D).freeze = true
	_pivot.add_child(node)
	_frame(node)
	_title.text = def.display_name
	_desc.text = "%s\nPeso %.2f kg" % [def.description, def.weight] if def.description != "" else "Peso %.2f kg" % def.weight
	_pivot.rotation = Vector3(deg_to_rad(15), deg_to_rad(-30), 0)
	_idle = 0.0
	visible = true
	return true


func close() -> void:
	if not visible:
		return
	visible = false
	_clear()
	closed.emit()


func _clear() -> void:
	for child in _pivot.get_children():
		child.queue_free()


## Centra l'oggetto nel perno e mette la camera alla distanza giusta.
func _frame(node: Node) -> void:
	var box := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var local: Transform3D = (node as Node3D).global_transform.affine_inverse() * m.global_transform if node is Node3D else m.transform
		var b := local * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var extent := maxf(box.get_longest_axis_size(), 0.05)
	if node is Node3D:
		(node as Node3D).position = -box.get_center()
	_distance = extent * 2.2
	_min_distance = extent * 0.8
	_max_distance = extent * 6.0


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_idle = 0.0
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(_distance * 0.9, _min_distance)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(_distance * 1.1, _max_distance)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_pivot.rotate_y(mm.relative.x * DRAG_SPEED)
		_pivot.rotation.x = clampf(_pivot.rotation.x + mm.relative.y * DRAG_SPEED, -1.4, 1.4)
		_idle = 0.0
