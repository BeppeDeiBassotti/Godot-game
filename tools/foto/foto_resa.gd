extends Node
## Foto del paese vero e costo di disegno, per le PR sulla grafica (non fa parte del gioco).
## Scatta dalla scena di gioco: panoramiche dalla piazza di giorno e di notte, primi piani
## degli abitanti, e per ogni inquadratura scrive triangoli e chiamate di disegno.
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run e Vulkan
## (vedi docs/PASSAGGIO.md, "Trappole pratiche"):
##   godot --path . --resolution 1280x720 -- out=/percorso/cartella [ora=10] [solo=piazza,abitante]
## Esce da solo; il riassunto dei costi va in <out>/costi.txt.

var _frames := 0
var _cam: Camera3D
## [file, posizione della camera, punto guardato]
var _shots: Array = []
var _i := 0
var _out := "user://foto_resa/"
var _hour := 10.0
var _keep: PackedStringArray = []
var _report: PackedStringArray = []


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


func _skip_menu() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path == "res://ui/main_menu.gd":
			n.call(&"_close")
	get_tree().paused = false


func _shot(file: String) -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(_out + file + ".png")
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var objs := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var line := "%-28s triangoli %8d  disegni %5d  oggetti %5d" % [file, tris, draws, objs]
	_report.append(line)
	print(line)


func _npcs() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group(&"npc"):
		if n is Node3D:
			out.append(n as Node3D)
	return out


func _plan() -> void:
	var tag := "notte" if _hour >= 20.0 or _hour < 6.0 else "giorno"
	_shots.append(["piazza_ovest_" + tag, Vector3(-2, 1.7, 3), Vector3(-26, 3, 6)])
	_shots.append(["piazza_sud_" + tag, Vector3(0, 1.7, 2), Vector3(0, 3, 28)])
	_shots.append(["piazza_nord_" + tag, Vector3(0, 1.7, -4), Vector3(0, 3, -27)])
	_shots.append(["dall_alto_" + tag, Vector3(-10, 38, 48), Vector3(-6, 0, 0)])
	# in mezzo al prato e verso il bosco (altezza d'occhi sul terreno vero)
	for s: Array in [["prato_est_" + tag, Vector3(22, 0, 6), Vector3(45, 0, 14)], ["bosco_nord_" + tag, Vector3(-14, 0, -24), Vector3(-30, 0, -48)], ["prato_basso_" + tag, Vector3(-20, 0, 14), Vector3(-34, 0, 26)]]:
		var from: Vector3 = s[1]
		var to: Vector3 = s[2]
		from.y = _ground_y(from) + 1.6
		to.y = _ground_y(to) + 2.5
		_shots.append([s[0], from, to])
	# il prato nasce un po' per fotogramma attorno alla camera: per le foto, tutto subito
	var meadow := get_tree().current_scene.find_child("Prato", true, false)
	if meadow is Meadow:
		(meadow as Meadow).tiles_per_frame = 16
	# gli abitanti più vicini alla piazza: un primo piano e una figura intera
	var people := _npcs()
	people.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.length() < b.global_position.length())
	for k in mini(people.size(), 6):
		var n := people[k]
		# posizioni relative all'abitante: la camera lo segue mentre cammina
		_shots.append(["abitante_%s_%s" % [n.name.to_lower(), tag], Vector3(0, 1.55, -1.3), Vector3(0, 1.45, 0), n])
		_shots.append(["figura_%s_%s" % [n.name.to_lower(), tag], Vector3(0.8, 1.4, -2.3), Vector3(0, 0.9, 0), n])
	if not _keep.is_empty():
		_shots = _shots.filter(func(s: Array) -> bool: return Array(_keep).any(func(k: String) -> bool: return (s[0] as String).begins_with(k)))


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 20:
		_skip_menu()
	if _frames == 30:
		# salti di al massimo 4 ore alla volta (oltre si svuotano i bisogni)
		var now := fmod(GameClock.time.total_hours, 24.0)
		var add := fposmod(_hour - now, 24.0)
		while add > 0.0:
			var step := minf(add, 4.0)
			GameClock.time.total_hours += step
			add -= step
	if _frames == 120:
		_cam = Camera3D.new()
		get_tree().current_scene.add_child(_cam)
		_cam.fov = 70.0
		_cam.current = true
		# niente interfaccia nelle foto
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
		for n in get_tree().root.find_children("*", "Control", true, false):
			if not n.get_parent() is Control:
				(n as Control).visible = false
		for n in get_tree().root.find_children("*", "Label3D", true, false):
			(n as Label3D).visible = false
		_plan()
	if _frames >= 140 and (_frames - 140) % 30 == 0:
		if _i > 0:
			_shot(_shots[_i - 1][0])
		if _i >= _shots.size():
			var f := FileAccess.open(_out + "costi.txt", FileAccess.WRITE)
			if f != null:
				f.store_string("\n".join(_report) + "\n")
			get_tree().quit()
			return
		_i += 1
	if _cam != null and _i > 0 and _i <= _shots.size():
		_aim(_shots[_i - 1])


func _ground_y(pos: Vector3) -> float:
	var space := (get_tree().current_scene as Node3D).get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 80.0, pos + Vector3.DOWN * 80.0))
	return (hit["position"] as Vector3).y if not hit.is_empty() else pos.y


## Mette la camera sull'inquadratura; con un abitante, posizioni relative a lui.
func _aim(s: Array) -> void:
	var pos: Vector3 = s[1]
	var at: Vector3 = s[2]
	if s.size() > 3 and is_instance_valid(s[3]):
		var n: Node3D = s[3]
		var b := n.global_basis.orthonormalized()
		pos = n.global_position + b * pos
		at = n.global_position + b * at
	_cam.global_position = pos
	_cam.look_at(at)
	_cam.current = true
