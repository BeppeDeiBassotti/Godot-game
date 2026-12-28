class_name PauseMenu
extends CanvasLayer
## Il menu di pausa (Esc): il gioco si ferma e si sceglie fra riprendere, le impostazioni
## (volumi, sensibilità del mouse e il resto del movimento), l'elenco dei comandi, lo
## schermo intero, il tempo (saltare a un'ora del giorno con WorldState.skipping, la
## velocità con GameClock.set_game_speed), salvare o caricare la partita (SaveSystem), ricominciare da capo o uscire. Impostazioni e comandi sono le pagine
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
## Il sottomenu "Gameplay": gli interruttori delle regole del gioco (creatura, voci).
var _gameplay: VBoxContainer
var _fullscreen: Button
var _lungo_button: Button
var _bill_button: Button
var _mode_button: Button
## Survival: il giocatore è morto; il menu offre solo caricare, ricominciare o uscire.
var _death := false
var _death_rows: Array[Button] = []
var _shade_button: Button
var _rumors_button: Button
var _load_button: Button
var _hour_label: Label
var _skip_note: Label
var _speed_button: Button
## Il riquadro del tempo e il titolo: con T (open_time) si vede solo quello.
var _time_frame: Control
var _title: Label
var _hint: Label
## L'ora del giorno scelta per il salto (0..24, a passi di TimeSkip.PICK_STEP).
var _pick_hour := 8.0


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
	_title = title
	box.add_child(_gap(6))

	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 8)
	box.add_child(_main)
	_button(_main, "Riprendi", close)
	_button(_main, "Audio", func() -> void: _open_settings(TAB_AUDIO))
	_button(_main, "Mouse e movimento", func() -> void: _open_settings(TAB_MOVEMENT))
	_button(_main, "Comandi", func() -> void: _open_settings(TAB_KEYS))
	_fullscreen = _button(_main, "", _toggle_fullscreen)
	_button(_main, "Gameplay", _open_gameplay)
	_main.add_child(_gap(4))
	_build_time_box(_main)
	_main.add_child(_gap(4))
	_button(_main, "Salva partita", _save)
	_load_button = _button(_main, "Carica partita", func() -> void: _ask("Caricare la partita salvata? Quello che hai fatto dopo si perde.", _load))
	_death_rows.append(_load_button)
	_death_rows.append(_button(_main, "Nuova partita", func() -> void: _ask("Cominciare una nuova partita? Quello che non hai salvato si perde.", _restart)))
	_death_rows.append(_button(_main, "Esci dal gioco", func() -> void: _ask("Uscire dal gioco? La partita in corso si perde.", _quit)))

	_gameplay = VBoxContainer.new()
	_gameplay.add_theme_constant_override("separation", 8)
	_gameplay.visible = false
	box.add_child(_gameplay)
	var sub := UiStyle.label("Gameplay", 16, UiStyle.TEXT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameplay.add_child(sub)
	_mode_button = _button(_gameplay, "", _toggle_mode)
	_lungo_button = _button(_gameplay, "", _toggle_lungo)
	_rumors_button = _button(_gameplay, "", _toggle_rumors)
	_bill_button = _button(_gameplay, "", _toggle_bill)
	_shade_button = _button(_gameplay, "", _toggle_shade)
	_gameplay.add_child(_gap(4))
	_button(_gameplay, "Indietro", _back)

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
	_hint = hint


func is_open() -> bool:
	return visible


## Apre il menu e ferma il gioco (solo se nessun'altra finestra blocca i comandi).
## Mentre dorme sul materasso si può aprire (Esc a letto): per saltare il tempo dormendo.
func open() -> void:
	if visible or (_player != null and _player.has_method(&"controls_locked_except") and _player.call(&"controls_locked_except", UsableFixture.LOCK)):
		return
	_back()
	_refresh_fullscreen()
	_refresh_mode()
	_refresh_lungo()
	_refresh_rumors()
	_refresh_bill()
	_refresh_shade()
	_load_button.disabled = SaveSystem.latest_slot() == ""
	_pick_hour = fposmod(floorf(GameClock.time.hour()) + 1.0, 24.0)  # di solito: l'ora dopo
	_refresh_time()
	visible = true
	Audio.play_ui(&"ui_apri", -8.0)
	get_tree().paused = true
	_lock(true)


## T: il menu con il solo riquadro "far passare il tempo" (stesse regole di open()).
func open_time() -> void:
	open()
	if not visible:
		return
	_title.text = "Tempo"
	_hint.text = "T o Esc: torna a giocare"
	for c in _main.get_children():
		(c as Control).visible = c == _time_frame


## Survival, da morti: il menu con `text` e le sole righe Carica, Nuova partita, Esci.
## Non si chiude: lo richiama ui/condition_overlay.gd quando il buio è calato.
func open_death(text: String) -> void:
	if _death:
		return
	_death = true
	_load_button.disabled = SaveSystem.latest_slot() == ""
	_back()
	_title.text = text
	visible = true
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
	if visible and event.is_action_pressed(&"time_skip") and not _confirm.visible and not _death:
		close()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		if _confirm.visible or _death:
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


# --- Il tempo -------------------------------------------------------------------


## Il riquadro del tempo, staccato dagli altri pulsanti con un bordo e un titolo:
## l'ora a cui saltare (‹ ›), il pulsante e la velocità.
func _build_time_box(parent: VBoxContainer) -> void:
	var frame := PanelContainer.new()
	var style := UiStyle.panel_box(12.0, Color(0.13, 0.12, 0.1, 0.95))
	style.border_color = Color(UiStyle.HIGHLIGHT, 0.55)
	style.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", style)
	parent.add_child(frame)
	_time_frame = frame
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	frame.add_child(inner)
	var head := UiStyle.label("FAR PASSARE IL TEMPO", 12, UiStyle.HIGHLIGHT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(head)
	_build_time_rows(inner)


## Le righe del tempo: l'ora a cui saltare (‹ ›), il pulsante e la velocità.
func _build_time_rows(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var less := _button(row, "‹", func() -> void: _shift_hour(-TimeSkip.PICK_STEP))
	less.custom_minimum_size = Vector2(34, 34)
	_hour_label = UiStyle.label("", 14, UiStyle.TEXT)
	_hour_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hour_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_hour_label)
	var more := _button(row, "›", func() -> void: _shift_hour(TimeSkip.PICK_STEP))
	more.custom_minimum_size = Vector2(34, 34)
	_button(parent, "Fai passare il tempo", _skip)
	_skip_note = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	_skip_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skip_note.custom_minimum_size = Vector2(276, 0)
	parent.add_child(_skip_note)
	_speed_button = _button(parent, "", _cycle_speed)


func _shift_hour(by: float) -> void:
	_pick_hour = fposmod(_pick_hour + by, 24.0)
	_refresh_time()


func _refresh_time() -> void:
	var now := GameClock.time.total_hours
	_hour_label.text = "Fino alle " + TimeSkip.describe(now, TimeSkip.target_hours(now, _pick_hour))
	var asleep := WorldState.player_doing != null and WorldState.player_doing.id == &"dormire"
	_skip_note.text = "Dormi: il sonno risale." if asleep else "In piedi: fame, sete e sonno calano (mai sotto %d)." % int(TimeSkip.PLAYER_FLOOR)
	_speed_button.text = "Velocità del gioco: x%s" % String.num(GameClock.game_speed, 0)


## Salta all'ora scelta: il paese vive le ore di mezzo fuori scena (WorldSkip), poi si
## riprende a giocare con un avviso dell'ora nuova.
func _skip() -> void:
	var hours := WorldState.skipping.skip_to_hour(_pick_hour)
	close()
	if hours > 0.0:
		_toast("Sono le %s di %s." % [Agenda.clock(GameClock.time.total_hours), GameClock.time.date_string().to_lower()])


func _cycle_speed() -> void:
	GameClock.set_game_speed(TimeSkip.next_speed(GameClock.game_speed))
	_refresh_time()


func _toast(text: String) -> void:
	if _player == null:
		return
	for c in _player.get_children():
		if c.has_method("toast"):
			c.toast(text)
			return


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_refresh_fullscreen()


func _refresh_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen.text = "Finestra" if full else "Schermo intero"


## Highlander (permissiva) o Survival (SurvivalRules): vale subito, anche a partita iniziata.
func _toggle_mode() -> void:
	WorldState.set_survival(not WorldState.survival)
	_refresh_mode()


func _refresh_mode() -> void:
	_mode_button.text = "Modalità: Survival" if WorldState.survival else "Modalità: Highlander"
	_mode_button.tooltip_text = "Highlander: reggi più spari, fame e sete non uccidono, se muori ti risvegli.\nSurvival: un braccio ferito non lo usi, una gamba ferita ti rallenta molto, uno sparo in testa uccide, il sangue va fermato in fretta, fame e sete uccidono in qualche giorno. Se muori carichi la partita."


## Il Lungo, la creatura horror del bosco di notte: si spegne per chi non ama la paura.
func _toggle_lungo() -> void:
	WorldState.set_stalker_enabled(not WorldState.stalker_enabled)
	_refresh_lungo()


func _refresh_lungo() -> void:
	_lungo_button.text = "Creatura horror: accesa" if WorldState.stalker_enabled else "Creatura horror: spenta"
	_lungo_button.tooltip_text = "Il Lungo, che di notte ti segue nel bosco. Spento non compare mai e in paese non se ne parla."


## Le voci che cambiano passando di bocca in bocca (esagerate, col posto sbagliato, con
## la colpa data a un altro): spente, ognuno racconta le cose come le ha sapute.
func _toggle_rumors() -> void:
	RumorBus.set_distortion_enabled(not RumorBus.distortion_enabled)
	_refresh_rumors()


func _refresh_rumors() -> void:
	_rumors_button.text = "Voci che si deformano: sì" if RumorBus.distortion_enabled else "Voci che si deformano: no"
	_rumors_button.tooltip_text = "Sì: chi racconta può esagerare, sbagliare il posto o dare la colpa a un altro. No: le voci passano come sono. Le voci già in giro restano come sono."


## Bill guidato da Claude Haiku (AiPilot): spento, Bill torna quello di sempre.
func _toggle_bill() -> void:
	AiPilot.set_enabled(not AiPilot.enabled)
	_refresh_bill()


func _refresh_bill() -> void:
	var state := "spento"
	if AiPilot.enabled:
		state = "acceso" if AiPilot.has_key() else "acceso (manca la chiave API)"
	_bill_button.text = "Bill AI: " + state
	_bill_button.tooltip_text = "Acceso: le scelte e le parole di Bill le decide Claude Haiku (serve internet e la chiave API, la stessa della sfera: F2). Spento, o senza chiave: Bill fa come sempre. Le decisioni si leggono in F4."


## L'ombra negli angoli in tempo reale (CornerShade): bella ma costa fotogrammi.
func _toggle_shade() -> void:
	CornerShade.set_enabled(not CornerShade.is_enabled(), get_viewport().find_world_3d().environment)
	_refresh_shade()


func _refresh_shade() -> void:
	_shade_button.text = "Ombre negli angoli: accese" if CornerShade.is_enabled() else "Ombre negli angoli: spente"
	_shade_button.tooltip_text = "Scurisce angoli, incavi e il punto dove le cose toccano terra. Se il gioco va a scatti, spegnile."


func _ask(question: String, action: Callable) -> void:
	_confirm_label.text = question
	_confirm_action = action
	_main.visible = false
	_confirm.visible = true


func _back() -> void:
	_confirm.visible = false
	_gameplay.visible = false
	_main.visible = true
	for c in _main.get_children():
		(c as Control).visible = not _death or _death_rows.has(c)
	_hint.text = "In Survival non ci si risveglia." if _death else "Esc: riprendi"
	if not _death:
		_title.text = "Pausa"


func _open_gameplay() -> void:
	_main.visible = false
	_gameplay.visible = true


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
