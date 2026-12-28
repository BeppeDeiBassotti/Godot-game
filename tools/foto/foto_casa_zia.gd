extends Node
## Foto della casa della zia prima e dopo i lavori (non fa parte del gioco): le stesse
## inquadrature con la casa in rovina e con tutti i lavori finiti e la stufa accesa.
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run e Vulkan
## (docs/PASSAGGIO.md, "Trappole pratiche"):  godot --path . -- out=/cartella

const HOUSE := ^"Navigazione/Case/casa_giocatore"
const WAIT_FRAMES := 24
const SETTLE_FRAMES := 4
## [nome, posizione della camera, punto guardato], in coordinate della casa.
const SHOTS := [
	["fuori", Vector3(5.5, 2.4, 13.0), Vector3(0.3, 3.4, 0.0)],
	["fianco", Vector3(-11.0, 5.5, 5.0), Vector3(0.0, 3.6, 0.0)],
	["tetto", Vector3(9.5, 11.5, -5.5), Vector3(1.5, 6.0, -1.3)],
	["stanza", Vector3(0.9, 1.65, 3.6), Vector3(-1.9, 0.7, -0.6)],
	["letto", Vector3(-1.5, 1.6, 2.2), Vector3(-2.95, 0.4, 0.2)],
	["stufa", Vector3(-1.2, 1.5, 1.9), Vector3(-1.5, 1.1, -0.4)],
	["acqua", Vector3(0.3, 1.5, 1.4), Vector3(-0.05, 0.85, -0.6)],
	["camera", Vector3(-2.8, 4.4, 3.6), Vector3(1.0, 6.6, -0.6)],
]

var _out := "user://foto_casa_zia/"
var _frames := 0
var _next := 60
var _i := 0
var _after := false
var _cam: Camera3D
var _house: Node3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4).trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_out)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 20:
		_prepare()
	if _frames < _next or _cam == null:
		return
	if _i > 0:
		_save(String(SHOTS[_i - 1][0]))
	if _i == SHOTS.size():
		if _after:
			get_tree().quit()
			return
		_finish_house()
		_i = 0
		_next = _frames + WAIT_FRAMES
		return
	_hide_ui()
	_cam.global_position = _house.global_transform * (SHOTS[_i][1] as Vector3)
	_cam.look_at(_house.global_transform * (SHOTS[_i][2] as Vector3))
	_cam.current = true
	_i += 1
	_next = _frames + SETTLE_FRAMES


func _prepare() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path == "res://ui/main_menu.gd":
			n.call(&"_close")
	get_tree().paused = false
	WorldState.skipping.skip_to_hour(11.0)
	_house = get_tree().current_scene.find_child("Paese", true, false).get_node(HOUSE)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	get_tree().current_scene.add_child(_cam)


## Niente interfaccia, scritte sopra le teste e sfera nelle foto (i loro script le riaccendono).
func _hide_ui() -> void:
	get_viewport().canvas_cull_mask = 0
	for n in get_tree().root.find_children("*", "", true, false):
		if n is Label3D:
			(n as Label3D).layers = 0
		elif n is Node3D and n.get_script() != null and (n.get_script() as Script).resource_path.contains("debug_sphere"):
			(n as Node3D).scale = Vector3.ONE * 0.001


func _finish_house() -> void:
	_after = true
	for job: RenovationJob in WorldState.house_jobs.ordered():
		WorldState.house.done_at[job.id] = GameClock.time.total_hours
		WorldState.house_job_done.emit(job.id)
	WorldState.fixtures.set_fire(WorldHouse.STOVE_ID, GameClock.time.total_hours + 9.0)


func _save(shot: String) -> void:
	var file := "%s%s_%s.png" % [_out, shot, "dopo" if _after else "prima"]
	get_viewport().get_texture().get_image().save_png(file)
	print("foto: ", file)
