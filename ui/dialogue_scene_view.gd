class_name DialogueSceneView
extends RefCounted
## Una scena scritta (in Ink o a mano, scheda 19) dentro la finestra di dialogo: mostra
## le battute una dopo l'altra (Spazio per andare avanti), poi le righe del giocatore,
## con la percentuale a destra per le prove e le righe spente con il motivo.
## La scena la fa girare SceneRun / InkSceneRun; le conseguenze le esegue
## WorldScenes.finish() quando la finestra si chiude. Qui c'è solo la presentazione.

## Colore delle righe del narratore (cosa si vede, non cosa si dice).
const NARRATOR_COLOR := Color(0.72, 0.7, 0.62)
const LINE_COLOR := Color(0.96, 0.95, 0.9)
const LOCKED_COLOR := Color(0.45, 0.44, 0.4)

var box: DialogueBox
var run: SceneRun
var mind: NpcMind
var here: StringName
## Gli altri abitanti della scena (TalkScene.with), fermi finché dura.
var others: Array[Node] = []
var _queue: Array[Dictionary] = []
var _options: Array[Dictionary] = []


func _init(p_box: DialogueBox, p_run: SceneRun, p_mind: NpcMind, p_here: StringName) -> void:
	box = p_box
	run = p_run
	mind = p_mind
	here = p_here
	_queue = run.spoken.duplicate()


## Spazio / Invio / E: finisce di scrivere la battuta, o passa alla prossima, o chiude.
func advance() -> void:
	if box._typing:
		box._finish_typing()
	elif not _queue.is_empty():
		show_next()
	elif run.is_over():
		box.close()


## Mostra la prossima battuta; dopo l'ultima, sotto compaiono le righe.
func show_next() -> void:
	if _queue.is_empty():
		_show_choices()
		return
	var s: Dictionary = _queue.pop_front()
	var who := StringName(s.get("speaker", &""))
	var text := _fill(String(s.get("text", "")))
	var narrator := who == SceneBeat.NARRATOR
	box._log(mind.npc_id, ("(%s)" % text) if narrator else "%s: «%s» [scena]" % [_name_of(who), text])
	box.line_label.text = text if narrator else "«%s»" % text
	box.line_label.add_theme_color_override(&"font_color", NARRATOR_COLOR if narrator else LINE_COLOR)
	if not narrator:
		box.name_label.text = _name_of(who)
	box.line_label.visible_characters = 0
	box._typing = true
	if _queue.is_empty():
		_show_choices()
		box.hint_label.text = "Spazio: salta"
	else:
		_clear_choices()
		box.hint_label.text = "Spazio: avanti"
	box._set_choices_shown(false)


func choose(index: int) -> void:
	if box._typing:
		box._finish_typing()
		return
	if not _queue.is_empty():
		show_next()
		return
	if run.is_over():
		box.close()
		return
	if index < 0 or index >= _options.size() or _options[index]["locked"]:
		return
	Audio.play_ui(&"ui_clic", -10.0)
	var choice: SceneChoice = _options[index]["choice"]
	var passed := true
	if choice.is_check():
		var kind: Persuasion.Kind = Persuasion.Kind[String(choice.check)]
		passed = Persuasion.passes(float(_options[index]["chance"]), mind.npc_id, kind, WorldState.make_context())
	box._log(mind.npc_id, "tu: «%s» (scena%s)" % [LineGrammar.player_line(_fill(choice.text), mind),
		", prova %s %s" % [choice.check, "riuscita" if passed else "fallita"] if choice.is_check() else ""])
	run.choose(choice, passed)
	# TODO(0.12): con InkSceneRun.free_topic acceso e WorldState.scene_works.free_voice
	# pronto, qui il giocatore scriverà e l'abitante risponderà con la voce libera (LLM).
	_queue = run.spoken.duplicate()
	show_next()


## La scena è finita o il giocatore chiude: le conseguenze passano dalle porte di sempre.
func finish(walked_off := false) -> void:
	box.line_label.remove_theme_color_override(&"font_color")
	for other in others:
		if is_instance_valid(other):
			other.call(&"end_conversation")
	WorldState.scene_works.finish(run, mind, here, walked_off)


func _clear_choices() -> void:
	for c in box.choices_box.get_children():
		box.choices_box.remove_child(c)
		c.queue_free()


func _show_choices() -> void:
	_clear_choices()
	_options = run.options(WorldState.scene_works.values(mind, here)) if not run.is_over() else ([] as Array[Dictionary])
	if _options.is_empty():
		_add_button("1.  (Fine)", Color(0.85, 0.82, 0.74), 0, false)
		return
	for i in _options.size():
		var o: Dictionary = _options[i]
		var choice: SceneChoice = o["choice"]
		var label := LineGrammar.player_line(_fill(choice.text), mind)
		if o["locked"]:
			label = "%s   (%s)" % [label, o["hint"]]
		var b := _add_button("%d.  %s" % [i + 1, label], LOCKED_COLOR if o["locked"] else Color(0.85, 0.82, 0.74), i, o["locked"])
		if float(o["chance"]) >= 0.0 and not o["locked"]:
			_add_chance(b, float(o["chance"]), o["factors"])


func _add_button(text: String, color: Color, index: int, locked: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = locked
	b.add_theme_font_size_override(&"font_size", DialogueBox.CHOICE_FONT_SIZE)
	b.add_theme_color_override(&"font_color", color)
	b.add_theme_color_override(&"font_disabled_color", color)
	b.add_theme_color_override(&"font_hover_color", Color(1.0, 0.85, 0.45))
	b.pressed.connect(box.choose.bind(index))
	box.choices_box.add_child(b)
	return b


## La percentuale a destra, con il colore della fascia, e i motivi passando sopra.
func _add_chance(b: Button, chance: float, factors: PackedStringArray) -> void:
	var percent := Persuasion.shown(chance)
	var l := Label.new()
	l.text = "%d%%" % percent
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", DialogueBox.CHOICE_FONT_SIZE)
	l.add_theme_color_override(&"font_color", DialogueBox.CHANCE_COLORS[Persuasion.band(percent)])
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_right = -DialogueBox.CHANCE_MARGIN
	b.add_child(l)
	var why := " · ".join(factors) if not factors.is_empty() else "Nessun motivo particolare"
	b.mouse_entered.connect(func() -> void: box.hint_label.text = why)


## <<Lei|tu>> e {tuo_nome}, come nelle altre battute.
func _fill(text: String) -> String:
	var t := LineGrammar.register(text, LineGrammar.uses_tu(mind, LineGrammar.PLAYER))
	var name := mind.player_alias.name if mind.player_alias.name != "" else "forestiero"
	return LineGrammar.finish(t, {"tuo_nome": name})


func _name_of(who: StringName) -> String:
	var other: NpcMind = WorldState.minds.get(who, mind) if who != &"" else mind
	return Acquaintance.shown_name(WorldState.player_knowledge, other.npc_id, other.display_name)
