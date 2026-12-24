extends Node
## Foto di tutti i cartelli e le insegne del paese, per le PR (non fa parte del gioco).
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run e Vulkan
## (vedi docs/PASSAGGIO.md, "Trappole pratiche"):
##   godot --path . --resolution 1280x720 -- out=/percorso/cartella [ora=11] [solo=paese,osteria]

## nome della foto: [pezzo del percorso del nodo, camera, punto guardato], nelle coordinate del nodo
const SHOTS := {
	"paese": ["Arredo/CartelloPaese", Vector3(-0.9, 1.65, 3.2), Vector3(0.0, 1.6, 0.0)],
	"paese_lontano": ["Arredo/CartelloPaese", Vector3(-3.4, 1.65, 9.0), Vector3(0.0, 1.5, 0.0)],
	"paese_dietro": ["Arredo/CartelloPaese", Vector3(0.9, 1.65, -3.2), Vector3(0.0, 1.6, 0.0)],
	"passo": ["Arredo/CartelloUscita", Vector3(-0.3, 1.65, 3.0), Vector3(0.0, 1.6, 0.0)],
	"passo_lontano": ["Arredo/CartelloUscita", Vector3(-3.5, 1.65, 7.5), Vector3(0.6, 1.5, 0.0)],
	"passo_dietro": ["Arredo/CartelloUscita", Vector3(1.0, 1.65, -3.2), Vector3(0.0, 1.6, 0.0)],
	"zombie": ["ZonaZombie/Cartello", Vector3(-0.7, 1.65, 2.8), Vector3(0.0, 1.6, 0.0)],
	"fermata": ["Arredo/Fermata", Vector3(-0.7, 1.65, 3.4), Vector3(0.3, 1.7, 0.0)],
	"miniera": ["Arredo/Miniera", Vector3(2.6, 1.6, 3.6), Vector3(1.6, 1.2, 0.4)],
	"osteria": ["Case/osteria", Vector3(-1.6, 1.65, 10.0), Vector3(0.0, 2.5, 5.3)],
	"municipio": ["Case/municipio", Vector3(-1.6, 1.65, 11.0), Vector3(0.0, 2.5, 6.0)],
	"negozio": ["Case/negozio", Vector3(0.4, 1.65, 9.6), Vector3(1.7, 2.4, 4.7)],
	"caserma": ["Case/caserma", Vector3(-1.0, 1.65, 9.4), Vector3(0.6, 2.4, 4.7)],
	"ambulatorio": ["Case/ambulatorio", Vector3(-1.4, 1.65, 9.4), Vector3(0.0, 2.4, 4.7)],
	"armeria": ["Armeria", Vector3(-8.0, 1.65, 1.6), Vector3(-4.0, 2.4, 0.0)],
	"arena": ["ArenaCava/Cartello", Vector3(-0.8, 1.65, 3.0), Vector3(0.0, 1.6, 0.0)],
	"tabellone": ["ArenaCava/Tabellone", Vector3(0.0, 0.0, 11.0), Vector3(0.0, 0.0, 0.0)],
	"bacheca": ["Arredo/Bacheca", Vector3(-0.7, 1.65, 2.8), Vector3(0.0, 1.5, 0.0)],
}

var _out := "user://foto_cartelli/"
var _hour := 11.0
var _keep: PackedStringArray = []
var _frames := 0
var _i := -1
var _names: Array[String] = []
var _cam: Camera3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # il menu iniziale ferma il gioco
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4).trim_suffix("/") + "/"
		elif a.begins_with("ora="):
			_hour = float(a.substr(4))
		elif a.begins_with("solo="):
			_keep = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	for id: String in SHOTS:
		if _keep.is_empty() or id in _keep:
			_names.append(id)


func _skip_menu() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path == "res://ui/main_menu.gd":
			n.call(&"_close")
	get_tree().paused = false


## Il nodo il cui percorso finisce con `tail`.
func _find(tail: String) -> Node3D:
	for n in get_tree().current_scene.find_children(tail.get_file(), "Node3D", true, false):
		if String(n.get_path()).ends_with(tail):
			return n as Node3D
	return null


func _aim(id: String) -> void:
	var shot: Array = SHOTS[id]
	var n := _find(shot[0])
	if n == null:
		push_warning("foto_cartelli: manca " + String(shot[0]))
		return
	var xf := n.global_transform.orthonormalized()
	_cam.global_position = xf * (shot[1] as Vector3)
	_cam.look_at(xf * (shot[2] as Vector3))
	_cam.current = true


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 20:
		_skip_menu()
	elif _frames == 30:
		# salti di al massimo 4 ore alla volta (oltre si svuotano i bisogni)
		var add := fposmod(_hour - fmod(GameClock.time.total_hours, 24.0), 24.0)
		while add > 0.0:
			GameClock.time.total_hours += minf(add, 4.0)
			add -= 4.0
	elif _frames == 60:
		_cam = Camera3D.new()
		_cam.fov = 55.0
		get_tree().current_scene.add_child(_cam)
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
		for n in get_tree().root.find_children("*", "Control", true, false):
			if not n.get_parent() is Control:
				(n as Control).visible = false
	if _frames < 70 or (_frames - 70) % 5 != 0:
		return
	if _i >= 0:
		get_tree().root.get_viewport().get_texture().get_image().save_png(_out + _names[_i] + ".png")
	_i += 1
	if _i >= _names.size():
		get_tree().quit()
		return
	_aim(_names[_i])
