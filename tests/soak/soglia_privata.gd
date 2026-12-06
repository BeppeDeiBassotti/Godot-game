extends SceneTree
## Soglia della parte privata, sulla scena vera: in ogni bottega o ufficio con una casa
## sopra, a locale aperto e con chi ci abita lì dentro, il giocatore messo qualche
## gradino più su viene fermato dal dialogo "Dove vai?" (ThresholdTalk); tra gli
## scaffali no.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/soglia_privata.gd

const WAIT_FRAMES := 25

var _f := 0
var _player: CharacterBody3D
var _cases: Array[Dictionary] = []
var _i := -1
var _phase := 0
var _wait := 0
var _errors := 0
var _ws: Node


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 20:
		return false
	if _player == null:
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		if _player == null:
			return false
		_ws = root.get_node("WorldState")
		_player.set_physics_process(false)
		_collect()
		# il paese sta fermo: le botteghe restano aperte come le mette la prova
		_ws.process_mode = Node.PROCESS_MODE_DISABLED
		print("=== Soglia privata: %d edifici ===" % _cases.size())
		return _next()
	_wait -= 1
	if _wait > 0:
		return false
	var c := _cases[_i]
	var box: Node = get_first_node_in_group(&"dialogue_box")
	var open: bool = box != null and box.call(&"is_open")
	if _phase == 0:
		if open:
			_fail("%s: fermato anche tra gli scaffali" % c["building"])
			box.call(&"close")
		_phase = 1
		_player.global_position = (c["floor"] as Vector3) + Vector3(0.0, 1.0, 0.0)
		var npc: Node3D = c["npc"]
		var to := _player.global_position - npc.global_position
		npc.rotation.y = atan2(-to.x, -to.z)
		# se n'è accorto (un banco in mezzo non deve far fallire la prova: qui si prova l'aggancio)
		var aw: Awareness = (npc.get(&"mind") as NpcMind).awareness_of(AgentState.PLAYER_ID)
		aw.level = 1.0
		aw.detected = true
		_wait = WAIT_FRAMES
		return false
	var session: DialogueSession = box.get(&"session") if open else null
	if session == null or session.last_situation not in [&"soglia_chiede", &"soglia_chiede_dura"]:
		_fail("%s: %s non ferma chi sale (dialogo %s)" % [c["building"], c["host"], "aperto su altro" if open else "non aperto"])
	else:
		print("  ok  %s: %s dice «%s»" % [c["building"], c["host"], session.npc_line])
	if open:
		box.call(&"close")
	return _next()


func _collect() -> void:
	var clock: Node = root.get_node("GameClock")
	var time: GameTime = clock.get(&"time")
	time.total_hours = floorf(time.total_hours / 24.0) * 24.0 + 24.0 + 10.5
	for n in get_nodes_in_group(&"character"):
		var mind: NpcMind = n.get(&"mind")
		if mind == null or mind.home_place == &"":
			continue
		var home: PlaceInfo = _ws.places.get(mind.home_place)
		if home == null:
			continue
		var building: StringName = _ws.buildings.building_at(home.position + Vector3(0.0, 1.0, 0.0))
		var public: PlaceInfo = _ws.places.get(building)
		if public == null or not ThresholdRules.guards(public, home, 10.5):
			continue
		_cases.append({"building": building, "host": mind.npc_id, "npc": n, "floor": public.position})
		print("  %s: locale a quota %.2f, casa di %s a quota %.2f" % [building, public.position.y, mind.npc_id, home.position.y])


func _next() -> bool:
	_i += 1
	if _i >= _cases.size():
		print("=== Soglia privata: %d errori ===" % _errors)
		quit(1 if _errors > 0 or _cases.is_empty() else 0)
		return true
	var c := _cases[_i]
	var npc: Node3D = c["npc"]
	var mind: NpcMind = npc.get(&"mind")
	# chi ci abita è giù nel locale, sveglio, e guarda verso il giocatore
	for n in get_nodes_in_group(&"character"):
		if n != _player:
			(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
	npc.process_mode = Node.PROCESS_MODE_INHERIT
	npc.set_physics_process(false)  # il corpo sta fermo, gli occhi (il nodo Perception) no
	if mind.is_asleep():
		mind.wake_up(root.get_node("GameClock").get(&"time").total_hours)
	var floor_pos: Vector3 = c["floor"]
	npc.global_position = floor_pos + Vector3(0.8, 0.0, 0.0)
	_ws.shops[c["building"]] = true
	_player.global_position = floor_pos
	_phase = 0
	_wait = WAIT_FRAMES
	return false


func _fail(text: String) -> void:
	_errors += 1
	print("  ERRORE  ", text)
