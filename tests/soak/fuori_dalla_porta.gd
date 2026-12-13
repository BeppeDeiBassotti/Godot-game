extends SceneTree
## Prova breve (scheda 24, prova di gioco del 13/12/2026): il giocatore è chiuso in casa di
## Don Livio, porta chiusa a chiave, e l'appuntato lo insegue. L'appuntato non deve
## sbattere contro l'anta (prima: bloccato più volte alla porta): si ferma davanti, fuori,
## e aspetta. Uso:
##   godot --headless --fixed-fps 30 --path . --script res://tests/soak/fuori_dalla_porta.gd

const HOUSE := &"casa_don_livio"
const SETTLE_FRAMES := 90
const RUN_FRAMES := 30 * 40   # 40 secondi di fisica

var _frame := 0
var _ws: Node
var _cop: CharacterBody3D
var _cop_id: StringName
var _door: Node3D
var _stuck_before := 0
var _waited := false
var _recoveries := 0
var _t := 0


func _initialize() -> void:
	root.get_node(^"GameClock").time = GameTime.starting_at(2, 15.0)
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	var region := get_first_node_in_group(&"navigazione")
	if region == null or not bool(region.get(&"baked")):
		return false
	_frame += 1
	if _frame < SETTLE_FRAMES:
		return false
	if _ws == null:
		_ws = root.get_node(^"WorldState")
		_cop_id = root.get_node(^"WorldState").policing.officer()
		for n in get_nodes_in_group(&"npc"):
			if n.get(&"character_id") == _cop_id:
				_cop = n as CharacterBody3D
		for n in get_nodes_in_group(&"porte"):
			if n.get(&"lock_id") == HOUSE:
				_door = n as Node3D
		if _cop == null or _door == null:
			print("FALLITO: manca l'appuntato (%s) o la porta di %s" % [_cop_id, HOUSE])
			quit(1)
			return true
		var player := get_first_node_in_group(&"player") as CharacterBody3D
		player.global_position = (_door.call(&"inside_point", 3.0) as Vector3) + Vector3.UP * 0.2
		_door.call(&"close")
		_ws.locks.set_locked(HOUSE, true)
		_cop.global_position = (_door.call(&"outside_point", 9.0) as Vector3) + Vector3.UP * 0.2
		_ws.law.start_pursuit(AgentState.PLAYER_ID, root.get_node(^"GameClock").time.total_hours)
		_stuck_before = _ws.stuck_log.size()
		_cop.get(&"navigation").recovery_tried.connect(func(a: Variant = null, b: Variant = null, _c: Variant = null) -> void:
			if _cop.global_position.distance_to(_door.call(&"doorway_center") as Vector3) < 4.0:
				_recoveries += 1  # contano solo quelli davanti alla porta
			print("  rimedio a %ds: %s %s pos=%s" % [int(_t / 30.0), a, b, _cop.global_position.snappedf(0.1)]))
		print("Giocatore chiuso in %s, %s lo insegue da %.1f m" % [HOUSE, _cop_id, _cop.global_position.distance_to((_door.call(&"doorway_center") as Vector3))])
		return false
	# lo "sente" lì dentro: sa dov'è anche senza vederlo
	var mind: NpcMind = _ws.minds[_cop_id]
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null:
		aw = Awareness.new()
		aw.target_id = AgentState.PLAYER_ID
		mind.awareness[AgentState.PLAYER_ID] = aw
	aw.detected = true
	_ws.law.pursuit = AgentState.PLAYER_ID  # il caso qui non conta: conta il corpo che insegue
	aw.level = 1.0
	_t += 1
	if _t % 150 == 0:
		print("  %ds: pos=%s doing=%s az=%s pursuit=%s" % [int(_t / 30.0), _cop.global_position.snappedf(0.1), _cop.get(&"body_doing"), mind.current.id if mind.current != null else &"-", _ws.law.pursuit])
	var wait_at: Vector3 = _door.call(&"outside_point", 1.9)
	var flat := Vector2(wait_at.x - _cop.global_position.x, wait_at.z - _cop.global_position.z).length()
	# l'appuntato con un colpevole da cercare bussa e poi la sfonda (BreakIn): conta che
	# prima si sia fermato davanti alla porta, senza sbatterci contro
	if flat < 1.5 and bool(_ws.locks.is_locked(HOUSE)):
		_waited = true
	if _t < RUN_FRAMES:
		return false
	var stuck: int = _ws.stuck_log.size() - _stuck_before
	print("%s dopo 40 s: a %.1f m dal punto davanti alla porta, rimedi da bloccato davanti alla porta %d, richieste d'aiuto %d, fa: %s" % [_cop_id, flat, _recoveries, stuck, _cop.get(&"body_doing")])
	var ok: bool = _waited and _recoveries == 0 and stuck == 0
	print("=== Fuori dalla porta: %s ===" % ("tutto a posto" if ok else "FALLITO"))
	quit(0 if ok else 1)
	return true
