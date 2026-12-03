extends Node
## Foto degli edifici nuovi per la PR (non fa parte del gioco): uno sguardo dalla
## piazza, poi per ogni edificio la facciata da fuori e la stanza al piano terra.
## Uso: autoload per una volta (override.cfg, non committato), con xvfb-run. Esce da solo.

const OUT := "user://foto_edifici/"
const BUILDINGS: Array[String] = ["municipio", "negozio", "caserma", "ambulatorio", "casa_maestra", "baita_margaro"]

var _frames := 0
var _cam: Camera3D
## [file, posizione della camera, punto guardato]
var _shots: Array = []
var _i := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # il menu iniziale ferma il gioco
	DirAccess.make_dir_recursive_absolute(OUT)


## Chiude il menu iniziale come "Nuova partita".
func _skip_menu() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path == "res://ui/main_menu.gd":
			n.call(&"_close")
	get_tree().paused = false


func _shot(file: String) -> void:
	var img := get_tree().root.get_viewport().get_texture().get_image()
	img.save_png(OUT + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(OUT + file + ".png"))


func _plan() -> void:
	var up := Vector3.UP
	_shots.append(["piazza_ovest", Vector3(-2, 1.7, 3), Vector3(-26, 3, 6)])
	_shots.append(["piazza_sud", Vector3(0, 1.7, 2), Vector3(0, 3, 28)])
	_shots.append(["piazza_nord", Vector3(0, 1.7, -4), Vector3(0, 3, -27)])
	_shots.append(["dall_alto", Vector3(-10, 38, 48), Vector3(-6, 0, 0)])
	for b in BUILDINGS:
		var node := get_tree().root.find_child(b, true, false) as Node3D
		if node == null:
			print("manca ", b)
			continue
		var o := node.global_position
		var fwd := node.global_basis.z.normalized()
		var side := node.global_basis.x.normalized()
		if b == "baita_margaro":
			# la baita è piccola: da fuori più di lato (si vede il recinto), dentro più vicino
			_shots.append([b + "_fuori", o + fwd * 9.0 + side * 7.0 + up * 3.0, o + up * 1.2])
			_shots.append([b + "_dentro", o + fwd * 1.7 - side * 1.6 + up * 1.6, o - fwd * 2.0 + side * 1.0 + up * 0.9])
			_shots.append([b + "_retro", o - fwd * 9.0 + side * 5.0 + up * 3.5, o - fwd * 5.0])
			continue
		_shots.append([b + "_fuori", o + fwd * 12.0 + side * 1.5 + up * 2.2, o + up * 3.0])
		_shots.append([b + "_dentro", o + fwd * 3.0 + side * 0.6 + up * 1.6, o - fwd * 3.0 + up * 0.8])
		_shots.append([b + "_sopra", o + fwd * 2.6 + side * 0.4 + up * 4.4, o - fwd * 3.0 + up * 3.2])
	# i letti delle famiglie (N3): matrimoniale e brandina, visti dal centro della stanza
	for bed: String in ["letto_ernesto", "letto_michele", "letto_rosa", "letto_pina", "letto_nino", "letto_aldo", "letto_chiara", "letto_ettore", "lettino_ambulatorio_1", "letto_toni", "Canapa1", "letto_cuccurullo"]:
		var m := get_tree().root.find_child(bed, true, false) as Node3D
		if m != null:
			_shots.append([bed, m.global_position + Vector3(1.8, 1.2, 1.2), m.global_position + up * 0.3])
	# gli abitanti nuovi, di fronte
	for who: String in ["Ines", "Michele", "Gigi", "Pina", "Nino", "Aldo", "Chiara", "Ettore", "Toni", "Bianchina", "Cuccurullo"]:
		var n := get_tree().current_scene.find_child(who, true, false) as Node3D
		if n != null:
			_shots.append(["abitante_" + who.to_lower(), n.global_position + n.global_basis.z * 2.2 + up * 1.4, n.global_position + up * 1.0])
	var cella := get_tree().root.find_child("cella_caserma", true, false) as Node3D
	if cella != null:
		var o: Vector3 = cella.global_position
		var c: Node3D = get_tree().root.find_child("caserma", true, false)
		_shots.append(["caserma_cella", o + c.global_basis.z * 2.2 + up * 1.5, o - c.global_basis.z * 1.5 + up * 0.8])


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 20:
		_skip_menu()
	if _frames == 40:
		GameClock.time.total_hours += 4.0
		_cam = Camera3D.new()
		get_tree().current_scene.add_child(_cam)
		_cam.fov = 70.0
		_cam.current = true
		_plan()
		# con "-- solo=municipio,piazza" si rifanno solo le foto che cominciano così
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("solo="):
				var keep: PackedStringArray = arg.substr(5).split(",")
				_shots = _shots.filter(func(s: Array) -> bool: return Array(keep).any(func(k: String) -> bool: return (s[0] as String).begins_with(k)))
	if _frames >= 60 and (_frames - 60) % 45 == 0:
		if _i > 0:
			_shot(_shots[_i - 1][0])
		if _i >= _shots.size():
			get_tree().quit()
			return
		var s: Array = _shots[_i]
		_cam.global_position = s[1]
		_cam.look_at(s[2])
		_cam.current = true
		_i += 1
