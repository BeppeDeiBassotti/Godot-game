extends SceneTree
## Case dalla posizione: sulla scena vera mette il giocatore tutto attorno a ogni edificio,
## a un passo dai muri (sotto la gronda, dove c'è l'orto o la legnaia), e pretende che lì
## NON risulti "in casa di qualcuno" (Character.current_house); poi lo mette nel punto di
## ogni casa (il lavello) e pretende che lì risulti in casa del padrone.
## È l'errore che faceva dire al padrone "chi l'ha fatto entrare in casa mia?" a uno che
## gli passava accanto all'orto. Con `mappa=1` stampa anche una mappa per casa
## (`#` = in casa di qualcuno, `.` = fuori).
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/case_dalla_posizione.gd [-- mappa=1]

## Distanza dai muri dei punti "appena fuori" (m), e passo lungo il perimetro.
const OUTSIDE := 1.0
const RING_STEP := 1.5
const STEP := 1.0
const SPAN := 12.0
const SETTLE_FRAMES := 2

var _f := 0
var _player: CharacterBody3D
var _points: Array[Dictionary] = []
var _i := -1
var _wait := 0
var _map := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "mappa=1":
			_map = true
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 20:
		return false
	if _player == null:
		_player = get_first_node_in_group(&"player") as CharacterBody3D
		if _player == null:
			return false
		_player.set_physics_process(false)
		for n in get_nodes_in_group(&"character"):
			if n != _player:
				(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
		var ws: Node = root.get_node("WorldState")
		_ring_points(ws)
		var seen := {}
		for p: PlaceInfo in ws.places.values():
			if p.owner_id == &"" or not p.has_tag(&"casa") or seen.has(p.id):
				continue
			if p.has_tag(&"riparo"):
				continue  # la tettoia di Bill è casa sua ma sta all'aperto: lì nessuno è "in casa" di qualcuno
			seen[p.id] = true
			_points.append({"check": "dentro", "house": p.id, "owner": p.owner_id, "pos": p.position + Vector3(0, 0.3, 0)})
			if not _map:
				continue
			var x := -SPAN
			while x <= SPAN:
				var z := -SPAN
				while z <= SPAN:
					_points.append({"house": p.id, "owner": p.owner_id, "pos": Vector3(p.position.x + x, p.position.y, p.position.z + z), "gx": x, "gz": z})
					z += STEP
				x += STEP
		return false
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_measure()
		return false
	_i += 1
	if _i >= _points.size():
		return _finish()
	var pt: Dictionary = _points[_i]
	var pos: Vector3 = pt["pos"]
	# a terra: un raggio dall'alto fino al primo pavimento sotto i 2,5 m dal piano della casa
	var space := _player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 2.2, 0), pos + Vector3(0, -6.0, 0))
	q.exclude = [_player.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		pt["skip"] = true
		return false
	pt["ground"] = hit["position"]
	_player.global_position = hit["position"] + Vector3(0, 0.05, 0)
	_player.set(&"_house_check_left", 0.0)
	_wait = SETTLE_FRAMES
	return false


func _measure() -> void:
	var pt: Dictionary = _points[_i]
	_player.set(&"_house_check_left", 0.0)
	_player.call(&"_update_house", 1.0)
	pt["house_now"] = _player.get(&"current_house")
	pt["indoor"] = _player.get(&"is_indoor")


## I punti a un passo dai muri di ogni edificio (BuildingZones), a terra.
func _ring_points(ws: Node) -> void:
	var zones: BuildingZones = ws.buildings
	for id: StringName in zones.boxes:
		var b: Dictionary = zones.boxes[id]
		var box: AABB = b["box"]
		var to_world: Transform3D = (b["inverse"] as Transform3D).affine_inverse()
		var x0 := box.position.x - BuildingZones.EAVE_MARGIN - OUTSIDE
		var x1 := box.end.x + BuildingZones.EAVE_MARGIN + OUTSIDE
		var z0 := box.position.z - BuildingZones.EAVE_MARGIN - OUTSIDE
		var z1 := box.end.z + BuildingZones.EAVE_MARGIN + OUTSIDE
		var x := x0
		while x <= x1:
			for z: float in [z0, z1]:
				_ring_point(zones, id, to_world * Vector3(x, 0.3, z))
			x += RING_STEP
		var z := z0
		while z <= z1:
			for xx: float in [x0, x1]:
				_ring_point(zones, id, to_world * Vector3(xx, 0.3, z))
			z += RING_STEP


## Un punto dell'anello conta solo se non è finito tra i muri dell'edificio accanto.
func _ring_point(zones: BuildingZones, id: StringName, pos: Vector3) -> void:
	for y: float in [0.5, 1.5, 3.0]:
		if zones.building_at(Vector3(pos.x, y, pos.z)) != &"":
			return
	_points.append({"check": "fuori", "house": id, "pos": pos})


func _finish() -> bool:
	print("=== Case dalla posizione ===")
	var bad: Array[String] = []
	var checked := 0
	var by_house := {}
	for pt in _points:
		if pt.get("skip", false):
			continue
		var now: StringName = pt["house_now"]
		match String(pt.get("check", "")):
			"fuori":
				checked += 1
				if now != &"":
					bad.append("accanto a %s, in %s: risulta in casa di %s" % [pt["house"], pt["ground"], now])
			"dentro":
				checked += 1
				if now != pt["owner"]:
					bad.append("in %s: risulta %s invece che in casa di %s" % [pt["house"], "fuori" if now == &"" else "in casa di %s" % now, pt["owner"]])
			_:
				if not by_house.has(pt["house"]):
					by_house[pt["house"]] = {}
				by_house[pt["house"]][Vector2(pt["gx"], pt["gz"])] = "#" if now != &"" else "."
	for house: StringName in by_house:
		print(house)
		var z := -SPAN
		while z <= SPAN:
			var line := ""
			var x := -SPAN
			while x <= SPAN:
				line += String(by_house[house].get(Vector2(x, z), " "))
				x += STEP
			print("  " + line)
			z += STEP
	for line in bad:
		print("  SBAGLIATO: " + line)
	print("%d punti controllati" % checked)
	print("ESITO: %s" % ("ok" if bad.is_empty() else "%d punti sbagliati" % bad.size()))
	quit(0 if bad.is_empty() else 1)
	return true
