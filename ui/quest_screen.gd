class_name QuestScreen
extends CanvasLayer
## Il menu delle missioni (tasto M): quelle in corso con i passi (fatto o da fare, i
## consigli, la ricompensa) e quelle finite. Non decide niente: legge WorldState.quests
## e le righe di QuestRules.progress(). Si crea da codice come figlio del giocatore
## (Player._ready) e blocca i comandi finché è aperto, come il taccuino.
## Vedi docs/sistemi/missioni.md.

const LOCK_SOURCE := &"missioni"
const EMPTY := "Nessuna missione, per ora. Fatti conoscere: chi in paese si fida di te, prima o poi, ti chiede una mano."
const DONE_MARK := "✓"
const TODO_MARK := "○"

var character: Character
var is_open := false

var _root: Control
var _page: VBoxContainer
var _date: Label
## I valori delle condizioni dei passi (QuestFacts), presi una volta per apertura.
var _values: Dictionary = {}


func _ready() -> void:
	layer = 11
	character = get_parent() as Character
	_build()
	_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"missions"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	# Non sopra un'altra finestra (dialogo, inventario, taccuino) che ha già bloccato i comandi.
	if character != null and character.has_method("controls_locked") and character.controls_locked():
		return
	is_open = true
	Audio.play_ui(&"pagina", -6.0)
	_root.visible = true
	refresh()
	if character != null and character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, true)


func close() -> void:
	if is_open:
		Audio.play_ui(&"pagina", -9.0)
	is_open = false
	_root.visible = false
	if character != null and character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, false)


func refresh() -> void:
	_values = {}
	_date.text = GameClock.time.formatted()
	for child in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	var book: QuestLog = WorldState.quests
	var active: Array[QuestDefinition] = []
	var done: Array[QuestDefinition] = []
	for id: StringName in WorldState.quest_defs:
		var def: QuestDefinition = WorldState.quest_defs[id]
		if book.is_active(id):
			active.append(def)
		elif book.is_done(id):
			done.append(def)
	if active.is_empty() and done.is_empty():
		_page.add_child(_line(EMPTY, 14, UiStyle.TEXT_DIM))
		return
	if not active.is_empty():
		_page.add_child(UiStyle.label("In corso", 13, UiStyle.TEXT_DIM))
		for def in active:
			_quest(def, false)
	if not done.is_empty():
		_page.add_child(UiStyle.label("Finite", 13, UiStyle.TEXT_DIM))
		for def in done:
			_quest(def, true)


func _quest(def: QuestDefinition, finished: bool) -> void:
	var now: float = GameClock.time.total_hours
	var player: AgentState = WorldState.agents.get(AgentState.PLAYER_ID)
	var knowledge: PlayerKnowledge = WorldState.player_knowledge
	_page.add_child(UiStyle.label(def.title, 18, UiStyle.TEXT_DIM if finished else UiStyle.HIGHLIGHT))
	var giver := _giver_name(def.giver)
	_page.add_child(_line(("Te l'ha chiesta %s. " % giver if not giver.begins_with("?") else "") + def.summary, 13, UiStyle.TEXT_DIM))
	if finished:
		var how := WorldState.quests.ending_of(def.id)
		var ending := def.ending(how)
		if ending != null:
			_page.add_child(_line("Com'è finita: %s" % ending.title, 15, UiStyle.TEXT))
			_page.add_child(_line(ending.epilogue, 13, UiStyle.TEXT_DIM))
		elif how == QuestLog.LOST:
			_page.add_child(_line("Non c'è più nessuno a cui dirlo.", 13, UiStyle.TEXT_DIM))
	else:
		if _values.is_empty():
			_values = WorldState.quest_works.values()
		for row in QuestRules.progress(def, WorldState.quests, player, knowledge, WorldState.ordinances, now, _values):
			var ok := bool(row["done"])
			var text := "%s  %s%s" % [DONE_MARK if ok else TODO_MARK, String(row["text"]), "  (facoltativo)" if bool(row["optional"]) else ""]
			_page.add_child(_line(text, 15, UiStyle.TEXT_DIM if ok else UiStyle.TEXT))
			if String(row["hint"]) != "":
				_page.add_child(_line("      " + String(row["hint"]), 12, UiStyle.TEXT_DIM))
	if def.reward_text != "" and not (finished and not def.endings.is_empty()):
		_page.add_child(_line(("Ricompensa: " if not finished else "Hai avuto: ") + def.reward_text, 13, UiStyle.WARNING if not finished else UiStyle.TEXT_DIM))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	_page.add_child(gap)


## Il nome di chi l'ha data, come lo conosce il giocatore.
static func _giver_name(id: StringName) -> String:
	var mind: NpcMind = WorldState.minds.get(id, WorldState.dead_minds.get(id))
	if mind == null:
		return String(id).capitalize()
	return Acquaintance.shown_name(WorldState.player_knowledge, id, mind.display_name)


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(BlurBackdrop.new(0.5))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(18.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(640, 0)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	head.add_child(UiStyle.label("Missioni", 22))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_date = UiStyle.label("", 13, UiStyle.TEXT_DIM)
	head.add_child(_date)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 4)
	scroll.add_child(_page)
	var hint := HBoxContainer.new()
	box.add_child(hint)
	hint.add_child(UiStyle.key_hint("M", "chiudi (anche Esc)"))


static func _line(text: String, size: int, color: Color) -> Label:
	var l := UiStyle.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
