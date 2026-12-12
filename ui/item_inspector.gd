class_name ItemInspector
extends Control
## Vista 3D di un oggetto, aperta da "Esamina" nell'inventario: l'oggetto gira
## da solo; trascinando col tasto sinistro lo si ruota, col destro lo si sposta,
## con la rotellina (o + e −) si avvicina o si allontana, doppio clic lo rimette
## dritto. Dietro c'è la visuale del giocatore sfocata. Usa la scena del tipo
## (ItemDefinition.scene_path) in un mondo 3D a parte, così non tocca la scena di
## gioco. Esc, Tab o "Chiudi" la chiude.

signal closed

const VIEW_SIZE := Vector2i(560, 440)
const DRAG_SPEED := 0.01
const PAN_SPEED := 0.0025
const AUTO_SPIN := 0.4  # radianti al secondo quando non lo si tocca
const START_ROTATION := Vector3(0.26, -0.52, 0.0)

var _viewport: SubViewport
var _view: SubViewportContainer
var _pivot: Node3D
var _camera: Camera3D
var _title: Label
var _meta: Label
var _desc: Label
var _distance := 1.0
var _min_distance := 0.2
var _max_distance := 5.0
var _pan := Vector2.ZERO
var _start_distance := 1.0
var _dragging := false
var _panning := false
var _idle := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	add_child(BlurBackdrop.new(0.35))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	center.add_child(row)

	# A sinistra l'oggetto: niente cornice, galleggia sopra lo sfondo sfocato.
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.custom_minimum_size = VIEW_SIZE
	_view.gui_input.connect(_on_view_input)
	row.add_child(_view)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = VIEW_SIZE
	_viewport.msaa_3d = Viewport.MSAA_4X
	_view.add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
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

	# A destra la scheda: nome, categoria e peso, descrizione, comandi.
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(16))
	panel.custom_minimum_size = Vector2(300, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_title = UiStyle.label("", 20, UiStyle.HIGHLIGHT)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)
	_meta = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_meta)
	_desc = UiStyle.label("", 13, UiStyle.TEXT)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_desc)
	box.add_child(HSeparator.new())
	for pair: Array in [["Trascina", "gira"], ["Tasto destro", "sposta"], ["Rotellina", "zoom"], ["Doppio clic", "rimetti dritto"], ["Esc", "chiudi"]]:
		box.add_child(UiStyle.key_hint(pair[0], pair[1], 11))
	var close_button := Button.new()
	close_button.text = "Chiudi"
	close_button.pressed.connect(close)
	box.add_child(close_button)


func _process(delta: float) -> void:
	if not visible:
		return
	_idle += delta
	if not _dragging and _idle > 1.5:
		_pivot.rotate_y(AUTO_SPIN * delta)
	_camera.position = Vector3(_pan.x, _pan.y, _distance)
	_camera.look_at(Vector3(_pan.x, _pan.y, 0.0))


## Mostra il tipo di oggetto `def`; con `item` (l'oggetto vero) la scheda dice
## anche di chi è e com'è messo, visto da `viewer_id`. Restituisce false se non ha una scena.
func show_item(def: ItemDefinition, item: ItemInstance = null, viewer_id: StringName = &"") -> bool:
	_clear()
	var node := ItemIcons.model_of(def)
	if node == null:
		return false
	_pivot.add_child(node)
	_frame(node)
	_title.text = MushroomLore.shown_name(def, WorldState.player_knowledge)
	# guardare un oggetto da vicino (leggere una lettera) è trovarlo: può essere un indizio
	if viewer_id == AgentState.PLAYER_ID:
		WorldState.player_knowledge.found_item(def.id, GameClock.time.total_hours)
	if item != null:
		var lines := InventoryItemView.tooltip(item).split("\n", true, 2)
		_meta.text = lines[1] if lines.size() > 1 else ""
		var parts: PackedStringArray = []
		for part in InventoryItemView.describe(item, viewer_id).split("   "):
			if not part.begins_with("Peso "):  # il peso c'è già nella riga sopra
				parts.append(part)
		_desc.text = "\n\n".join(parts)
	else:
		_meta.text = "%.2f kg" % def.weight
		_desc.text = def.description
	_reset_view()
	visible = true
	return true


func _reset_view() -> void:
	_pivot.rotation = START_ROTATION
	_pan = Vector2.ZERO
	_distance = _start_distance
	_idle = 0.0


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
func _frame(node: Node3D) -> void:
	var box := ItemIcons.model_bounds(node)
	var extent := maxf(box.get_longest_axis_size(), 0.05)
	node.position = -box.get_center()
	_start_distance = extent * 1.7
	_distance = _start_distance
	_min_distance = extent * 0.6
	_max_distance = extent * 6.0


func _zoom(factor: float) -> void:
	_distance = clampf(_distance * factor, _min_distance, _max_distance)
	_idle = 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed():
		return
	var key := event as InputEventKey
	if key.keycode == KEY_PLUS or key.keycode == KEY_KP_ADD or key.keycode == KEY_EQUAL:
		_zoom(0.9)
	elif key.keycode == KEY_MINUS or key.keycode == KEY_KP_SUBTRACT:
		_zoom(1.1)


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_idle = 0.0
			if mb.double_click:
				_reset_view()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_panning = mb.pressed
			_idle = 0.0
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.9)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.1)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			_pivot.rotate_y(mm.relative.x * DRAG_SPEED)
			_pivot.rotation.x = clampf(_pivot.rotation.x + mm.relative.y * DRAG_SPEED, -1.4, 1.4)
			_idle = 0.0
		elif _panning:
			var limit := _start_distance * 0.5
			_pan = (_pan + Vector2(-mm.relative.x, mm.relative.y) * PAN_SPEED * _distance).clamp(Vector2(-limit, -limit), Vector2(limit, limit))
			_idle = 0.0
