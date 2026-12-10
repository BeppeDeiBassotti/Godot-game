extends SceneTree
## Prova: le porte aperte da un abitante si richiudono quando nessuno passa più, e la
## sera chi è in casa si è chiuso dentro a chiave.
## Fallisce se una porta aperta da un abitante resta aperta più di MAX_OPEN_SECONDS
## secondi reali senza che nessuno ci passi in mezzo.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/porte_richiuse.gd -- ore=3 ora=17

const MAX_OPEN_SECONDS := 20.0
var hours := 3.0
var start_hour := 17.0
var _doors: Array[Node] = []
var _open_since: Dictionary = {}  # porta -> secondi
var _reported: Dictionary = {}
var _seconds := 0.0
var _start_hours := -1.0
var _problems: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ore="):
			hours = float(arg.substr(4))
		elif arg.begins_with("ora="):
			start_hour = float(arg.substr(4))
	root.get_node(^"GameClock").time = GameTime.starting_at(2, start_hour)
	change_scene_to_file("res://world/test_scene.tscn")


func _now() -> float:
	return root.get_node(^"GameClock").time.total_hours


func _physics_process(delta: float) -> bool:
	if _doors.is_empty():
		_doors = get_nodes_in_group(&"porte")
		if _doors.is_empty():
			return false
		_start_hours = _now()
		print("=== Porte richiuse: %d porte, %.0f ore dalle %.0f ===" % [_doors.size(), hours, start_hour])
	_seconds += delta
	for door in _doors:
		var held: bool = door.get(&"_open") == true and door.get(&"_opened_by_npc") == true
		if not held:
			_open_since.erase(door)
			continue
		if _someone_passing(door):
			_open_since[door] = _seconds
			continue
		var since: float = _open_since.get(door, _seconds)
		_open_since[door] = since
		if _seconds - since > MAX_OPEN_SECONDS and not _reported.has(door):
			_reported[door] = true
			_problems.append("%s aperta da %.0f s, vicino: %s" % [door.name, _seconds - since, _near(door)])
	if _now() - _start_hours < hours:
		return false
	_check_locked()
	for p in _problems:
		print("  NO  " + p)
	print("=== %s ===" % ("tutto a posto" if _problems.is_empty() else "%d porte rimaste aperte" % _problems.size()))
	quit(0 if _problems.is_empty() else 1)
	return true


func _near(door: Node) -> String:
	var names: PackedStringArray = []
	for npc: Variant in door.get(&"_npcs_near"):
		if is_instance_valid(npc):
			var body := npc as CharacterBody3D
			var mind: NpcMind = body.get(&"mind")
			var doing: String = String(mind.current.id) if mind.current != null else "niente"
			names.append("%s (%s, seduto=%s, v=%.2f, spinta=%s, a %.1f m dal vano, %s)" % [body.get(&"character_id"), doing, body.get(&"seated"), body.velocity.length(), body.get(&"move_input"), door.call(&"distance_to_doorway", body), body.global_position])
	return ", ".join(names) if not names.is_empty() else "nessuno"


## Qualcuno sta passando dalla porta: si muove o spinge per muoversi (la stessa idea
## di Door._is_passing, ma scritta qui per non fidarsi della porta che si prova).
func _someone_passing(door: Node) -> bool:
	for npc: Variant in door.get(&"_npcs_near"):
		if not is_instance_valid(npc):
			continue
		var body := npc as CharacterBody3D
		var wish: Vector3 = body.get(&"move_input")
		if Vector2(body.velocity.x, body.velocity.z).length() > 0.3 or Vector2(wish.x, wish.z).length() > 0.1:
			return true
	return false


## Alla fine (sera, dopo Household.LOCK_IN_FROM): ogni casa con dentro qualcuno dei suoi
## è chiusa a chiave (richiesta dell'utente: la sera si chiudono dentro).
func _check_locked() -> void:
	var ws := root.get_node(^"WorldState")
	var checked := 0
	for house_id: StringName in ws.households:
		var house: Household = ws.households[house_id]
		var anyone_home := false
		for member: StringName in house.members:
			anyone_home = anyone_home or ws.is_at_home(member)
		if not anyone_home or not ws.locks.has_lock(house_id):
			continue
		checked += 1
		if not ws.locks.is_locked(house_id):
			_problems.append("%s: qualcuno è in casa alle %.1f ma la porta non è chiusa a chiave" % [house_id, fposmod(_now(), 24.0)])
	print("  case con qualcuno dentro controllate: %d" % checked)
