extends SceneTree
## Le luci sulla scena vera: ogni stanza ha la sua lampada, chi è sveglio al chiuso col buio
## sta in una stanza accesa, dove dormono tutti è spento, e di giorno è tutto spento.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/luci_stanze.gd

const HOURS: PackedFloat64Array = [19.5, 21.5, 23.5, 11.0]
## Fotogrammi per far arrivare i corpi al loro posto e le lampade al loro stato: 0,05 ore
## di gioco, più di RoomLights.LEAVE_HOURS, così si vede che la luce si spegne davvero.
const SETTLE := 450
## Margine sul ritardo della lampada: i giri di WorldLights e di questa prova sono a scatti.
const LEAVE_MARGIN := 0.005

var _ws: Node
var _frame := 0
var _i := -1
var _next_at := 40
var _errors := 0
## Stanza -> ultima ora di gioco in cui c'era qualcuno sveglio: chi si è appena addormentato
## ha ancora la luce accesa per RoomLights.LEAVE_HOURS, ed è giusto così.
var _awake_at: Dictionary = {}


func _initialize() -> void:
	root.get_node(^"GameClock").time = GameTime.starting_at(1, 12.0)
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_frame += 1
	if _ws != null and _frame % 10 == 0:
		for id: StringName in _ws.minds:
			var room: RoomInfo = _ws.rooms.room_at(_ws.npc_positions[id])
			if room != null and not _ws.minds[id].is_asleep():
				_awake_at[room.id] = root.get_node(^"GameClock").time.total_hours
	if _frame < _next_at:
		return false
	if _i < 0:
		_ws = root.get_node(^"WorldState")
		print("=== Luci delle stanze ===")
		_check_lamps()
	else:
		_check_hour(HOURS[_i])
	_i += 1
	if _i >= HOURS.size():
		print("%d errori" % _errors)
		quit(1 if _errors > 0 else 0)
		return true
	_ws.skipping.skip_to_hour(HOURS[_i])
	_next_at = _frame + SETTLE
	return false


func _check_lamps() -> void:
	var lamps := current_scene.find_children("Lampada_*", "", true, false)
	var lit_rooms := {}
	for lamp: Node in lamps:
		lit_rooms[lamp.get(&"room_id")] = true
	for room: RoomInfo in _ws.rooms.rooms.values():
		if not room.outdoor and not lit_rooms.has(room.id):
			_fail("%s non ha una lampada" % room.id)
	var panes := {}
	for pane: Node in current_scene.find_children("Acceso_*", "MeshInstance3D", true, false):
		panes[String(pane.name).trim_prefix("Acceso_")] = true
	print("%d lampade, %d stanze con le finestre che si accendono" % [lamps.size(), panes.size()])
	if panes.size() < 40:
		_fail("mancano le finestre accese")


func _check_hour(hour: float) -> void:
	_ws.light_watch.update()
	var dark := RoomLights.is_dark(hour)
	var awake := {}
	var asleep := {}
	for id: StringName in _ws.minds:
		var room: RoomInfo = _ws.rooms.room_at(_ws.npc_positions[id])
		if room != null and not room.outdoor:
			(asleep if _ws.minds[id].is_asleep() else awake)[room.id] = id
	for room_id: StringName in awake:
		if _ws.lights.is_lit(room_id) != dark:
			_fail("ore %s: %s è sveglio in %s e la luce è %s" % [hour, awake[room_id], room_id, "spenta" if dark else "accesa"])
	for room_id: StringName in asleep:
		var since: float = root.get_node(^"GameClock").time.total_hours - float(_awake_at.get(room_id, -INF))
		if not awake.has(room_id) and since > RoomLights.LEAVE_HOURS + LEAVE_MARGIN and _ws.lights.is_lit(room_id):
			_fail("ore %s: %s dorme in %s con la luce accesa" % [hour, asleep[room_id], room_id])
	print("ore %s: svegli in %d stanze, dormono in %d, accese %s" % [hour, awake.size(), asleep.size(), ", ".join(_ws.lights.lit.keys())])


func _fail(text: String) -> void:
	_errors += 1
	print("ERRORE: ", text)
