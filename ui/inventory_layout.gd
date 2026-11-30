class_name InventoryLayout
extends Control
## I pezzi della finestra dell'inventario (pannello, caselle, pulsanti), costruiti
## da codice. Qui non c'è logica: ui/inventory_screen.gd li riempie e collega i
## pulsanti. Tolto da inventory_screen.gd per tenerlo leggibile.

const COLUMNS := 6

## Questo stesso nodo: lo schermo intero, da mostrare o nascondere.
var root: Control
var title: Label
var grid: GridContainer
var slot_buttons: Dictionary = {}  # slot -> Button
var capacity_label: Label
var weight_bar: ProgressBar
var hint_backpack: Label
var detail_title: Label
var detail_text: Label
var status: Label
var btn_main: Button
var btn_off: Button
var btn_back: Button
var btn_drop: Button
var btn_take: Button
var btn_put: Button
var btn_inspect: Button
var btn_copy: Button
var inspector: ItemInspector
## Colonna del contenitore aperto (comodino, baule...).
var container_box: VBoxContainer
var container_label: Label
var container_grid: GridContainer
var container_capacity: Label


func _init() -> void:
	name = "Schermo"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	root = self

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.09, 0.1, 0.94)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	panel.add_child(main)

	title = Label.new()
	title.text = "Inventario"
	title.add_theme_font_size_override("font_size", 20)
	main.add_child(title)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	main.add_child(body)

	# Colonna sinistra: cosa si ha addosso.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)
	var worn := Label.new()
	worn.text = "Addosso"
	worn.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	left.add_child(worn)
	for slot in AgentState.SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		left.add_child(b)
		slot_buttons[slot] = b

	# Colonna destra: le caselle.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	body.add_child(right)
	grid = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	right.add_child(grid)
	weight_bar = ProgressBar.new()
	weight_bar.custom_minimum_size = Vector2(COLUMNS * (InventoryItemView.CELL_SIZE.x + 4), 8)
	weight_bar.show_percentage = false
	right.add_child(weight_bar)
	capacity_label = Label.new()
	right.add_child(capacity_label)
	hint_backpack = Label.new()
	hint_backpack.text = "Trova uno zaino per avere più caselle."
	hint_backpack.add_theme_color_override("font_color", Color(0.7, 0.7, 0.6))
	hint_backpack.add_theme_font_size_override("font_size", 13)
	right.add_child(hint_backpack)

	# Colonna del contenitore aperto (nascosta se non c'è).
	container_box = VBoxContainer.new()
	container_box.add_theme_constant_override("separation", 6)
	body.add_child(container_box)
	container_label = Label.new()
	container_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	container_box.add_child(container_label)
	container_grid = GridContainer.new()
	container_grid.columns = 4
	container_grid.add_theme_constant_override("h_separation", 4)
	container_grid.add_theme_constant_override("v_separation", 4)
	container_box.add_child(container_grid)
	container_capacity = Label.new()
	container_box.add_child(container_capacity)

	main.add_child(HSeparator.new())

	# Dettaglio dell'oggetto selezionato e azioni.
	detail_title = Label.new()
	detail_title.add_theme_font_size_override("font_size", 17)
	main.add_child(detail_title)
	detail_text = Label.new()
	detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_text.custom_minimum_size = Vector2(560, 0)
	detail_text.add_theme_font_size_override("font_size", 13)
	detail_text.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	main.add_child(detail_text)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	main.add_child(actions)
	btn_main = _action_button(actions, "In mano (principale)")
	btn_off = _action_button(actions, "In mano (secondaria)")
	btn_back = _action_button(actions, "Indossa")
	btn_drop = _action_button(actions, "Posa a terra")
	btn_take = _action_button(actions, "Prendi")
	btn_put = _action_button(actions, "Metti dentro")
	btn_inspect = _action_button(actions, "Esamina")
	btn_copy = _action_button(actions, "Fai una copia")

	status = Label.new()
	status.add_theme_color_override("font_color", Color(1.0, 0.75, 0.4))
	main.add_child(status)
	var help := Label.new()
	help.text = "Tab o Esc: chiudi  ·  clic: seleziona  ·  tasto destro: in mano (o prendi dal contenitore)  ·  Esamina: vista 3D"
	help.add_theme_font_size_override("font_size", 12)
	help.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	main.add_child(help)

	inspector = ItemInspector.new()
	root.add_child(inspector)


func _action_button(parent: Control, text: String) -> Button:
	var b := Button.new()
	b.text = text
	parent.add_child(b)
	return b
