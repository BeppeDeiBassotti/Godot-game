class_name ItemCell
extends Control
## Una casella con un oggetto (o vuota): icona, tasto, quantità o colpi, usura.
## La usano la barra rapida in gioco (ui/hud.gd) e l'inventario. Sa farsi
## trascinare e ricevere un oggetto, ma cosa succede lo decide `handler`
## (ui/inventory_screen.gd), che deve avere:
##   cell_can_drop(cell, data) -> bool, cell_drop(cell, data), cell_clicked(cell, event).

const SIZE := Vector2(56, 56)
const BIG := Vector2(64, 64)

var item: ItemInstance
## Dove sta la casella: &"griglia", &"barra", &"mano_principale", &"mano_secondaria",
## &"schiena", &"contenitore". `index` è la posizione nella sua zona.
var zone: StringName = &""
var index := -1
var handler: Object

var _icon: TextureRect
var _letter: Label
var _key: Label
var _count: Label
var _wear: ProgressBar
var _style: StyleBoxFlat
var _selected := false


func _init(p_size := SIZE) -> void:
	custom_minimum_size = p_size
	size = p_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_style = StyleBoxFlat.new()
	_style.bg_color = UiStyle.CELL
	_style.border_color = UiStyle.EDGE
	_style.set_border_width_all(1)
	_style.set_corner_radius_all(4)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", _style)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_icon = TextureRect.new()
	_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 6
	_icon.offset_top = 6
	_icon.offset_right = -6
	_icon.offset_bottom = -6
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_letter = _corner_label(22, UiStyle.TEXT, Control.PRESET_FULL_RECT)
	_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_key = _corner_label(10, UiStyle.TEXT_DIM, Control.PRESET_TOP_LEFT)
	_key.position = Vector2(4, 1)
	_count = _corner_label(11, UiStyle.TEXT, Control.PRESET_FULL_RECT)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_count.offset_right = -4
	_count.offset_bottom = -1
	_wear = UiStyle.bar(UiStyle.WEAR, 3.0)
	_wear.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_wear.offset_left = 5
	_wear.offset_right = -5
	_wear.offset_top = -6
	_wear.offset_bottom = -3
	_wear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wear)


func _corner_label(font_size: int, color: Color, preset: Control.LayoutPreset) -> Label:
	var l := UiStyle.label("", font_size, color)
	l.set_anchors_preset(preset)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	add_child(l)
	return l


## Mostra l'oggetto (null = casella vuota). `count` > 1 lo scrive in basso a destra,
## `extra` (es. "8/16" dei colpi) ha la precedenza.
func show_item(p_item: ItemInstance, count := 1, extra := "") -> void:
	item = p_item
	var def := item.definition if item != null else null
	_style.bg_color = InventoryItemView.color_for(item) if item != null else UiStyle.CELL
	var tex := ItemIcons.get_icon(get_tree(), def) if is_inside_tree() else ItemIcons.cached(def)
	_icon.texture = tex
	_letter.text = item.display_name.substr(0, 1).to_upper() if item != null and tex == null else ""
	_count.text = extra if extra != "" else (str(count) if count > 1 else "")
	_wear.visible = item != null and item.condition < 99.5
	if _wear.visible:
		_wear.value = item.condition
	tooltip_text = InventoryItemView.tooltip(item) if item != null and handler != null else ""


func set_key(text: String) -> void:
	_key.text = text


## Evidenziata (oggetto in mano, selezione della barra).
func set_selected(on: bool) -> void:
	_selected = on
	_style.border_color = UiStyle.HIGHLIGHT if on else UiStyle.EDGE
	_style.set_border_width_all(2 if on else 1)


## Tratteggio giallo mentre ci passa sopra un oggetto trascinato che può entrare.
func set_drop_hint(on: bool) -> void:
	if on:
		_style.border_color = UiStyle.HIGHLIGHT
		_style.set_border_width_all(1)
	else:
		set_selected(_selected)


## Ricarica l'icona quando ItemIcons l'ha appena fatta.
func refresh_icon(item_id: StringName) -> void:
	if item != null and item.item_id == item_id:
		var tex := ItemIcons.get_icon(get_tree(), item.definition)
		_icon.texture = tex
		_letter.text = "" if tex != null else _letter.text


func _gui_input(event: InputEvent) -> void:
	if handler != null and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		handler.cell_clicked(self, event)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item == null or handler == null:
		return null
	var preview := ItemCell.new()
	preview.modulate.a = 0.85
	preview.rotation = -0.06
	preview.position = -SIZE * 0.5
	var holder := Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	preview.show_item(item)
	return {"item": item, "zone": zone, "index": index}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var ok: bool = handler != null and data is Dictionary and (data as Dictionary).has("item") and handler.cell_can_drop(self, data)
	set_drop_hint(ok)
	return ok


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	set_drop_hint(false)
	handler.cell_drop(self, data)


## La scheda che compare passando sopra la casella: nome evidenziato, poi i dettagli.
func _make_custom_tooltip(for_text: String) -> Object:
	if for_text == "":
		return null
	var lines := for_text.split("\n", true, 1)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(10, Color(0.05, 0.05, 0.06, 0.96)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(UiStyle.label(lines[0], 15, UiStyle.HIGHLIGHT))
	if lines.size() > 1:
		var body := UiStyle.label(lines[1], 12, UiStyle.TEXT)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(240, 0)
		box.add_child(body)
	return panel


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
		set_drop_hint(false)
