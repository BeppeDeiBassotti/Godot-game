extends Node
## Foto della luce del paese vero a più ore, fuori e dentro le stanze (non fa parte del
## gioco). Per ogni ora salta il tempo come fa il menu di pausa, aspetta che gli abitanti
## siano al loro posto, scatta e scrive chi è sveglio in quale stanza.
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run e Vulkan
## (docs/PASSAGGIO.md, "Trappole pratiche"):
##   godot --path . --resolution 960x540 -- out=/cartella ore=12,18.5,21,23 stanze=osteria_davanti,casa_rosa_camera
## `fuori=no` salta le viste all'aperto; `gente=si` aggiunge le stanze in cui c'è qualcuno.

const WAIT_FRAMES := 14
const SETTLE_FRAMES := 3

var _out := "user://foto_luce/"
var _hours: PackedFloat64Array = [12.0, 18.5, 21.0, 23.0]
var _room_ids: PackedStringArray = ["casa_rosa_davanti", "casa_rosa_camera", "osteria_davanti", "casa_giocatore_davanti"]
var _outside := true
var _people := false
var _cam: Camera3D
var _frames := 0
var _hour_i := -1
var _until := 40
## [nome del file, posizione, punto guardato]
var _shots: Array = []
var _shot_i := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4).trim_suffix("/") + "/"
		elif a.begins_with("ore="):
			_hours = a.substr(4).split_floats(",")
		elif a.begins_with("stanze="):
			_room_ids = a.substr(7).split(",", false)
		elif a == "fuori=no":
			_outside = false
		elif a == "gente=si":
			_people = true
	DirAccess.make_dir_recursive_absolute(_out)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 20:
		_prepare()
	if _frames < _until:
		return
	if _hour_i >= 0 and _shot_i < _shots.size():
		_take()
		return
	_hour_i += 1
	if _hour_i >= _hours.size():
		get_tree().quit()
		return
	WorldState.skipping.skip_to_hour(_hours[_hour_i])
	_shot_i = -1
	_until = _frames + WAIT_FRAMES
	_shots = [["", Vector3.UP, Vector3.ZERO]]


func _prepare() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path == "res://ui/main_menu.gd":
			n.call(&"_close")
	get_tree().paused = false
	_cam = Camera3D.new()
	_cam.fov = 75.0
	get_tree().current_scene.add_child(_cam)
	_cam.current = true
	var meadow := get_tree().current_scene.find_child("Prato", true, false)
	if meadow is Meadow:
		(meadow as Meadow).tiles_per_frame = 16


## Una foto ogni SETTLE_FRAMES fotogrammi: prima si punta, poi si scatta.
func _take() -> void:
	if _shot_i < 0:
		_plan()
		_shot_i = 0
	else:
		var name_ := "%s_%s" % [str(_hours[_hour_i]).replace(".", "_"), _shots[_shot_i][0]]
		get_viewport().get_texture().get_image().save_jpg(_out + name_ + ".jpg", 0.9)
		print("%s: %d triangoli, %d disegni" % [name_, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		_shot_i += 1
	if _shot_i < _shots.size():
		_cam.global_position = _shots[_shot_i][1]
		_cam.look_at(_shots[_shot_i][2])
		_cam.current = true
	_hide_ui()
	_until = _frames + SETTLE_FRAMES


## Niente interfaccia, scritte sopra le teste e sfera nelle foto (i loro script le riaccendono).
func _hide_ui() -> void:
	get_viewport().canvas_cull_mask = 0
	for n in get_tree().root.find_children("*", "", true, false):
		if n is Label3D:
			(n as Label3D).layers = 0
		elif n is Node3D and n.get_script() != null and (n.get_script() as Script).resource_path.contains("debug_sphere"):
			(n as Node3D).scale = Vector3.ONE * 0.001


func _plan() -> void:
	_shots.clear()
	if _outside:
		_shots.append(["piazza_ovest", Vector3(4, 1.7, 5), Vector3(-26, 3, -3)])
		_shots.append(["piazza_sud", Vector3(0, 1.7, -4), Vector3(4, 3, 28)])
		_shots.append(["piazza_nord", Vector3(-2, 1.7, 8), Vector3(-2, 3, -27)])
		_shots.append(["alto", Vector3(-10, 34, 52), Vector3(-4, 0, 2)])
	var ids := Array(_room_ids)
	print("== ore ", _hours[_hour_i])
	for id: StringName in WorldState.minds:
		var mind: NpcMind = WorldState.minds[id]
		var pos: Vector3 = WorldState.npc_positions.get(id, Vector3.ZERO)
		var room := WorldState.rooms.room_at(pos)
		print("%s: %s, %s (%s)" % [id, room.id if room != null else &"fuori", "dorme" if mind.is_asleep() else "sveglio", mind.current.id if mind.current != null else &"-"])
		if _people and room != null and not String(room.id) in ids:
			ids.append(String(room.id))
	for id: String in ids:
		var room := WorldState.rooms.room(StringName(id))
		if room == null:
			continue
		var frame: Transform3D = (WorldState.rooms.frames[room.building] as Transform3D).affine_inverse()
		var a := room.box.position
		var b := room.box.end
		_shots.append(["in_" + id, frame * Vector3(b.x - 0.4, a.y + 1.75, b.z - 0.4), frame * Vector3(a.x + 0.6, a.y + 0.7, a.z + 0.6)])
