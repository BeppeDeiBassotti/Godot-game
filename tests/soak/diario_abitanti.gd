extends SceneTree
## Strumento: fa girare la scena vera del paese e scrive il diario di ogni abitante, per
## rileggere le giornate e giudicare se hanno senso (non fallisce mai: è un registratore).
## Ogni cinque minuti di gioco una riga per abitante: ora, azione, meta, luogo vero, stanza,
## luce della stanza, attività del corpo, seduto, vestito, umore, soddisfazione, bisogni.
## In più una riga a ogni cambio di azione, impegno chiuso, chiacchierata e battuta detta.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/diario_abitanti.gd -- giorno=3 ora=4 ore=48 file=/tmp/diario.tsv

var hours := 24.0
var start_day := 1
var start_hour := 4.0
var path := "user://diario.tsv"
var every := 1.0 / 12.0
var _npcs: Array[Node3D] = []
var _started := false
var _start_hours := 0.0
var _next := 0.0
var _out: FileAccess


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ore="):
			hours = float(arg.substr(4))
		elif arg.begins_with("ora="):
			start_hour = float(arg.substr(4))
		elif arg.begins_with("giorno="):
			start_day = int(arg.substr(7))
		elif arg.begins_with("file="):
			path = arg.substr(5)
	root.get_node(^"GameClock").time = GameTime.starting_at(maxi(start_day, 1), start_hour)
	change_scene_to_file("res://world/test_scene.tscn")


func _now() -> float:
	return root.get_node(^"GameClock").time.total_hours


func _physics_process(_delta: float) -> bool:
	if not _started:
		if not _start():
			return false
	var now := _now()
	if now >= _next:
		_next = now + every
		for npc in _npcs:
			_sample(npc, now)
	if now - _start_hours < hours:
		return false
	_out.close()
	quit(0)
	return true


func _start() -> bool:
	if current_scene == null:
		return false
	for node in get_nodes_in_group(&"npc"):
		if node.get(&"mind") != null:
			_npcs.append(node)
	if _npcs.is_empty():
		return false
	_started = true
	_start_hours = _now()
	_out = FileAccess.open(path, FileAccess.WRITE)
	root.get_node(^"WorldState").rng.seed = 1974
	var player := get_first_node_in_group(&"player") as Node3D
	if player != null:
		player.set_physics_process(false)
		player.global_position = Vector3(0.0, 200.0, 0.0)
	for npc in _npcs:
		var mind: NpcMind = npc.get(&"mind")
		mind.action_changed.connect(_on_action.bind(npc))
		mind.commitment_resolved.connect(_on_commitment.bind(npc))
		mind.talked_with.connect(_on_talk.bind(npc))
		mind.goal_changed.connect(_on_goal.bind(npc))
	root.get_node(^"RumorBus").lines_spoken.connect(_on_lines)
	return true


func _row(parts: Array) -> void:
	var cells := PackedStringArray()
	for p: Variant in parts:
		cells.append(str(p))
	_out.store_line("\t".join(cells))


func _sample(npc: Node3D, now: float) -> void:
	var mind: NpcMind = npc.get(&"mind")
	var world := root.get_node(^"WorldState")
	var rooms: RoomMap = world.get(&"rooms")
	var lights: RoomLights = world.get(&"lights")
	var room := rooms.room_at(npc.global_position)
	var needs := PackedStringArray()
	for key: StringName in mind.needs:
		needs.append("%s=%d" % [key, int((mind.needs[key] as Need).value)])
	var worn := PackedStringArray()
	for item in mind.agent.worn.items:
		worn.append(str(item.item_id))
	_row(["S", "%.3f" % now, mind.npc_id,
		mind.current.id if mind.current != null else &"-", mind.current_target,
		world.npc_places.get(mind.npc_id, &"?"),
		room.id if room != null else &"-",
		("luce" if lights.is_lit(room.id) else "buio") if room != null else "-",
		npc.get(&"activity"), "seduto" if bool(npc.get(&"seated")) else "-",
		"dorme" if mind.is_asleep() else "-",
		_mood(mind, now), "%d" % int(mind.satisfaction),
		npc.get(&"body_doing"),
		"%.1f,%.1f,%.1f" % [npc.global_position.x, npc.global_position.y, npc.global_position.z],
		"%.2f" % (npc as CharacterBody3D).velocity.length(),
		" ".join(needs), mind.role, ",".join(worn), mind.day_plan.get("flavor", "")])


func _on_action(action: NpcAction, npc: Node3D) -> void:
	var mind: NpcMind = npc.get(&"mind")
	_row(["A", "%.3f" % _now(), mind.npc_id, action.id if action != null else &"-", mind.current_target])


func _on_commitment(entry: Dictionary, npc: Node3D) -> void:
	var mind: NpcMind = npc.get(&"mind")
	_row(["C", "%.3f" % _now(), mind.npc_id, entry.get("label", ""), entry.get("outcome", ""), "%.2f" % float(entry.get("start", 0.0)), "%.2f/%.2f" % [float(entry.get("done", 0.0)), float(entry.get("duration", 0.0))]])


func _on_talk(other: StringName, npc: Node3D) -> void:
	var mind: NpcMind = npc.get(&"mind")
	_row(["T", "%.3f" % _now(), mind.npc_id, other, root.get_node(^"WorldState").npc_places.get(mind.npc_id, &"?")])


func _on_goal(event: int, goal: Goal, npc: Node3D) -> void:
	var mind: NpcMind = npc.get(&"mind")
	_row(["G", "%.3f" % _now(), mind.npc_id, GoalBook.Event.keys()[event], goal.goal_id if goal != null else &""])


func _on_lines(lines: Array[Dictionary]) -> void:
	_row(["L", "%.3f" % _now(), JSON.stringify(lines)])


## L'umore, e per il terrore anche la causa ("terrorizzato:zombie"): serve a capire di cosa
## ha paura uno che corre a casa di notte.
func _mood(mind: NpcMind, now: float) -> String:
	var state := MoodRules.state(mind, now)
	if state == MoodRules.TERRIFIED:
		return "%s:%s" % [state, MoodRules.cause_of(mind, MoodRules.TERRIFIED)]
	return String(state)
