class_name PauseMenu
extends CanvasLayer
## Il menu di pausa (Esc): il gioco si ferma e si sceglie fra riprendere, le impostazioni
## (volumi, sensibilità del mouse e il resto del movimento), l'elenco dei comandi, lo
## schermo intero, salvare o caricare la partita (SaveSystem), ricominciare da capo o uscire. Impostazioni e comandi sono le pagine
## del pannello F10 (ui/audio_settings_panel.gd, aperto da Audio.open_settings()).
## Lo crea actors/player/player.gd; si apre solo se nessun'altra finestra è aperta.
## Solo interfaccia: nessuna regola di gioco.

const LOCK_SOURCE := &"pausa"
## Pagine del pannello delle impostazioni.
const TAB_AUDIO := 0
const TAB_MOVEMENT := 1
const TAB_KEYS := 2

var _player: Node
var _main: VBoxContainer
var _confirm: VBoxContainer
var _confirm_label: Label
var _confirm_action := Callable()
var _fullscreen: Button
var _load_button: Button


func _init() -> void:
	name = "MenuPausa"
	layer = 55
	visible = false
	# il menu deve rispondere anche a gioco fermo
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_player = get_parent()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(22.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(300, 0)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := UiStyle.label("Pausa", 24, UiStyle.HIGHLIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(_gap(6))

	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 8)
	box.add_child(_main)
	_button(_main, "Riprendi", close)
	_button(_main, "Audio", func() -> void: _open_settings(TAB_AUDIO))
	_button(_main, "Mouse e movimento", func() -> void: _open_settings(TAB_MOVEMENT))
	_button(_main, "Comandi", func() -> void: _open_settings(TAB_KEYS))
	_fullscreen = _button(_main, "", _toggle_fullscreen)
	_main.add_child(_gap(4))
	_button(_main, "Salva partita", _save)
	_load_button = _button(_main, "Carica partita", func() -> void: _ask("Caricare la partita salvata? Quello che hai fatto dopo si perde.", _load))
	_button(_main, "Nuova partita", func() -> void: _ask("Cominciare una nuova partita? Quello che non hai salvato si perde.", _restart))
	_button(_main, "Esci dal gioco", func() -> void: _ask("Uscire dal gioco? La partita in corso si perde.", _quit))

	_confirm = VBoxContainer.new()
	_confirm.add_theme_constant_override("separation", 8)
	_confirm.visible = false
	box.add_child(_confirm)
	_confirm_label = UiStyle.label("", 14, UiStyle.TEXT)
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_label.custom_minimum_size = Vector2(300, 0)
	_confirm.add_child(_confirm_label)
	_button(_confirm, "Sì", func() -> void: _confirm_action.call())
	_button(_confirm, "No, torna indietro", _back)

	box.add_child(_gap(4))
	var hint := UiStyle.label("Esc: riprendi", 12, UiStyle.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


func is_open() -> bool:
	return visible


## Apre il menu e ferma il gioco (solo se nessun'altra finestra blocca i comandi).
func open() -> void:
	if visible or (_player != null and _player.has_method(&"controls_locked") and _player.call(&"controls_locked")):
		return
	_back()
	_refresh_fullscreen()
	_load_button.disabled = SaveSystem.latest_slot() == ""
	visible = true
	Audio.play_ui(&"ui_apri", -8.0)
	get_tree().paused = true
	_lock(true)


## Chiude il menu e il gioco riparte.
func close() -> void:
	if not visible:
		return
	visible = false
	Audio.play_ui(&"ui_chiudi", -8.0)
	get_tree().paused = false
	_lock(false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		if _confirm.visible:
			_back()
		else:
			close()
		get_viewport().set_input_as_handled()


func _lock(on: bool) -> void:
	if _player != null and _player.has_method(&"lock_controls"):
		_player.call(&"lock_controls", LOCK_SOURCE, on)


## Impostazioni e comandi: il pannello F10 sopra il menu; chiuso quello, si torna qui.
func _open_settings(tab: int) -> void:
	visible = false
	_lock(false)
	var panel := Audio.open_settings(tab)
	if panel == null:
		_reopen()
		return
	if not panel.closed.is_connected(_reopen):
		panel.closed.connect(_reopen, CONNECT_ONE_SHOT)


func _reopen() -> void:
	if not get_tree().paused:
		return
	_back()
	visible = true
	_lock(true)


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_refresh_fullscreen()


func _refresh_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen.text = "Finestra" if full else "Schermo intero"


func _ask(question: String, action: Callable) -> void:
	_confirm_label.text = question
	_confirm_action = action
	_main.visible = false
	_confirm.visible = true


func _back() -> void:
	_confirm.visible = false
	_main.visible = true


## Nuova partita: riapre il gioco come un processo nuovo, così orologio, paese e
## ricordi ripartono puliti (sono negli autoload, che una scena ricaricata non azzera).
## Il gioco riaperto salta il menu iniziale (SaveSystem.NEW_GAME_ARG) e parte subito.
func _restart() -> void:
	var args := OS.get_cmdline_args()
	args.append("--")
	args.append_array(OS.get_cmdline_user_args())
	args.append(SaveSystem.NEW_GAME_ARG)
	OS.create_process(OS.get_executable_path(), args)
	get_tree().quit()


## Salva nella casella a mano (come F5) e chiude il menu, così si vede l'avviso nell'HUD.
func _save() -> void:
	close()
	SaveSystem.save_game(SaveSystem.SLOT_MANUAL)


## Carica il salvataggio più recente, a mano o automatico (come "Continua").
func _load() -> void:
	var slot := SaveSystem.latest_slot()
	close()
	if slot != "":
		SaveSystem.load_game(slot)


func _quit() -> void:
	get_tree().quit()


static func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 34)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: Audio.play_ui(&"ui_clic", -8.0))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


static func _gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c
