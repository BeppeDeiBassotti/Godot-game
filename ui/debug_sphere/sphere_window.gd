class_name SphereWindow
extends CanvasLayer
## La finestra delle domande della sfera onnisciente (F2): la conversazione, il campo
## per scrivere, e la chiave API la prima volta. Il gioco non si ferma: la sfera
## guarda il paese mentre vive. Esc o F2 chiudono. Vedi ui/debug_sphere/debug_sphere.gd.

signal closed
signal sphere_toggled(on: bool)

const WIDTH := 480.0
const KEY_HELP := "Per rispondere la sfera usa Claude Haiku, via internet, con una tua chiave API di Anthropic.\nCreala su console.anthropic.com → API Keys → Create Key, copiala e incollala qui. Resta solo su questo PC (non finisce su GitHub)."

var link: ClaudeLink
## Dà la riga di contesto (ora, luogo, abitante vicino) per ogni domanda.
var context_fn: Callable
var is_open := false

var _root: Control
var _log: RichTextLabel
var _status: Label
var _question: LineEdit
var _ask_button: Button
var _key_box: VBoxContainer
var _key_input: LineEdit
var _cost: Label
var _show: CheckBox


func _ready() -> void:
	layer = 12
	_build()
	_root.visible = false
	link.status.connect(func(t: String) -> void: _status.text = t)
	link.answered.connect(_on_answer)
	link.failed.connect(_on_failed)


func _input(event: InputEvent) -> void:
	# Esc chiude anche quando il campo di scrittura ha il cursore (prima della GUI).
	if is_open and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	is_open = true
	_root.visible = true
	_refresh_key_box()
	_update_cost()
	if link.has_key():
		_question.grab_focus()
	else:
		_key_input.grab_focus()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	_question.release_focus()
	_key_input.release_focus()
	closed.emit()


func _send() -> void:
	var q := _question.text.strip_edges()
	if q == "" or link.busy:
		return
	_question.text = ""
	_append("[color=#ffd873]Tu:[/color] " + _escape(q))
	var ctx: String = context_fn.call() if context_fn.is_valid() else ""
	link.ask(q, ctx)
	_ask_button.disabled = true


func _on_answer(text: String) -> void:
	_status.text = ""
	_ask_button.disabled = false
	_append("[color=#8cd9ff]Sfera:[/color] " + _escape(text))
	_update_cost()
	if is_open:
		_question.grab_focus()


func _on_failed(text: String) -> void:
	_status.text = ""
	_ask_button.disabled = false
	_append("[color=#f07359]Sfera:[/color] " + _escape(text))
	_refresh_key_box()


func _save_key() -> void:
	var key := _key_input.text.strip_edges()
	if key == "":
		return
	link.set_key(key)
	_key_input.text = ""
	_refresh_key_box()
	_append("[color=#8cd9ff]Sfera:[/color] Chiave salvata. Chiedimi pure qualcosa sul paese.")
	_question.grab_focus()


## Copia la conversazione come testo semplice ("Tu: …", "Sfera: …") negli appunti.
func _copy_chat() -> void:
	var text := _log.get_parsed_text().strip_edges()
	if text == "":
		_status.text = "La chat è vuota: non c'è niente da copiare."
		return
	DisplayServer.clipboard_set(text)
	_status.text = "Chat copiata: incollala dove vuoi con Ctrl+V."


func _refresh_key_box() -> void:
	_key_box.visible = not link.has_key()


func _update_cost() -> void:
	var c := link.chat
	_cost.text = "Questa conversazione: %d token letti, %d scritti · circa %.3f $" % [c.input_tokens, c.output_tokens, c.cost_dollars()]


func _append(bbcode: String) -> void:
	_log.append_text(bbcode + "\n\n")


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(14.0))
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -WIDTH - 16.0
	panel.offset_right = -16.0
	panel.offset_top = 16.0
	panel.offset_bottom = -16.0
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UiStyle.label("Sfera onnisciente", 20, UiStyle.HIGHLIGHT))
	box.add_child(UiStyle.label("Chiedi cosa succede nel paese e perché. Guarda soltanto: non cambia niente.", 12, UiStyle.TEXT_DIM))
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_color_override("default_color", UiStyle.TEXT)
	_log.add_theme_font_size_override("normal_font_size", 14)
	box.add_child(_log)
	_status = UiStyle.label("", 12, UiStyle.HIGHLIGHT)
	box.add_child(_status)
	# La chiave API, solo finché manca.
	_key_box = VBoxContainer.new()
	var help := UiStyle.label(KEY_HELP, 12, UiStyle.TEXT)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_key_box.add_child(help)
	var key_row := HBoxContainer.new()
	_key_input = LineEdit.new()
	_key_input.secret = true
	_key_input.placeholder_text = "sk-ant-…"
	_key_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_key_input.text_submitted.connect(func(_t: String) -> void: _save_key())
	key_row.add_child(_key_input)
	var save := Button.new()
	save.text = "Salva chiave"
	save.pressed.connect(_save_key)
	key_row.add_child(save)
	_key_box.add_child(key_row)
	box.add_child(_key_box)
	var row := HBoxContainer.new()
	_question = LineEdit.new()
	_question.placeholder_text = "Es.: perché Rosa è scappata?"
	_question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_question.text_submitted.connect(func(_t: String) -> void: _send())
	row.add_child(_question)
	_ask_button = Button.new()
	_ask_button.text = "Chiedi"
	_ask_button.pressed.connect(_send)
	row.add_child(_ask_button)
	box.add_child(row)
	var bottom := HBoxContainer.new()
	var fresh := Button.new()
	fresh.text = "Nuova conversazione"
	fresh.pressed.connect(func() -> void:
		link.new_conversation()
		_log.clear()
		_update_cost())
	bottom.add_child(fresh)
	var copy := Button.new()
	copy.text = "Copia chat"
	copy.tooltip_text = "Copia tutta la conversazione negli appunti, da incollare con Ctrl+V"
	copy.pressed.connect(_copy_chat)
	bottom.add_child(copy)
	var change := Button.new()
	change.text = "Cambia chiave"
	change.pressed.connect(func() -> void: _key_box.visible = true)
	bottom.add_child(change)
	_show = CheckBox.new()
	_show.text = "Mostra la sfera"
	_show.button_pressed = link.show_sphere
	_show.toggled.connect(func(on: bool) -> void:
		link.show_sphere = on
		link.save_settings()
		sphere_toggled.emit(on))
	bottom.add_child(_show)
	box.add_child(bottom)
	_cost = UiStyle.label("", 11, UiStyle.TEXT_DIM)
	box.add_child(_cost)
	box.add_child(UiStyle.key_hint("F2", "apri e chiudi · Invio chiedi · Esc chiudi", 11))
