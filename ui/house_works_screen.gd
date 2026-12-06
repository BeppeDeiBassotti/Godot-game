class_name HouseWorksScreen
extends CanvasLayer
## La finestra dei lavori di casa (scheda 21, passo C3): si apre con E dal cantiere
## (world/cantiere_casa.gd). Per ogni lavoro dice a che punto è e cosa manca, e ha due
## bottoni: "Posa i materiali" (quelli che hai addosso) e "Lavora un'ora" (il tempo
## passa davvero). Non decide niente: le righe vengono da RenovationView, i gesti
## passano da WorldState.house_works. Si chiude con E, Esc o Tab.

const LOCK_SOURCE := &"cantiere"
const WIDTH := 620.0

var _reader: Node
var _summary: Label
var _note: Label
var _list: VBoxContainer
var _scroll: ScrollContainer


## Apre la finestra per `reader` (il giocatore).
static func open_for(reader: Node) -> void:
	if reader == null or (reader.has_method("controls_locked") and reader.controls_locked()):
		return
	var screen := HouseWorksScreen.new()
	screen._reader = reader
	reader.add_child(screen)
	screen._build()
	if reader.has_method("lock_controls"):
		reader.lock_controls(LOCK_SOURCE, true)
	Audio.play_ui(&"ui_apri", -8.0)


func _build() -> void:
	layer = 12
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(22.0, Color(0.16, 0.13, 0.09, 0.96)))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(WIDTH, 0)
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var head := UiStyle.label("LAVORI DI CASA", 20, UiStyle.HIGHLIGHT)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	_summary = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_summary)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(WIDTH, 430)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	_scroll.add_child(_list)
	box.add_child(HSeparator.new())
	_note = UiStyle.label("", 13, UiStyle.HIGHLIGHT)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(WIDTH, 0)
	box.add_child(_note)
	var hint := UiStyle.label("E, Esc o Tab: chiudi", 12, UiStyle.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	_refresh()


func _refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var works: WorldHouse = WorldState.house_works
	var catalog: RenovationCatalog = WorldState.house_jobs
	var state: HouseState = WorldState.house
	var player: AgentState = WorldState.agents.get(AgentState.PLAYER_ID)
	var inventory: Inventory = player.inventory if player != null else null
	_summary.text = RenovationView.summary(catalog, state)
	var area := &""
	for row in RenovationView.rows(catalog, state, inventory, works.item_names(), works.people_names()):
		if row["area"] != area:
			area = row["area"]
			_list.add_child(HSeparator.new())
			_list.add_child(UiStyle.label(String(RenovationRules.AREA_NAMES.get(area, String(area))).to_upper(), 11, UiStyle.TEXT_DIM))
		_add_row(row)


func _add_row(row: Dictionary) -> void:
	var done: bool = row["status"] == RenovationRules.Status.DONE
	var locked: bool = row["status"] == RenovationRules.Status.LOCKED
	var title := UiStyle.label("%s%s  ·  %s" % ["✓ " if done else "", row["label"], row["state"]], 15,
		UiStyle.TEXT_DIM if done or locked else UiStyle.TEXT)
	_list.add_child(title)
	_list.add_child(_wrapped(String(row["story"]), 12, UiStyle.TEXT_DIM))
	for note: String in row["notes"]:
		_list.add_child(_wrapped(note, 13, UiStyle.TEXT))
	if done:
		return
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	_list.add_child(buttons)
	var job_id: StringName = row["id"]
	if not (row["deliver"] as Dictionary).is_empty():
		_button(buttons, "Posa i materiali", _deliver.bind(job_id))
	if bool(row["can_work"]):
		_button(buttons, "Lavora un'ora", _work.bind(job_id))
	if buttons.get_child_count() == 0:
		buttons.queue_free()


func _deliver(job_id: StringName) -> void:
	var works: WorldHouse = WorldState.house_works
	var moved := works.deliver(job_id)
	_note.text = RenovationView.delivered_text(moved, WorldState.house_jobs.find(job_id), works.item_names())
	if not moved.is_empty():
		Audio.play_ui(&"ui_clic", -6.0)
	_refresh()


func _work(job_id: StringName) -> void:
	var job: RenovationJob = WorldState.house_jobs.find(job_id)
	var used: float = WorldState.house_works.work_slice(job_id)
	if used <= 0.0:
		_note.text = RenovationRules.why_not(job, WorldState.house, _inventory())
	elif WorldState.house.is_done(job_id):
		_note.text = "Fatto: %s. %s" % [job.label, job.after_text]
	else:
		_note.text = "Hai lavorato %s. Sono le %s." % [RenovationView.hours_long(used), Agenda.clock(GameClock.time.total_hours)]
	_refresh()


func _inventory() -> Inventory:
	var player: AgentState = WorldState.agents.get(AgentState.PLAYER_ID)
	return player.inventory if player != null else null


func _wrapped(text: String, size: int, color: Color) -> Label:
	var l := UiStyle.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(WIDTH - 20.0, 0)
	return l


func _button(parent: Control, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 30)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)


func _input(event: InputEvent) -> void:
	for action: StringName in [&"interact", &"ui_cancel", &"inventory"]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			close()
			return


func close() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_reader) and _reader.has_method("lock_controls"):
		_reader.lock_controls(LOCK_SOURCE, false)
	Audio.play_ui(&"ui_chiudi", -8.0)
	queue_free()
