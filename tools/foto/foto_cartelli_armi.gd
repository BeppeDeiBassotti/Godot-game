extends Node
## Foto dei cartelli e delle particelle delle armi per la PR (non fa parte del gioco).
## Uso: si aggiunge per una volta come autoload (override.cfg, non committato)
## e si avvia il gioco con uno schermo, anche finto (xvfb-run). Esce da solo.
## FOTO_DIR = cartella dove salvare (predefinita user://foto_cartelli_armi/).

var _out := "user://foto_cartelli_armi/"
var _frames := 0
var _player: Character
var _cam: Camera3D
var _hands: Node


func _ready() -> void:
	if OS.get_environment("FOTO_DIR") != "":
		_out = OS.get_environment("FOTO_DIR") + "/"
	DirAccess.make_dir_recursive_absolute(_out)
	process_mode = Node.PROCESS_MODE_ALWAYS  # il menu iniziale ferma il gioco


## Chiude il menu iniziale come "Nuova partita".
func _skip_menu() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path == "res://ui/main_menu.gd":
			n.call(&"_close")
	get_tree().paused = false


func _shot(file: String) -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(_out + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(_out + file + ".png"))


func _ground(x: float, z: float) -> float:
	var space := get_tree().root.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 200, z), Vector3(x, -50, z))
	var hit := space.intersect_ray(q)
	return hit.position.y if not hit.is_empty() else 0.0


## Mette la camera libera a `dist` metri davanti al nodo (dal lato +Z o −Z) e la fa guardare il cartello.
func _look_at_sign(path: String, side: float, dist: float, height: float) -> void:
	var n := get_tree().current_scene.find_child(path, true, false) as Node3D
	if n == null:
		push_warning("manca " + path)
		return
	var target := n.global_transform * Vector3(0, height, 0)
	var from := n.global_transform * Vector3(0, height, side * dist)
	_cam.global_position = from
	_cam.look_at(target, Vector3.UP)
	_cam.make_current()


func _give(id: StringName) -> ItemInstance:
	var def := ItemDefinition.find(id)
	var item: ItemInstance = get_tree().root.get_node("WorldState").items.create(def, &"")
	Inventory.transfer(item, null, _player.inventory, &"player", 0.0)
	return item


func _place_player(pos: Vector3, yaw: float, pitch: float) -> void:
	_player.global_position = pos
	_player.rotation.y = yaw
	(_player.get(&"head") as Node3D).rotation.x = pitch
	(_player.get(&"camera") as Camera3D).make_current()


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 30:
		_skip_menu()
	elif _frames == 60:
		_player = get_tree().get_first_node_in_group(&"player") as Character
		_cam = Camera3D.new()
		_cam.fov = 60.0
		get_tree().current_scene.add_child(_cam)
		for c in _player.find_children("*", "", true, false):
			if c is PlayerHands:
				_hands = c
		_look_at_sign("CartelloPaese", 1.0, 2.6, 1.8)
	elif _frames == 120:
		_shot("cartello_paese")
		_look_at_sign("CartelloUscita", 1.0, 2.6, 1.8)
	elif _frames == 160:
		_shot("cartello_uscita")
		_look_at_sign("Cartello", -1.0, 2.6, 1.85)
	elif _frames == 200:
		_shot("cartello_zombie")
		_look_at_sign("CartelloPaese", -1.0, 2.6, 1.8)
	elif _frames == 220:
		_shot("cartello_paese_dietro")
		_look_at_sign("Insegna", 1.0, 3.5, 0.0)
	elif _frames == 240:
		_shot("insegna")
		# spari: davanti alla fontana, a qualche metro
		var y := _ground(0.0, 7.0)
		_place_player(Vector3(0.0, y + 0.1, 7.0), 0.0, -0.08)
		var gun := _give(&"pistola")
		_player.equip(gun)
	elif _frames == 330:
		Engine.time_scale = 0.03
		(_hands.get(&"_weapons") as HandsWeapons).shoot()
	elif _frames == 333:
		_shot("sparo_pistola")
	elif _frames == 360:
		Engine.time_scale = 1.0
		var rifle := _give(&"ak47")
		_player.equip(rifle)
	elif _frames == 450:
		Engine.time_scale = 0.03
		(_hands.get(&"_weapons") as HandsWeapons).shoot()
	elif _frames == 453:
		_shot("sparo_ak47")
	elif _frames == 470:
		_shot("sparo_ak47_dopo")
	elif _frames == 480:
		Engine.time_scale = 1.0
		var y2 := _ground(0.0, 3.2)
		_place_player(Vector3(0.0, y2 + 0.1, 3.2), 0.0, -0.25)
	elif _frames == 540:
		Engine.time_scale = 0.03
		(_hands.get(&"_weapons") as HandsWeapons).shoot()
	elif _frames == 544:
		_shot("sparo_vicino")
	elif _frames == 560:
		Engine.time_scale = 1.0
		get_tree().quit()
