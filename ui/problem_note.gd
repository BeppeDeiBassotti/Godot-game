extends CanvasLayer
## F8, "segna un problema": una casella dove scrivere in due parole cosa non va.
## Invio la salva nel registro della partita (GameLog), Esc la salva senza descrizione.
## La foto dello schermo e dove sei li prende GameLog prima di aprirla.

## Finito: `text` è quello che hai scritto ("" se niente).
signal done(text: String)

var _edit: LineEdit
var _closed := false


func _init() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UiStyle.label("Segna un problema", 16, UiStyle.HIGHLIGHT))
	box.add_child(UiStyle.label("Ho fatto una foto e segnato dove sei. Scrivi cosa non va (anche due parole).", 13, UiStyle.TEXT_DIM))
	_edit = LineEdit.new()
	_edit.custom_minimum_size = Vector2(520, 0)
	_edit.placeholder_text = "es. Rosa è ferma sulla porta dell'osteria"
	_edit.text_submitted.connect(func(t: String) -> void: _finish(t.strip_edges()))
	box.add_child(_edit)
	box.add_child(UiStyle.key_hint("Invio", "salva   ·   Esc: salva senza scrivere"))
	_edit.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_finish("")


func _finish(text: String) -> void:
	if _closed:
		return
	_closed = true
	done.emit(text)
