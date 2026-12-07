extends Node3D
## Scena di prova: si parla con Bill scrivendo, e le sue risposte le scrive un LLM
## locale. Il motore (llama.cpp) e il modello li scarica e li accende il gioco
## (LlmEngine); se sul PC c'è già LM Studio o Ollama acceso, usa quello. Non è
## collegata al paese.
## Come provarla: docs/PROVA_LLM.md.
##
## Cosa decide il gioco e cosa decide il modello: la barra "Intesa con Bill" fa da
## simulazione. Da quella dipende quali risposte degli argomenti di Bill
## (data/dialogue/argomenti/bill.tres) entrano nelle istruzioni del modello
## (VoicePrompt). Le verità sopra il livello concesso non le riceve proprio.

const NPC_ID := &"bill"
const DEF: NpcDefinition = preload("res://data/npcs/bill.tres")
const TOPICS: TopicBook = preload("res://data/dialogue/argomenti/bill.tres")
const MODEL_SCENE: PackedScene = preload("res://actors/character/character_model.tscn")
## Quanto dura l'animazione "parla" dopo una risposta (secondi per carattere).
const TALK_SECONDS_PER_CHAR := 0.06
## Dove resta la chiacchierata con Bill tra una volta e l'altra (Ricomincia la cancella).
const MEMORY_PATH := "user://llm/memoria_bill.json"
## Quanti messaggi tenere in memoria sul disco.
const MEMORY_KEEP := 40

var client: LlmClient
var engine: LlmEngine
var rng := RandomNumberGenerator.new()
var history: Array = []
var rapport := 10.0

var _model: CharacterModel
var _talk_left := 0.0
var _log: RichTextLabel
var _input: LineEdit
var _send: Button
var _status: Label
var _rapport_label: Label
var _topics_label: RichTextLabel
var _thinking: Label
var _system_preview: TextEdit
var _situation: LineEdit
var _engine_button: Button
var _engine_bar: ProgressBar
var _engine_label: Label


func _ready() -> void:
	rng.seed = 7
	_build_world()
	_build_ui()
	client = LlmClient.new()
	client.name = "LlmClient"
	add_child(client)
	client.status_changed.connect(_on_status)
	client.replied.connect(_on_replied)
	client.failed.connect(_on_failed)
	engine = LlmEngine.new()
	engine.name = "LlmEngine"
	add_child(engine)
	engine.progress.connect(_on_engine_progress)
	engine.failed.connect(_on_engine_failed)
	engine.ready_to_talk.connect(func() -> void:
		_engine_button.disabled = false
		_engine_button.text = "Motore acceso"
		client.connect_to_server())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_topics()
	_add_line("[color=#999]Bill è sotto la tettoia della fermata. Scrivigli qualcosa e premi Invio.[/color]")
	_load_memory()
	_boot()


## Se un modello risponde già (il motore acceso prima, LM Studio) lo usa; se motore e
## modello sono già scaricati li accende da soli; se no aspetta il pulsante.
func _boot() -> void:
	if await client.connect_to_server():
		_engine_button.disabled = true
		_engine_button.text = "Modello già acceso"
		return
	if engine.is_installed():
		_start_engine()
	else:
		_engine_label.text = "La prima volta scarica il motore (llama.cpp, qualche decina di MB) e il modello Gemma 4 E2B (circa 3 GB) nella cartella dei dati del gioco. Le volte dopo si accende e basta."


func _start_engine() -> void:
	_engine_button.disabled = true
	_engine_bar.visible = true
	engine.install_and_start()


func _on_engine_progress(text: String, fraction: float) -> void:
	_engine_label.text = text
	_engine_bar.value = fraction * 100.0


func _on_engine_failed(text: String) -> void:
	_engine_label.text = text
	_engine_label.add_theme_color_override("font_color", UiStyle.WARNING)
	_engine_button.disabled = false
	_engine_button.text = "Riprova"


func _process(delta: float) -> void:
	if _model == null:
		return
	_talk_left = maxf(0.0, _talk_left - delta)
	var activity := &"parlare" if _talk_left > 0.0 else &""
	_model.update_locomotion(0.0, false, true, 0.0, false, activity)


# --- il mondo: un pezzo di prato, la luce e Bill -------------------------------

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.36, 0.52, 0.72)
	mat.sky_horizon_color = Color(0.72, 0.76, 0.78)
	mat.ground_horizon_color = Color(0.5, 0.55, 0.45)
	sky.sky_material = mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.28, 0.36, 0.2)
	ground.material_override = gm
	add_child(ground)

	# la tettoia della fermata, due pali e un tetto di lamiera
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.45, 0.47, 0.5)
	for x: float in [-1.4, 1.4]:
		_box(Vector3(0.1, 2.3, 0.1), Vector3(x, 1.15, -0.9), roof_mat)
	_box(Vector3(3.2, 0.06, 1.6), Vector3(0, 2.3, -0.4), roof_mat)
	var bench := StandardMaterial3D.new()
	bench.albedo_color = Color(0.45, 0.32, 0.2)
	_box(Vector3(2.0, 0.08, 0.4), Vector3(0, 0.45, -0.9), bench)

	_model = MODEL_SCENE.instantiate() as CharacterModel
	add_child(_model)
	_model.rotation.y = PI  # guarda verso la camera
	_model.apply_appearance(DEF.skin_color, DEF.shirt_color, DEF.pants_color, DEF.hair_color, DEF.shoes_color)
	var head := _model.get_node_or_null(^"Hips/Spine/Head") as Node3D
	if head != null:
		var face := CharacterFace.new()
		face.name = "Faccia"
		head.add_child(face)
		face.build(DEF.hair_color, DEF.beard)
	CharacterOutfit.apply(_model, DEF)

	var cam := Camera3D.new()
	cam.position = Vector3(0.9, 1.6, 3.6)
	cam.fov = 50.0
	add_child(cam)
	cam.look_at(Vector3(0.9, 0.55, 0), Vector3.UP)
	cam.make_current()


func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	add_child(m)


# --- l'interfaccia ---------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 16)
	layer.add_child(root)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	root.add_child(cols)

	# a sinistra: la conversazione, in basso
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.8
	cols.add_child(left)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.size_flags_stretch_ratio = 1.3
	left.add_child(spacer)
	var chat := PanelContainer.new()
	chat.add_theme_stylebox_override("panel", UiStyle.panel_box())
	chat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(chat)
	var chat_box := VBoxContainer.new()
	chat.add_child(chat_box)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 17)
	_log.add_theme_color_override("default_color", UiStyle.TEXT)
	chat_box.add_child(_log)
	_thinking = UiStyle.label("", 14, UiStyle.TEXT_DIM)
	chat_box.add_child(_thinking)
	var row := HBoxContainer.new()
	chat_box.add_child(row)
	_input = LineEdit.new()
	_input.placeholder_text = "Scrivi a Bill…"
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.add_theme_font_size_override("font_size", 17)
	_input.text_submitted.connect(func(_t: String) -> void: _on_send())
	row.add_child(_input)
	_send = Button.new()
	_send.text = "Invia"
	_send.pressed.connect(_on_send)
	row.add_child(_send)

	# a destra: collegamento, intesa e cosa Bill può dire
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", UiStyle.panel_box())
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	right.add_child(side)
	side.add_child(UiStyle.label("Prova: Bill con un LLM locale", 18, UiStyle.HIGHLIGHT))
	_status = UiStyle.label("", 13, UiStyle.TEXT_DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_status)
	_engine_button = Button.new()
	_engine_button.text = "Scarica e accendi il modello"
	_engine_button.pressed.connect(_start_engine)
	side.add_child(_engine_button)
	_engine_bar = UiStyle.bar(UiStyle.HIGHLIGHT, 8.0)
	_engine_bar.visible = false
	side.add_child(_engine_bar)
	_engine_label = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	_engine_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_engine_label)
	var buttons := HBoxContainer.new()
	side.add_child(buttons)
	var reconnect := Button.new()
	reconnect.text = "Ricollega"
	reconnect.pressed.connect(func() -> void: client.connect_to_server())
	buttons.add_child(reconnect)
	var reset := Button.new()
	reset.text = "Ricomincia"
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	var show_prompt := Button.new()
	show_prompt.text = "Istruzioni al modello"
	show_prompt.toggle_mode = true
	show_prompt.toggled.connect(func(on: bool) -> void:
		_system_preview.visible = on
		_topics_label.visible = not on
		_refresh_topics())
	buttons.add_child(show_prompt)

	side.add_child(HSeparator.new())
	_rapport_label = UiStyle.label("", 15)
	side.add_child(_rapport_label)
	var slider := HSlider.new()
	slider.min_value = -50
	slider.max_value = 100
	slider.step = 5
	slider.value = rapport
	slider.value_changed.connect(func(v: float) -> void:
		rapport = v
		_refresh_topics())
	side.add_child(slider)
	side.add_child(UiStyle.label("Nel gioco vero l'intesa la decide la simulazione (fiducia, affetto, sospetto). Qui la sposti a mano per vedere cosa cambia.", 12, UiStyle.TEXT_DIM))
	var hint := side.get_child(side.get_child_count() - 1) as Label
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	side.add_child(UiStyle.label("Cosa sta succedendo (facoltativo, come in un ramo di scena):", 13))
	_situation = LineEdit.new()
	_situation.placeholder_text = "es. Il forestiero ti ha appena dato cinque euro."
	_situation.text_changed.connect(func(_t: String) -> void: _refresh_topics())
	side.add_child(_situation)

	_topics_label = RichTextLabel.new()
	_topics_label.bbcode_enabled = true
	_topics_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_topics_label.add_theme_font_size_override("normal_font_size", 13)
	_topics_label.add_theme_color_override("default_color", UiStyle.TEXT)
	side.add_child(_topics_label)
	_system_preview = TextEdit.new()
	_system_preview.editable = false
	_system_preview.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_system_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_system_preview.visible = false
	_system_preview.add_theme_font_size_override("font_size", 12)
	side.add_child(_system_preview)


func _refresh_topics() -> void:
	_rapport_label.text = "Intesa con Bill: %d  (%s)" % [int(rapport), _mood_word(rapport)]
	var lines := PackedStringArray(["[b]Cosa Bill può dire adesso[/b]"])
	for t: DialogueTopic in TOPICS.topics:
		var level := t.level_for(rapport)
		var color := "#888" if level <= 1 else ("#e8c46a" if level == 2 else "#9fd27a")
		lines.append("[color=%s]• %s → %s[/color]" % [color, t.question, VoicePrompt.level_name(level)])
	lines.append("")
	lines.append("[color=#888]Grigio = solo la facciata. Giallo = mezza verità. Verde = tutta la verità. Le verità che non vedi qui il modello non le conosce.[/color]")
	_topics_label.text = "\n".join(lines)
	if _system_preview.visible:
		_system_preview.text = _system()


func _mood_word(r: float) -> String:
	if r < -20.0:
		return "ostile"
	if r < 15.0:
		return "diffidente"
	if r < 45.0:
		return "simpatia"
	if r < 70.0:
		return "fiducia"
	return "amico"


func _system() -> String:
	# stesso seme a ogni richiesta: gli esempi di voce non cambiano a metà chiacchierata
	var r := RandomNumberGenerator.new()
	r.seed = rng.seed
	return VoicePrompt.system_prompt(DEF, VoiceProfile.for_npc(NPC_ID), TOPICS, rapport, r, _situation.text if _situation != null else "")


# --- la conversazione --------------------------------------------------------------

func _on_send() -> void:
	var text := _input.text.strip_edges()
	if text == "" or client.busy:
		return
	if client.base_url == "":
		_add_line("[color=#c98a6b]Il modello non è ancora acceso: premi «Scarica e accendi il modello» a destra.[/color]")
		return
	_input.text = ""
	_add_line("[color=#bbb][b]Tu:[/b] %s[/color]" % _escape(text))
	var msgs := VoicePrompt.messages(_system(), history, text)
	history.append({"role": "user", "content": text})
	_thinking.text = "Bill ci pensa…"
	_send.disabled = true
	client.ask(VoicePrompt.request_body(client.model, msgs))


func _on_replied(raw: String, seconds: float) -> void:
	_send.disabled = false
	_thinking.text = ""
	var text := VoicePrompt.clean(raw, DEF.display_name)
	if text == "":
		text = "…"
	history.append({"role": "assistant", "content": text})
	_save_memory()
	if client.last_timings != "":
		_thinking.text = client.last_timings
	_add_line("[color=#f0e0b0][b]Bill:[/b][/color] %s  [color=#777](%.1f s)[/color]" % [_escape(text), seconds])
	_talk_left = clampf(text.length() * TALK_SECONDS_PER_CHAR, 1.5, 8.0)
	_input.grab_focus()


func _on_failed(text: String) -> void:
	_send.disabled = false
	_thinking.text = ""
	# la frase del giocatore resta senza risposta: la togliamo dalla storia
	if not history.is_empty() and str((history.back() as Dictionary).get("role", "")) == "user":
		history.pop_back()
	_add_line("[color=#c98a6b]%s[/color]" % _escape(text))


func _on_status(text: String, ok: bool) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", Color(0.62, 0.82, 0.48) if ok else UiStyle.WARNING)


func _on_reset() -> void:
	history.clear()
	_save_memory()
	_log.clear()
	_add_line("[color=#999]Si ricomincia. Bill non si ricorda niente.[/color]")


## La chiacchierata della volta prima: Bill se la ricorda e la si rivede.
func _load_memory() -> void:
	if not FileAccess.file_exists(MEMORY_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(MEMORY_PATH))
	if not (data is Array) or (data as Array).is_empty():
		return
	for m: Variant in data:
		if m is Dictionary:
			var role := str((m as Dictionary).get("role", ""))
			var content := str((m as Dictionary).get("content", ""))
			if (role == "user" or role == "assistant") and content != "":
				history.append({"role": role, "content": content})
	_add_line("[color=#999]L'ultima volta vi eravate detti questo (premi «Ricomincia» per fargli dimenticare tutto):[/color]")
	for m: Dictionary in history:
		var who := "Tu" if m.role == "user" else "Bill"
		_add_line("[color=#777][b]%s:[/b] %s[/color]" % [who, _escape(str(m.content))])


func _save_memory() -> void:
	DirAccess.make_dir_recursive_absolute(MEMORY_PATH.get_base_dir())
	var keep := history.slice(maxi(0, history.size() - MEMORY_KEEP))
	var f := FileAccess.open(MEMORY_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(keep))
		f.close()


func _add_line(bbcode: String) -> void:
	_log.append_text(bbcode + "\n\n")


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
