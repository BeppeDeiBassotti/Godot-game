class_name ClueScreen
extends CanvasLayer
## La pagina che si apre esaminando un indizio (world/indizio.gd): cosa stai guardando,
## cosa ci vedi (le righe degli indizi, come nel taccuino) e se è finito nel taccuino.
## Si chiude con E, Esc o Tab, come la bacheca (ui/notice_screen.gd).

const LOCK_SOURCE := &"indizio"

var _reader: Node


## Apre la pagina per `reader` (il giocatore).
static func open_for(reader: Node, title: String, rows: Array[String], footer: String) -> void:
	if reader == null or (reader.has_method("controls_locked") and reader.controls_locked()):
		return
	var screen := ClueScreen.new()
	screen._reader = reader
	reader.add_child(screen)
	screen._build(title, rows, footer)
	if reader.has_method("lock_controls"):
		reader.lock_controls(LOCK_SOURCE, true)
	Audio.play_ui(&"ui_apri", -8.0)


func _build(title: String, rows: Array[String], footer: String) -> void:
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
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UiStyle.label("ESAMINI", 11, UiStyle.TEXT_DIM))
	var shown := title if title != "" else "qualcosa"
	box.add_child(UiStyle.label(shown[0].to_upper() + shown.substr(1), 20, UiStyle.HIGHLIGHT))
	box.add_child(HSeparator.new())
	for row in rows:
		var l := UiStyle.label(row, 15, UiStyle.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(520, 0)
		box.add_child(l)
	box.add_child(HSeparator.new())
	if footer != "":
		box.add_child(UiStyle.label(footer, 13, UiStyle.HIGHLIGHT))
	var hint := UiStyle.label("E, Esc o Tab: chiudi", 12, UiStyle.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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
