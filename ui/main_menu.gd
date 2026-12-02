class_name MainMenu
extends CanvasLayer
## Il menu iniziale: compare all'avvio sopra il paese fermo, con "Continua" (l'ultimo
## salvataggio, a mano o automatico), "Nuova partita" ed "Esci". Non decide niente:
## chiude sé stesso o chiede a SaveSystem di caricare. Lo crea SaveSystem una volta
## sola, quando parte il gioco (non in headless: la CI e le prove non lo vedono).

var _player: Node


func _init() -> void:
	name = "MenuIniziale"
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_player = _find_player()
	if _player != null:
		_player.call(&"lock_controls", &"menu", true)
	get_tree().paused = true
	_build()


func _build() -> void:
	add_child(BlurBackdrop.new(0.75))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(28))
	panel.custom_minimum_size = Vector2(340, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := UiStyle.label("Pianvecchio", 34, UiStyle.HIGHLIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := UiStyle.label("versione %s" % SaveSystem.GAME_VERSION, 12, UiStyle.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(HSeparator.new())
	var slot := SaveSystem.latest_slot()
	if slot != "":
		var info := SaveSystem.slot_info(slot)
		var cont := _button(box, "Continua", _on_continue.bind(slot))
		cont.grab_focus.call_deferred()
		var when := UiStyle.label("%s, ore %02d:%02d%s" % [String(info.get("date", "")), int(info.get("hour", 0.0)),
			int(fmod(float(info.get("hour", 0.0)), 1.0) * 60.0), " (automatico)" if slot == SaveSystem.SLOT_AUTO else ""], 12, UiStyle.TEXT_DIM)
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(when)
	var new_game := _button(box, "Nuova partita", _close)
	if slot == "":
		new_game.grab_focus.call_deferred()
	_button(box, "Esci", func() -> void: get_tree().quit())
	var keys := UiStyle.label("In gioco: F5 salva, F9 carica (anche dal menu Esc)", 12, UiStyle.TEXT_DIM)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(keys)


func _button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(func() -> void: Audio.play_ui(&"ui_clic", -8.0))
	b.pressed.connect(action)
	box.add_child(b)
	return b


func _on_continue(slot: String) -> void:
	_close()
	SaveSystem.load_game(slot)


func _close() -> void:
	get_tree().paused = false
	if _player != null and is_instance_valid(_player):
		_player.call(&"lock_controls", &"menu", false)
	queue_free()


func _find_player() -> Node:
	for node in get_tree().get_nodes_in_group(&"character"):
		if node.has_method(&"lock_controls"):
			return node
	return null
