class_name DialogueBox
extends CanvasLayer
## Finestra di dialogo con un NPC, in stile gioco di ruolo: il giocatore si
## ferma e guarda l'NPC, in basso compaiono il nome, la battuta dell'NPC e le
## righe numerate (argomenti, chiacchiere, opinioni, voci). Si sceglie col
## mouse o coi tasti 1–9; Esc chiude. Quando la conversazione lo permette
## (DialogueSession.can_type()) sotto le righe c'è un campo per rispondere con
## parole proprie: T o un clic per scriverci, Invio per dire, Esc per lasciar stare.
##
## Qui c'è solo la presentazione: la conversazione è DialogueSession (sim/);
## le chiacchiere e le voci inventabili sono in data/dialogue/scelte_base.tres,
## gli argomenti di ogni NPC in data/dialogue/argomenti/<npc>.tres.

const SCENE_PATH := "res://ui/dialogue_box.tscn"
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
## Il mini-modello che capisce le frasi scritte (tools/frasi/addestra.py lo rigenera).
const PHRASE_MODEL: PhraseModel = preload("res://data/dialogue/modello_frasi.tres")
## Caratteri al secondo con cui compare la battuta dell'NPC (valore in data/feeling/giocatore.tres).
## La casualità delle parole storpiate (non tocca quella della simulazione).
var _rng := RandomNumberGenerator.new()
var type_speed: float = 90.0
## Oltre questa distanza (m) dall'NPC il dialogo si chiude da solo (CallOut).
const MAX_DISTANCE := CallOut.TALK_DISTANCE
## Quella di questo dialogo: più lunga se l'ha aperto l'abitante chiamando il giocatore
## (dialogo forzato: le scale, l'appuntato, un allarme).
var _keep_distance := MAX_DISTANCE
## Ogni quanti secondi guarda se l'abitante deve tagliare e andarsene (Npc.breaks_off).
const BREAK_CHECK_SECONDS := 0.5
var _check_left := 0.0

var session: DialogueSession
## Una scena scritta (scheda 19, anche in Ink) al posto della conversazione di sempre.
var scene_view: DialogueSceneView
var npc: Node3D
var player: Node3D
var _choices: Array[DialogueOption] = []
var _learned_shown := 0
var _heard_shown := 0
var _typing := false
## Le frasi della battuta da mostrare una alla volta (DialogueSession.npc_beats) e quella a schermo.
var _pages: PackedStringArray = []
var _page := 0
## Borbottio (sim/audio/babble_voice.gd): sillabe già pronte per la voce di chi parla.
var _babble_bank: Array[AudioStreamWAV] = []
var _babble_gap := 0.0
var _babble_wait := 0.0
var _babble_rng := RandomNumberGenerator.new()
var _babble_player: AudioStreamPlayer
var _choices_tween: Tween
## Il campo per scrivere la risposta, e come è stata capita l'ultima frase scritta.
var _answer_edit: LineEdit
var _understood := ""
## La voce con Claude per gli abitanti che ce l'hanno (ui/voce_ai/, per ora Ernesto).
var _ai: DialogueAiVoice
## Si sta aspettando la risposta di Claude: niente scelte, niente tasti.
var _waiting_ai := false
## La battuta a schermo l'ha scritta Claude: si vede in azzurro (richiesta dell'utente,
## 12/12/2026), quelle scritte dal gioco restano del colore di sempre.
var _ai_line := false
const LINE_COLOR := Color(0.96, 0.95, 0.9)
const AI_LINE_COLOR := Color(0.55, 0.76, 1.0)
const HINT_AI := "T: scrivi quello che vuoi dire (risponde Claude con la voce di %s)"
const HINT_AI_KEY := "T: incolla qui la chiave API di Claude e premi Invio, per far parlare %s con Claude"
## Grandezza del testo delle risposte e quanto ci mettono a comparire.
const CHOICE_FONT_SIZE := 14
## Cosa suggerisce il campo di scrittura, secondo la domanda che l'abitante ha fatto.
const HINT_CHALLENGE := "T: rispondi con parole tue (per esempio: l'ho trovato in piazza ieri sera  ·  me l'ha dato Rosa)"
const HINT_DEAL := "T: rispondi con parole tue (per esempio: ti do 3 euro  ·  è troppo caro  ·  affare fatto)"
const HINT_YES_NO := "T: rispondi con parole tue (per esempio: volentieri, ci sarò  ·  stasera non posso)"
const CHOICES_FADE_SECONDS := 0.15

@onready var root: Control = $Root
## Il colore di una domanda già fatta.
const ASKED_COLOR := Color(0.55, 0.54, 0.5)
## La percentuale di riuscita a destra della riga: difficile, incerto, facile (Persuasion.band).
const CHANCE_COLORS := {-1: UiStyle.WARNING, 0: UiStyle.HIGHLIGHT, 1: UiStyle.WEAR}
const CHANCE_MARGIN := 12.0

@onready var name_label: Label = $Root/Panel/Margin/VBox/Testa/Nome
@onready var line_label: Label = $Root/Panel/Margin/VBox/Battuta
@onready var choices_box: VBoxContainer = $Root/Panel/Margin/VBox/Scelte
@onready var hint_label: Label = $Root/Panel/Margin/VBox/Testa/Aiuto


## Apre il dialogo con `p_npc` (un nodo con `mind`, actors/npc/npc.gd).
## Crea la finestra la prima volta che serve: non va messa a mano nelle scene.
## `at_door`: l'NPC è venuto ad aprire perché il giocatore ha bussato (VisitRules).
## `threshold`: l'ha fermato mentre saliva verso casa sua (ThresholdTalk).
## `trespass`: l'ha trovato in una stanza o nel cortile di casa sua (TrespassTalk.in_room() / in_yard()).
static func open_for(p_npc: Node3D, p_player: Node, at_door := false, threshold := false, trespass := {}) -> void:
	var tree := p_npc.get_tree()
	var box := tree.get_first_node_in_group(&"dialogue_box") as DialogueBox
	if box == null:
		box = (load(SCENE_PATH) as PackedScene).instantiate() as DialogueBox
		tree.current_scene.add_child(box)
	box.start(p_npc, p_player as Node3D, at_door, threshold, trespass)


var _shown_labels: PackedStringArray = []


func _ready() -> void:
	add_to_group(&"dialogue_box")
	root.visible = false
	_babble_player = AudioStreamPlayer.new()
	_babble_player.bus = &"Voci" if AudioServer.get_bus_index(&"Voci") >= 0 else &"Master"
	_babble_player.volume_db = -8.0
	add_child(_babble_player)
	_answer_edit = LineEdit.new()
	_answer_edit.placeholder_text = HINT_CHALLENGE
	_answer_edit.max_length = 240  # ci sta anche una chiave API incollata
	_answer_edit.context_menu_enabled = false
	_answer_edit.add_theme_font_size_override(&"font_size", CHOICE_FONT_SIZE)
	_answer_edit.text_submitted.connect(_on_answer_written)
	_answer_edit.visible = false
	choices_box.add_sibling(_answer_edit)
	_ai = DialogueAiVoice.new()
	add_child(_ai)


## Una riga di dialogo nel registro della partita (GameLog, categoria DIALOGO).
func _log(npc_id: StringName, text: String) -> void:
	GameLog.add(EventLog.Kind.DIALOGO, text, [npc_id, AgentState.PLAYER_ID] as Array[StringName])


## La riga scelta dal giocatore, com'era scritta, con argomento e percentuale se ci sono.
func _log_choice(index: int) -> void:
	var o: DialogueOption = _choices[index]
	var label := _shown_labels[index] if index < _shown_labels.size() else o.label
	var extra: PackedStringArray = [DialogueOption.Kind.find_key(o.kind)]
	if o.topic != null:
		extra.append("argomento " + String(o.topic.id))
	if o.person != &"":
		extra.append("su " + String(o.person))
	if o.chance >= 0:
		extra.append("riuscita %d%%" % o.chance)
	_log(session.mind.npc_id, "tu: «%s» (%s)" % [label, ", ".join(extra)])


func is_open() -> bool:
	return session != null or scene_view != null


## Sta parlando proprio con questo abitante?
static func talking_with(p_npc: Node3D) -> bool:
	var box := p_npc.get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	return box != null and box.is_open() and box.npc == p_npc


func start(p_npc: Node3D, p_player: Node3D, at_door := false, threshold := false, trespass := {}) -> void:
	if is_open() or p_npc == null or p_player == null:
		return
	npc = p_npc
	player = p_player
	var feel: Variant = p_player.get(&"feel")
	if feel is FeelParams:
		type_speed = feel.dialogue_type_speed
	var mind: NpcMind = npc.mind
	# chi è terrorizzato o cammina di fretta non si ferma: battuta sopra la testa (TalkGate)
	if not at_door and npc.has_method(&"brushes_off") and npc.call(&"brushes_off"):
		_log(mind.npc_id, "%s non si ferma a parlare e tira dritto (umore: %s)" % [mind.display_name, MoodRules.word(mind, GameClock.time.total_hours)])
		npc = null
		player = null
		return
	# l'appuntato che contesta un fatto (LawTalk) non lascia il posto a una scena scritta
	var hearing: bool = WorldState.law.hearing.get("officer", &"") == mind.npc_id
	if not at_door and not threshold and trespass.is_empty() and not hearing and _start_scene(mind):
		return
	_ai.refresh()  # la chiave può essere arrivata dalla sfera dopo il primo dialogo
	session = DialogueSession.start(mind, WorldState.make_context(), npc.dialogue_books(), MENU, WorldState.rng, _names(), npc.dialogue_topics(), WorldState.player_knowledge, threshold, trespass)
	session.at_door = at_door
	if at_door and npc.has_method(&"door_opening"):
		npc.door_opening(session)  # apre uno di famiglia: dice dov'è il padrone (DoorTalk)
	_keep_distance = CallOut.keep_distance(threshold or hearing or CallOut.pending(session))
	session.reader = ModelReader.new(PHRASE_MODEL)
	if not at_door and not threshold and trespass.is_empty() and not hearing:
		session.scene_row = WorldState.scene_works.ready(mind, TalkScene.ON_ROW, WorldState.npc_places.get(mind.npc_id, &""))
	session.player_inventory = p_player.get(&"inventory") as Inventory
	session.stock = WorldState.stock_of(mind.npc_id)  # quello che può vendere dai suoi mobili qui
	_learned_shown = 0
	_heard_shown = 0
	_log(mind.npc_id, "parli con %s%s · umore %s · stima per te %.0f" % [mind.display_name,
		" (alla porta)" if at_door else (" (sulla soglia)" if threshold else (" (fuori posto)" if not trespass.is_empty() else "")),
		MoodRules.word(mind, GameClock.time.total_hours), mind.regard_for(AgentState.PLAYER_ID)])
	_report_facts()
	if player.has_method("lock_controls"):
		player.lock_controls(&"dialogo", true)
	npc.begin_conversation(player)
	name_label.text = Acquaintance.shown_name(WorldState.player_knowledge, mind.npc_id, mind.display_name)
	root.visible = true
	_prepare_babble(mind)
	_show_line()


## Se c'è una scena scritta pronta quando gli si parla (WorldScenes.greeting), parte quella
## al posto della conversazione di sempre. Vero se è partita.
func _start_scene(mind: NpcMind) -> bool:
	var here: StringName = WorldState.npc_places.get(mind.npc_id, &"")
	var waiting := WorldState.scene_works.greeting(mind, here)
	if waiting == null:
		return false
	_play_scene(waiting, mind, here)
	return true


## Fa partire la scena `waiting` nella finestra: dal saluto o da una riga del menu.
func _play_scene(waiting: TalkScene, mind: NpcMind, here: StringName) -> void:
	scene_view = DialogueSceneView.new(self, WorldState.scene_works.begin(waiting, mind, here), mind, here)
	_log(mind.npc_id, "parli con %s: parte la scena scritta «%s» (%s)" % [mind.display_name, waiting.title, waiting.id])
	if player.has_method("lock_controls"):
		player.lock_controls(&"dialogo", true)
	npc.begin_conversation(player)
	for other in get_tree().get_nodes_in_group(&"npc"):
		if other != npc and other.get(&"mind") != null and waiting.with.has(other.mind.npc_id):
			other.begin_conversation(player)
			scene_view.others.append(other)
	_keep_distance = CallOut.keep_distance(false)
	name_label.text = Acquaintance.shown_name(WorldState.player_knowledge, mind.npc_id, mind.display_name)
	root.visible = true
	_answer_edit.visible = false
	_prepare_babble(mind)
	scene_view.show_next()


## `by_player`: è il giocatore che chiude o si allontana (a metà di una scena scritta conta
## come andarsene). Falso = è l'abitante che taglia corto.
func close(by_player := true) -> void:
	if not is_open():
		return
	if scene_view != null:
		var view := scene_view
		scene_view = null
		view.finish(by_player)
	if is_instance_valid(npc) and npc.get(&"mind") != null:
		_log((npc.mind as NpcMind).npc_id, "fine del dialogo con %s" % (npc.mind as NpcMind).display_name)
	session = null
	WorldState.quest_works.check()  # una denuncia o una scena appena finita può chiudere una missione
	_waiting_ai = false
	_answer_edit.release_focus()
	_answer_edit.visible = false
	root.visible = false
	if is_instance_valid(npc):
		npc.end_conversation()
	if is_instance_valid(player):
		if player.has_method("face_point"):
			player.face_point(null)
		if player.has_method("lock_controls"):
			player.lock_controls(&"dialogo", false)
	npc = null


## Esc su un dialogo forzato ancora senza risposta: il giocatore tira dritto e passa
## all'azione (CallOut.walked_off). Non è un incidente: ha le sue conseguenze, e
## l'abitante glielo grida dietro.
func _walk_off() -> void:
	if session == null or not CallOut.pending(session) or not is_instance_valid(npc):
		return
	var situation := CallOut.walked_off(session, WorldState.make_context())
	if situation == &"":
		return
	_log(session.mind.npc_id, "te ne vai senza rispondere a %s (%s)" % [session.mind.display_name, situation])
	if npc.has_method(&"say_line"):
		npc.say_line(LineGrammar.finish(npc.line_for(situation, CallOut.fallback(situation)), {}))


func choose(index: int) -> void:
	if scene_view != null:
		scene_view.choose(index)
		return
	if not is_open() or _typing or _more_pages() or _waiting_ai:
		return
	if session.over:
		close()
		return
	if index < 0 or index >= _choices.size():
		return
	Audio.play_ui(&"ui_clic", -10.0)
	if _garbled():
		index = SubstanceTalk.misfire(index, _choices.size(), _rng)  # strafatto: parte un'altra riga
	var asked_entry := session.entry_answer
	_log_choice(index)
	if _choices[index].kind == DialogueOption.Kind.SCENE:
		var scene := session.scene_row
		var who := session.mind
		session = null
		_play_scene(scene, who, WorldState.npc_places.get(who.npc_id, &""))
		return
	session.last_situation = &""  # così nel registro si vede la situazione di questa risposta, se c'è
	var row_label := _shown_labels[index] if index < _shown_labels.size() else _choices[index].label
	var spoke := session.choose_option(_choices[index], WorldState.make_context(), WorldState.rng)
	_report_facts()
	if session.entry_answer != asked_entry and npc.has_method(&"door_answered"):
		npc.door_answered(session.entry_answer == VisitRules.Answer.LET_IN)
	if spoke and DialogueAiVoice.pilots(session.mind) and _ai.speaks_for(session.mind) and _ai.has_key() and session.npc_line.strip_edges() != "":
		# guidato per intero dal modello (Bill AI): anche la risposta a una riga dei menu
		# la dice lui con parole sue; cosa è successo l'ha già deciso il gioco
		await _voice_with_ai(row_label, true)
	elif spoke:
		_show_line()
	else:
		_show_choices()  # si è solo passati a un altro elenco


## Il giocatore ha scritto la risposta e ha premuto Invio.
func _on_answer_written(text: String) -> void:
	_answer_edit.release_focus()
	if not is_open() or scene_view != null or _typing or _more_pages() or _waiting_ai:
		return
	var ai := _ai.speaks_for(session.mind)
	if ai and DialogueAiVoice.looks_like_key(text):
		_ai.set_key(text)
		_answer_edit.clear()
		_show_choices()
		hint_label.text = "Chiave salvata sul tuo PC: adesso %s risponde con Claude." % session.mind.first_name()
		return
	if not session.can_type() and not (ai and _ai.has_key() and not session.over and not session.busy):
		return
	var asked_entry := session.entry_answer
	if _garbled():
		text = SubstanceTalk.garble(text, _rng, SubstanceTalk.TYPED_WORD_CHANCE)
	session.last_situation = &""
	if not session.say_text(text, WorldState.make_context(), WorldState.rng):
		return
	if session.entry_answer != asked_entry and npc.has_method(&"door_answered"):
		npc.door_answered(session.entry_answer == VisitRules.Answer.LET_IN)
	_answer_edit.clear()
	var claim := session.last_claim
	_understood = ""
	if claim != null:
		_understood = "Ha capito: %s" % claim.summary(session.names) if not claim.is_empty() else "Non ha capito la frase"
	_log(session.mind.npc_id, "tu scrivi: «%s»%s" % [text, " · " + _understood.to_lower() if _understood != "" else ""])
	_report_facts()
	if ai and _ai.has_key():
		await _voice_with_ai(text)
		return
	_show_line()


## La simulazione ha già deciso la risposta (session.npc_line): Claude la ridice con la
## voce del personaggio. Se non arriva, resta la battuta scritta.
func _voice_with_ai(text: String, menu_row := false) -> void:
	var s := session
	var scripted := s.npc_line
	_waiting_ai = true
	_answer_edit.visible = false
	_set_choices_shown(false)
	line_label.text = "«…»"
	line_label.visible_characters = -1
	hint_label.text = "%s ci pensa…" % s.mind.first_name()
	var said := await _ai.reply(s, WorldState.make_context(), text, scripted, menu_row)
	_waiting_ai = false
	if session != s:
		return  # il dialogo si è chiuso nel frattempo
	_ai_line = said != ""
	if said != "":
		_pages = PackedStringArray([said])
		_log(s.mind.npc_id, "%s (voce di Claude): «%s» · il gioco aveva deciso: «%s» [%s]" % [s.mind.display_name, said, scripted, s.last_situation])
	else:
		_pages = DialogueSession.beat_pages(s.npc_beats, s.npc_line)
		_log(s.mind.npc_id, "%s: «%s» [%s] (Claude non ha risposto%s)" % [s.mind.display_name, scripted, s.last_situation,
			": " + _ai.last_error if _ai.last_error != "" else ""])
		if _ai.last_error != "":
			_understood = "Claude: %s, risponde il gioco" % _ai.last_error
	_page = 0
	_show_choices()
	_type_page()


func _process(delta: float) -> void:
	if not is_open():
		return
	if not is_instance_valid(npc) or not is_instance_valid(player) \
			or npc.global_position.distance_to(player.global_position) > _keep_distance:
		close()
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = BREAK_CHECK_SECONDS
		# il terrore arriva a dialogo aperto (uno sparo, un morto): taglia e se ne va
		if npc.has_method(&"breaks_off") and npc.call(&"breaks_off"):
			close(false)
			return
	if player.has_method("face_point"):
		player.face_point(npc.head_position())
	if _typing:
		var total := line_label.get_total_character_count()
		line_label.visible_characters = mini(total, line_label.visible_characters + maxi(1, int(type_speed * delta)))
		_babble(delta)
		if line_label.visible_characters >= total:
			_finish_typing()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if _answer_edit.has_focus():
		# sta scrivendo: i tasti vanno al campo; Esc lo lascia senza chiudere il dialogo
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_answer_edit.release_focus()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_walk_off()
		close()
		return
	if _waiting_ai:
		return  # aspetta la risposta di Claude: Esc chiude, il resto no
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and scene_view == null \
			and (_typing or _more_pages()):
		# un clic finisce la frase che si sta scrivendo, il successivo passa alla prossima
		get_viewport().set_input_as_handled()
		if _typing:
			_finish_typing()
		else:
			_next_page()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_T and _answer_edit.visible and not _typing:
		get_viewport().set_input_as_handled()
		_answer_edit.grab_focus()
		return
	var n := -1
	if key.keycode >= KEY_1 and key.keycode <= KEY_9:
		n = key.keycode - KEY_1
	elif key.keycode >= KEY_KP_1 and key.keycode <= KEY_KP_9:
		n = key.keycode - KEY_KP_1
	elif key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_E:
		if scene_view != null:
			scene_view.advance()
		elif _typing:
			_finish_typing()
		elif _more_pages():
			_next_page()
		elif session.over:
			close()
		get_viewport().set_input_as_handled()
		return
	if n < 0:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_typing()
	elif _more_pages():
		_next_page()
	else:
		choose(n)


## Mostra la battuta dell'NPC lettera per lettera. Le risposte sono già al loro
## posto ma trasparenti, e compaiono alla fine: così la finestra non cambia
## altezza mentre si legge e la battuta non salta verso l'alto.
func _show_line() -> void:
	_log(session.mind.npc_id, "%s: «%s»%s" % [session.mind.display_name, " / ".join(DialogueSession.beat_pages(session.npc_beats, session.npc_line)),
		" [%s]" % session.last_situation if session.last_situation != &"" else ""])
	_ai_line = false
	_pages = DialogueSession.beat_pages(session.npc_beats, session.npc_line)
	_page = 0
	_typing = true  # le risposte restano nascoste finché non tocca a loro
	_answer_edit.release_focus()
	_show_choices()
	_type_page()


func _more_pages() -> bool:
	return _page < _pages.size() - 1


func _next_page() -> void:
	_page += 1
	_type_page()


func _type_page() -> void:
	line_label.add_theme_color_override(&"font_color", AI_LINE_COLOR if _ai_line else LINE_COLOR)
	line_label.text = "«%s»" % _pages[_page]
	line_label.visible_characters = 0
	_typing = true
	_set_choices_shown(false)
	hint_label.text = "Spazio o clic: salta"


func _finish_typing() -> void:
	if not _typing:
		return
	_typing = false
	line_label.visible_characters = -1
	if _more_pages():
		hint_label.text = "Spazio o clic: continua  (%d/%d)" % [_page + 1, _pages.size()]
	else:
		_set_choices_shown(true)


## Le risposte restano nel layout anche quando sono nascoste (trasparenti e non cliccabili).
func _set_choices_shown(shown: bool) -> void:
	if _choices_tween != null:
		_choices_tween.kill()
		_choices_tween = null
	for c: Control in choices_box.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_STOP if shown else Control.MOUSE_FILTER_IGNORE
	_answer_edit.visible = shown and session != null and _can_write()
	if shown:
		_choices_tween = create_tween()
		_choices_tween.tween_property(choices_box, "modulate:a", 1.0, CHOICES_FADE_SECONDS)
		if scene_view == null:
			_update_hint()
	else:
		choices_box.modulate.a = 0.0


func _show_choices() -> void:
	for c in choices_box.get_children():
		choices_box.remove_child(c)
		c.queue_free()
	_choices = session.options()
	# le righe che sono una prova (ingannare, intimidire, convincere) hanno la percentuale
	Persuasion.annotate(_choices, session, WorldState.make_context())
	var labels: PackedStringArray = []
	for c in _choices:
		labels.append(PlayerTalk.fill(LineGrammar.player_line(c.label, session.mind), session.mind, WorldState.make_context().hour))
	if _garbled():
		for i in labels.size():
			labels[i] = SubstanceTalk.garble(labels[i], _rng)
	if session.over or labels.is_empty():
		labels = ["(Fine)"]
		session.over = true
	_shown_labels = labels
	var offered: PackedStringArray = []
	for i in labels.size():
		offered.append("%d. %s" % [i + 1, labels[i]])
	_log(session.mind.npc_id, "righe offerte: " + " | ".join(offered))
	for i in labels.size():
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, labels[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override(&"font_size", CHOICE_FONT_SIZE)
		# le domande già fatte restano in grigio: si vede a colpo d'occhio cosa c'è di nuovo
		var asked := i < _choices.size() and _choices[i].asked
		b.add_theme_color_override(&"font_color", ASKED_COLOR if asked else Color(0.85, 0.82, 0.74))
		b.add_theme_color_override(&"font_hover_color", Color(1.0, 0.85, 0.45))
		b.pressed.connect(choose.bind(i))
		if i < _choices.size() and _choices[i].chance >= 0:
			_add_chance(b, _choices[i])
		choices_box.add_child(b)
	if not _typing:
		choices_box.modulate.a = 1.0
		_answer_edit.visible = _can_write()
		_answer_edit.placeholder_text = _field_hint()
		_update_hint()


## La percentuale di riuscita a destra della riga, con il colore della fascia; passando
## sopra la riga, al posto degli aiuti in alto a destra compaiono i motivi (Persuasion.hint).
func _add_chance(b: Button, o: DialogueOption) -> void:
	var l := Label.new()
	l.text = "%d%%" % o.chance
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", CHOICE_FONT_SIZE)
	l.add_theme_color_override(&"font_color", CHANCE_COLORS[Persuasion.band(o.chance)])
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_right = -CHANCE_MARGIN
	b.add_child(l)
	var why := Persuasion.hint(o)
	b.mouse_entered.connect(func() -> void: hint_label.text = why)
	# a finestra chiusa i bottoni restano fino al prossimo dialogo: niente da aggiornare
	b.mouse_exited.connect(func() -> void:
		if is_open():
			_update_hint())


## Il campo per scrivere c'è quando l'abitante fa una domanda precisa, e sempre con chi
## parla con Claude (o per incollare la chiave, la prima volta).
func _can_write() -> bool:
	if session == null:
		return false
	if session.can_type():
		return true
	return _ai.speaks_for(session.mind) and not session.over and not session.busy


func _field_hint() -> String:
	if _ai.speaks_for(session.mind):
		var who := session.mind.first_name()
		return HINT_AI % who if _ai.has_key() else HINT_AI_KEY % who
	if session.awaits_yes_or_no():
		return HINT_YES_NO
	return HINT_DEAL if session.deal != null and session.challenge.is_empty() else HINT_CHALLENGE


func _update_hint() -> void:
	var hint := "1–%d o clic: rispondi · %s" % [choices_box.get_child_count(),
		"Esc: tiri dritto (ha le sue conseguenze)" if CallOut.pending(session) else "Esc: chiudi"]
	if _answer_edit.visible:
		hint = "T: rispondi con parole tue · " + hint
	if _understood != "":
		hint = "%s  ·  %s" % [_understood, hint]
		_understood = ""
	if session.learned.size() > _learned_shown:
		_learned_shown = session.learned.size()
		hint = "Hai scoperto qualcosa di nuovo  ·  " + hint
	if session.heard_of.size() > _heard_shown:
		var fresh: Array[String] = []
		for id: StringName in session.heard_of.slice(_heard_shown):
			fresh.append(MemoryText.name_of(id, session.names))
		_heard_shown = session.heard_of.size()
		hint = "Ora sai chi è: %s  ·  %s" % [", ".join(fresh), hint]
	hint_label.text = hint


## Prepara poche sillabe con il timbro di chi parla (altezza e velocità per
## NPC, spostate dall'umore). Costa pochissimo: qualche millisecondo a dialogo.
func _prepare_babble(mind: NpcMind) -> void:
	var height: float = npc.definition.height_scale if "definition" in npc and npc.definition != null else 1.0
	var voice := BabbleVoice.for_speaker(mind.npc_id, height, mind.satisfaction)
	_babble_gap = voice.gap_seconds()
	_babble_rng.seed = hash(String(mind.npc_id))
	_babble_bank.clear()
	for i in BabbleVoice.BANK_SIZE:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = BabbleVoice.MIX_RATE
		wav.data = BabbleVoice.to_pcm16(voice.syllable(_babble_rng))
		_babble_bank.append(wav)


## Una sillaba ogni tanto mentre compaiono le lettere (non sugli spazi e la punteggiatura).
func _babble(delta: float) -> void:
	_babble_wait -= delta
	if _babble_bank.is_empty() or _babble_wait > 0.0:
		return
	var i := line_label.visible_characters - 1
	if i < 0 or i >= line_label.text.length():
		return
	var ch := line_label.text[i]
	if ch == " " or ".,;:!?«»…-'\"".contains(ch):
		return
	_babble_player.stream = _babble_bank[_babble_rng.randi() % _babble_bank.size()]
	_babble_player.pitch_scale = _babble_rng.randf_range(0.95, 1.06)
	_babble_player.play()
	_babble_wait = _babble_gap * BabbleVoice.CHARS_PER_SYLLABLE * 0.7


func _report_facts() -> void:
	var place: StringName = WorldState.npc_places.get(session.mind.npc_id, &"")
	for fact in session.take_facts():
		fact.place = place
		# TODO(0.10): testimoni = chi è vicino e sente (percezione, scheda 20), non solo l'NPC.
		var witnesses: Array[StringName] = [session.mind.npc_id]
		RumorBus.report(fact, witnesses)


func _names() -> Dictionary:
	var names := {}
	for mind: NpcMind in WorldState.minds.values():
		# il nome di battesimo; "Don Livio" resta intero
		var first := mind.first_name()
		names[mind.npc_id] = first + " " + mind.display_name.get_slice(" ", 1) if first == "Don" else first
	return names


## Vero se il giocatore è strafatto e le parole gli scappano (SubstanceRules, scheda 16).
func _garbled() -> bool:
	var agent := player.get(&"agent") as AgentState if is_instance_valid(player) else null
	return agent != null and not agent.condition.effects.is_empty() and SubstanceRules.garbles_talk(agent.condition, GameClock.time.total_hours)
