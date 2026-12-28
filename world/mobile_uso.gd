class_name UsableFixture
extends StaticBody3D
## Un mobile che il giocatore usa col tasto E per un bisogno: il materasso lercio, il
## rubinetto arrugginito, il secchio, i gabinetti delle case e le latrine. Fa la stessa
## attività degli abitanti (`activity`, una NpcAction di data/attivita/, R3): mentre la
## fa, WorldState.player_doing la applica ai bisogni (NeedRules.step) e il tempo corre
## più in fretta, così bere dura pochi secondi e una notte di sonno mezzo minuto.
## Messi da tools/modelli/genera_paese.py dai `mobili` delle case.

## Quanto corre il tempo mentre si dorme, e mentre si fa il resto.
const SLEEP_SPEED := 40.0
const USE_SPEED := 10.0
## Sopra questo valore il bisogno non c'è: "non ne hai bisogno".
const NOT_NEEDED := 92.0
## Si va a dormire solo con l'energia sotto questo valore.
const SLEEPY := 75.0
const LOCK := &"mobile"

@export var display_name := "Mobile"
@export var activity: NpcAction
## Seconda attività dello stesso mobile (il rubinetto fa anche sciacquarsi): si fa
## quella del bisogno più basso.
@export var alt_activity: NpcAction
## Di chi è (per ora solo un'informazione; &"player" = casa del giocatore).
@export var owner_id: StringName = &""

var _user: Node
var _doing: NpcAction
var _since := 0.0
var _until := 0.0
var _old_speed := 1.0
var _screen: CanvasLayer
var _shade: ColorRect
var _caption: Label
## Il fotogramma in cui ha cominciato: lo stesso tasto E che l'ha fatto partire arriva
## anche a _unhandled_input di questo mobile (il giocatore non lo segna come gestito) e
## lo fermava subito. Si smette solo con un tasto premuto dopo.
var _started_frame := -1


func _ready() -> void:
	add_to_group(&"mobili_uso")


func interaction_hint() -> String:
	var a := _choose(_player_agent())
	if a == null:
		return ""
	return "E: %s (%s)" % [a.display_name.to_lower(), display_name.to_lower()]


func interact(by: Node) -> void:
	if _user != null:
		_stop()
		return
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID:
		return
	if agent.needs.is_empty():
		agent.needs = NeedRules.player_needs()
	var a := _choose(agent)
	if a == null:
		return
	var need: Need = agent.needs.get(_main_need(a))
	if a.id == &"dormire" and need != null and need.value > SLEEPY:
		_toast(by, "Non hai sonno.")
		return
	if a.id != &"dormire" and need != null and need.value > NOT_NEEDED:
		_toast(by, "Non ne hai bisogno.")
		return
	if owner_id == AgentState.PLAYER_ID:
		a = WorldState.house_works.adapted(a)
	_user = by
	_doing = a
	_since = GameClock.time.total_hours
	_started_frame = Engine.get_process_frames()
	_until = GameClock.time.total_hours + NeedRules.hours_needed(agent, a)
	_old_speed = GameClock.speed
	GameClock.speed = SLEEP_SPEED if a.id == &"dormire" else USE_SPEED
	WorldState.player_doing = a
	if by.has_method("lock_controls"):
		by.lock_controls(LOCK, true)
	_show_screen(a)
	Audio.play_ui(SoundRules.fixture_sound(a.id), -6.0)


func _process(delta: float) -> void:
	if _user == null:
		return
	if not is_instance_valid(_user) or GameClock.time.total_hours >= _until:
		_stop()
		return
	if _shade != null:
		var target := 0.85 if _doing.id == &"dormire" else 0.0
		_shade.color.a = move_toward(_shade.color.a, target, delta)


func _unhandled_input(event: InputEvent) -> void:
	if _user == null:
		return
	if event.is_action_pressed("ui_cancel") and _doing != null and _doing.id == &"dormire" and _user.has_method("open_pause_menu"):
		# a letto Esc apre il menu di pausa: da lì si fa passare il tempo dormendo
		get_viewport().set_input_as_handled()
		_user.call("open_pause_menu")
		return
	if event.is_action_pressed("time_skip") and _doing != null and _doing.id == &"dormire" and _user.has_method("open_time_menu"):
		get_viewport().set_input_as_handled()
		_user.call("open_time_menu")
		return
	if Engine.get_process_frames() == _started_frame:
		return  # è lo stesso tasto che l'ha fatto cominciare
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		_stop()


func _exit_tree() -> void:
	if _user != null:
		_stop()


## Smette (finito, o il giocatore si è alzato): il tempo torna normale.
func _stop() -> void:
	var a := _doing
	GameClock.speed = _old_speed
	if WorldState.player_doing == a:
		WorldState.player_doing = null
	if is_instance_valid(_user):
		if _user.has_method("lock_controls"):
			_user.lock_controls(LOCK, false)
		if a != null:
			Audio.play_ui(SoundRules.fixture_end_sound(a.id, display_name), -6.0)
		if a != null and a.id == &"dormire":
			var how := WorldState.house_works.wake_up(GameClock.time.total_hours - _since) if owner_id == AgentState.PLAYER_ID else ""
			_toast(_user, ("Ti svegli. Sono le %s. %s" % [GameClock.time.formatted(), how]).strip_edges())
	_user = null
	_doing = null
	if _screen != null:
		_screen.queue_free()
		_screen = null
		_shade = null
		_caption = null


func _choose(agent: AgentState) -> NpcAction:
	return NeedRules.choose(agent, activity, alt_activity)


static func _main_need(a: NpcAction) -> StringName:
	return NeedRules.main_need(a)


func _player_agent() -> AgentState:
	return WorldState.agents.get(AgentState.PLAYER_ID)


func _show_screen(a: NpcAction) -> void:
	_screen = CanvasLayer.new()
	_screen.layer = 5
	_shade = ColorRect.new()
	_shade.color = Color(0.01, 0.01, 0.03, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_shade)
	_caption = UiStyle.label(_caption_for(a), 15, UiStyle.TEXT)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.offset_top = -150
	_caption.offset_bottom = -120
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_caption.add_theme_constant_override("outline_size", 4)
	_screen.add_child(_caption)
	add_child(_screen)


func _caption_for(a: NpcAction) -> String:
	match a.id:
		&"dormire":
			return "Dormi... (E per alzarti, Esc per dormire fino a un'ora)"
		&"gabinetto":
			return "Un attimo di raccoglimento... (E per smettere)"
	return "%s... (E per smettere)" % a.display_name


static func _toast(by: Node, text: String) -> void:
	for c in by.get_children():
		if c.has_method("toast"):
			c.toast(text)
			return
