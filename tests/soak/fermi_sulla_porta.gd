extends SceneTree
## Misura: chi resta fermo vicino a una porta (entro 1,6 m dal centro del vano) e per
## quanto, sulla scena vera. Uso:
## godot --headless --fixed-fps 30 --path . --script res://tests/soak/fermi_sulla_porta.gd -- ore=6 ora=17

const NEAR := 1.6
var hours := 6.0
var start_hour := 17.0
var _start := -1.0
var _next := 0.0
var _seen := {}  # id -> {ore, esempio}
var _ready_scene := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ore="):
			hours = float(arg.substr(4))
		elif arg.begins_with("ora="):
			start_hour = float(arg.substr(4))
	root.get_node(^"GameClock").time = GameTime.starting_at(1, start_hour)
	change_scene_to_file("res://world/test_scene.tscn")


func _now() -> float:
	return root.get_node(^"GameClock").time.total_hours


func _physics_process(_delta: float) -> bool:
	if not _ready_scene:
		if get_nodes_in_group(&"npc").is_empty():
			return false
		_ready_scene = true
		_start = _now()
		_next = _start + 0.05  # il primo istante sono ancora dove la scena li ha messi
	var now := _now()
	if now >= _next:
		_next = now + 0.05
		var ws := root.get_node(^"WorldState")
		for n in get_nodes_in_group(&"npc"):
			var npc := n as CharacterBody3D
			if npc.get(&"mind") == null or npc.velocity.length() > 0.15:
				continue
			var pos := npc.global_position
			for door in get_nodes_in_group(&"porte"):
				if not door.has_method(&"doorway_center") or not bool(door.get(&"npc_auto_open")):
					continue
				var c: Vector3 = door.call(&"doorway_center")
				var d := Vector2(pos.x - c.x, pos.z - c.z).length()
				if d < NEAR and absf(pos.y - c.y) < 1.5:
					var id := StringName(str(npc.get(&"character_id")))
					var mind: NpcMind = npc.get(&"mind")
					var e: Dictionary = _seen.get(id, {"ore": 0.0, "es": ""})
					e["ore"] = float(e["ore"]) + 0.05
					e["es"] = "%02.0f:%02.0f %s porta %s d=%.2f az=%s meta=%s qui=%s anim=%s" % [floorf(fposmod(now, 24.0)), fposmod(now, 1.0) * 60.0, id, (door as Node).name, d, mind.current.id if mind.current != null else &"-", mind.current_target, ws.npc_places.get(id, &"?"), npc.get(&"activity")]
					_seen[id] = e
					print(e["es"])
					break
	if now - _start < hours:
		return false
	print("--- RIASSUNTO (ore fermo vicino a una porta) ---")
	for id: StringName in _seen:
		print("%s %.2f h  %s" % [id, _seen[id]["ore"], _seen[id]["es"]])
	quit(0)
	return true
