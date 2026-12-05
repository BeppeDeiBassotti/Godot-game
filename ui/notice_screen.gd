class_name NoticeScreen
extends CanvasLayer
## La finestra di una bacheca (world/bacheca_ordinanze.gd): il titolo e i fogli appesi
## (NoticeBoard.sheets), uno sotto l'altro. Si chiude con E, Esc o Tab.

const LOCK_SOURCE := &"bacheca"

var _reader: Node


## Apre la finestra per `reader` (il giocatore) con `title` e i fogli `sheets`.
static func open_for(reader: Node, title: String, sheets: Array[Dictionary]) -> void:
	if reader == null or (reader.has_method("controls_locked") and reader.controls_locked()):
		return
	var screen := NoticeScreen.new()
	screen._reader = reader
	reader.add_child(screen)
	screen._build(title, sheets)
	if reader.has_method("lock_controls"):
		reader.lock_controls(LOCK_SOURCE, true)
	Audio.play_ui(&"ui_apri", -8.0)


func _build(title: String, sheets: Array[Dictionary]) -> void:
	layer = 12
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(22.0, Color(0.16, 0.13, 0.09, 0.96)))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var head := UiStyle.label(title.to_upper(), 20, UiStyle.HIGHLIGHT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	for sheet: Dictionary in sheets:
		box.add_child(HSeparator.new())
		box.add_child(UiStyle.label(String(sheet["title"]).to_upper(), 11, UiStyle.TEXT_DIM))
		for row: String in sheet["rows"]:
			var l := UiStyle.label("· " + row, 14, UiStyle.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(560, 0)
			box.add_child(l)
	box.add_child(HSeparator.new())
	var hint := UiStyle.label("E, Esc o Tab: chiudi", 12, UiStyle.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


func _input(event: InputEvent) -> void:
	for action: StringName in [&"interact", &"ui_cancel", &"inventory"]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			close()
			return


func close() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_reader) and _reader.has_method("lock_controls"):
		_reader.lock_controls(LOCK_SOURCE, false)
	Audio.play_ui(&"ui_chiudi", -8.0)
	queue_free()
