extends SceneTree
## Strumento: segue un abitante e stampa ogni pochi minuti di gioco dove sta, a che
## altezza, cosa fa e se si muove. Uso:
## godot --headless --fixed-fps 30 --path . --script res://tests/soak/segui_abitante.gd -- chi=cuccurullo ore=12 ora=7 ogni=0.1

var who := &"cuccurullo"
var hours := 12.0
var start_hour := 7.0
var every := 0.1
var _npc: CharacterBody3D
var _start := -1.0
var _next := 0.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("chi="):
			who = StringName(arg.substr(4))
		elif arg.begins_with("ore="):
			hours = float(arg.substr(4))
		elif arg.begins_with("ora="):
			start_hour = float(arg.substr(4))
		elif arg.begins_with("ogni="):
			every = float(arg.substr(5))
	root.get_node(^"GameClock").time = GameTime.starting_at(1, start_hour)
	change_scene_to_file("res://world/test_scene.tscn")


func _now() -> float:
	return root.get_node(^"GameClock").time.total_hours


func _physics_process(_delta: float) -> bool:
	if _npc == null:
		for n in get_nodes_in_group(&"npc"):
			if n.get(&"character_id") == who:
				_npc = n as CharacterBody3D
		if _npc == null:
			return false
		_start = _now()
	var now := _now()
	if now >= _next:
		_next = now + every
		var mind: NpcMind = _npc.get(&"mind")
		var ws := root.get_node(^"WorldState")
		print("%05.2f  (%.1f, %.2f, %.1f)  v=%.2f  spinta=%.2f  %s -> %s  qui=%s  anim=%s" % [fposmod(now, 24.0), _npc.global_position.x, _npc.global_position.y, _npc.global_position.z, _npc.velocity.length(), (_npc.get(&"move_input") as Vector3).length(), mind.current.id if mind.current != null else &"-", mind.current_target, ws.npc_places.get(who, &"?"), _npc.get(&"activity")])
	if now - _start < hours:
		return false
	quit(0)
	return true
