class_name AudioSettingsPanel
extends CanvasLayer
## Pannello delle impostazioni (F10), in tre pagine: Audio (volumi), Movimento
## (velocità, salto, camera, mouse...) e Comandi (l'elenco di tutti i tasti, in KEYS). Le modifiche valgono subito; "Salva come
## predefiniti" le tiene anche per le prossime partite, "Ripristina originali"
## riporta la pagina aperta ai valori di fabbrica (poi, se vuoi, li salvi).
## Si crea da codice (come il dialogo) e blocca i comandi del giocatore finché è aperto.

const LOCK_SOURCE := &"impostazioni_audio"

## Il pannello si è chiuso (il menu di pausa torna su).
signal closed

var _player: Node
var _tabs: TabContainer
var _audio_sliders: Dictionary = {}    # StringName -> HSlider
var _feel_sliders: Dictionary = {}     # StringName -> HSlider
var _feel_values: Dictionary = {}      # StringName -> Label
var _status: Label


func _init() -> void:
	layer = 60
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(480, 0)
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var title := Label.new()
	title.text = "Impostazioni"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)

	_tabs = TabContainer.new()
	box.add_child(_tabs)
	_tabs.add_child(_build_audio_page())
	_tabs.add_child(_build_feel_page())
	_tabs.add_child(_build_keys_page())
	_tabs.set_tab_title(0, "Audio")
	_tabs.set_tab_title(1, "Movimento")
	_tabs.set_tab_title(2, "Comandi")

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	box.add_child(buttons)
	var save := Button.new()
	save.text = "Salva come predefiniti"
	save.pressed.connect(_on_save)
	buttons.add_child(save)
	var reset := Button.new()
	reset.text = "Ripristina originali"
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	_status = Label.new()
	_status.modulate = Color(0.7, 1.0, 0.7)
	buttons.add_child(_status)
	var hint := Label.new()
	hint.text = "F10 o Esc: chiudi. Le modifiche non salvate valgono solo per questa partita."
	hint.modulate = Color(1, 1, 1, 0.6)
	box.add_child(hint)


## Tutti i tasti del gioco, per gruppi: la pagina "Comandi". Un comando nuovo va aggiunto qui.
const KEYS := [
	["Muoversi", [
		["W A S D", "camminare"], ["Mouse", "guardarsi intorno"], ["Maiusc", "correre (finché c'è fiato)"],
		["Ctrl", "accovacciarsi (anche per non farsi vedere)"], ["Spazio", "saltare"],
		["E sulla corda", "aggrapparsi alla corda del campanile: W sale, S scende, Spazio o E lascia la presa; in cima, E sulla campana per suonarla"]]],
	["Mani e oggetti", [
		["E", "raccogliere, parlare, aprire, usare un mobile (letto, rubinetto, gabinetto, stufa), soccorrere chi è a terra"], ["Clic sinistro", "usare l'oggetto in mano: colpire, sparare (tenendo premuto l'AK-47 spara a raffica), lanciare la granata, mangiare; a mani vuote un pugno"],
		["Clic destro", "mirare con un'arma da fuoco (col fucile da cecchino si guarda nel cannocchiale); con una lama, un attrezzo o a mani nude alzare la guardia (alzata all'ultimo para tutto e lascia scoperto chi colpiva)"],
		["Clic sinistro tenuto", "con un'arma bianca: caricare un colpo più forte (costa più fiato), parte quando si lascia"],
		["1 – 6", "scegliere un posto della barra rapida: in mano il suo oggetto, a mani vuote se il posto è vuoto (di nuovo sullo stesso oggetto: mani vuote)"],
		["Rotellina / Q", "posto successivo della barra (anche quelli vuoti)"], ["R", "ricaricare"], ["L", "accendere o spegnere la luce in mano (torcia elettrica, fiaccola, lanterna; la fiaccola si accende solo vicino a un fuoco)"], ["G", "posare a terra l'oggetto in mano"],
		["E tenuto premuto", "afferrare un oggetto e portarlo davanti a te; le cose ingombranti (sedie, casse, damigiane) si possono solo spostare così. E di nuovo o G per lasciarlo, clic sinistro per lanciarlo"]]],
	["Case e persone", [
		["F", "su una serratura: chiudere o aprire a chiave, scassinare, forzare; altrove: scambiare mano destra e sinistra"], ["B", "bussare a una porta"],
		["U", "fare pipì all'aperto, quando scappa (in paese c'è l'ordinanza: 20 € di multa se l'appuntato lo sa)"],
		["E da accovacciati", "frugare nelle tasche di qualcuno"], ["1 – 9", "scegliere una risposta nel dialogo"], ["T nel dialogo", "rispondere con parole tue: il campo compare solo quando un abitante ti fa una domanda precisa (un invito, una richiesta, una cosa d'altri da spiegare)"]]],
	["Inventario (Tab)", [
		["Trascina", "spostare un oggetto: mani, schiena, barra, zaino, contenitore; fuori dalla finestra = posarlo"],
		["Doppio clic", "prendere in mano"], ["Maiusc + clic", "spostarlo al volo (dal contenitore e viceversa, o nella barra)"],
		["Clic destro", "menu: in mano, mangia, barra, esamina, posa"], ["1 – 6 sopra un oggetto", "metterlo in quel posto della barra"],
		["Esamina", "vista 3D: trascina per girare, tasto destro per spostare, rotellina per lo zoom"]]],
	["Altro", [
		["Tab", "inventario"], ["J", "taccuino: voci, persone, indizi, promesse, bugie"], ["M", "missioni: cosa ti hanno chiesto e a che punto sei"], ["T", "far passare il tempo (fino a un'ora scelta) e velocità del gioco; anche a letto"], ["F10", "impostazioni e questo elenco"], ["F5", "salva la partita"], ["F9", "carica la partita salvata"],
		["F3", "modalità debug (compatta, completa, nascosta)"], ["F2", "sfera onnisciente di debug: fai domande sul gioco (serve una chiave API di Anthropic, vedi docs/SFERA_ONNISCIENTE.md)"], ["F4", "finestra \"Cosa succede\" a sinistra: eventi, tutto, nascosta (Maiusc+F4: un abitante alla volta)"], ["F8", "segna un problema: foto, dove sei e una frase tua nel registro della partita"], ["Esc", "menu di pausa (riprendi, audio, mouse, comandi, schermo intero, voci che si deformano sì/no, far passare il tempo, velocità del gioco, salva, carica, ricomincia, esci; a letto: dormire fino a un'ora) o chiudere una finestra"],
		["E su un contenitore aperto", "richiuderlo (anche le tasche di qualcuno)"]]],
]


func _build_keys_page() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Comandi"
	scroll.custom_minimum_size = Vector2(0, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 6)
	scroll.add_child(page)
	for group: Array in KEYS:
		var title := UiStyle.label(group[0], 15, UiStyle.HIGHLIGHT)
		page.add_child(title)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 4)
		page.add_child(grid)
		for pair: Array in group[1]:
			var cap := UiStyle.keycap(pair[0], 12)
			cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var holder := HBoxContainer.new()
			holder.custom_minimum_size = Vector2(140, 0)
			holder.add_child(cap)
			grid.add_child(holder)
			var what := UiStyle.label(pair[1], 13, UiStyle.TEXT)
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.custom_minimum_size = Vector2(300, 0)
			grid.add_child(what)
	return scroll


func _slider_row(parent: Control, label_text: String, min_v: float, max_v: float, step: float, on_change: Callable) -> Array:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(210, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	var value := Label.new()
	value.custom_minimum_size = Vector2(52, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	parent.add_child(row)
	return [slider, value]


func _build_audio_page() -> Control:
	var page := VBoxContainer.new()
	page.name = "Audio"
	page.add_theme_constant_override("separation", 8)
	for c: Dictionary in AudioSettings.CATEGORIES:
		var id: StringName = c["id"]
		var parts := _slider_row(page, c["label"], 0.0, 1.0, 0.05, func(v: float) -> void:
			Audio.set_volume(id, v)
			_show_percent(id, v))
		_audio_sliders[id] = parts[0]
		_audio_sliders[String(id) + "_label"] = parts[1]
	return page


func _show_percent(id: StringName, v: float) -> void:
	(_audio_sliders[String(id) + "_label"] as Label).text = "%d%%" % roundi(v * 100.0)


func _build_feel_page() -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "Comandi"
	scroll.custom_minimum_size = Vector2(0, 360)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 6)
	scroll.add_child(page)
	for t: Dictionary in FeelParams.TWEAKS:
		var prop: StringName = t["prop"]
		var parts := _slider_row(page, t["label"], t["min"], t["max"], t["step"], func(v: float) -> void:
			_set_feel(prop, v))
		_feel_sliders[prop] = parts[0]
		_feel_values[prop] = parts[1]
	return scroll


func _feel() -> FeelParams:
	return _player.get(&"feel") as FeelParams if _player != null else null


func _set_feel(prop: StringName, v: float) -> void:
	var feel := _feel()
	if feel == null:
		return
	feel.set(prop, v)
	_feel_values[prop].text = _fmt(v)
	_player.call(&"apply_feel")


func _fmt(v: float) -> String:
	return str(snappedf(v, 0.0001))


## Allinea cursori ed etichette ai valori correnti, senza far scattare le modifiche.
func _refresh() -> void:
	for c: Dictionary in AudioSettings.CATEGORIES:
		var id: StringName = c["id"]
		var v := Audio.settings.get_volume(id)
		(_audio_sliders[id] as HSlider).set_value_no_signal(v)
		_show_percent(id, v)
	var feel := _feel()
	_tabs.set_tab_disabled(1, feel == null)
	if feel == null:
		return
	for t: Dictionary in FeelParams.TWEAKS:
		var prop: StringName = t["prop"]
		var v: float = feel.get(prop)
		(_feel_sliders[prop] as HSlider).set_value_no_signal(v)
		(_feel_values[prop] as Label).text = _fmt(v)


func _on_save() -> void:
	Audio.save_settings()
	var feel := _feel()
	if feel != null:
		feel.save_as_user_default()
	_status.text = "Salvato."


func _on_reset() -> void:
	if _tabs.current_tab == 0:
		Audio.reset_volumes()
	elif _tabs.current_tab == 1:
		var feel := _feel()
		if feel != null:
			feel.reset_to_factory()
			_player.call(&"apply_feel")
	_refresh()
	_status.text = "Ripristinato (premi Salva per tenerlo)."


func is_open() -> bool:
	return visible


func toggle() -> void:
	if visible:
		close()
		return
	_player = get_tree().get_first_node_in_group(&"player")
	if _player != null and _player.has_method("controls_locked") and _player.controls_locked():
		return  # un'altra interfaccia è già aperta
	_status.text = ""
	_refresh()
	visible = true
	if _player != null and _player.has_method("lock_controls"):
		_player.lock_controls(LOCK_SOURCE, true)


## Mostra la pagina `tab` (0 audio, 1 movimento, 2 comandi).
func show_tab(tab: int) -> void:
	_tabs.current_tab = clampi(tab, 0, _tabs.get_tab_count() - 1)


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
	if _player != null and is_instance_valid(_player) and _player.has_method("lock_controls"):
		_player.lock_controls(LOCK_SOURCE, false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
