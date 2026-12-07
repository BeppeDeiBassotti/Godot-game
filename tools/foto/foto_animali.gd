extends Node3D
## Foto degli animali in fila per la PR (non fa parte del gioco).
## Uso (xvfb-run, vedi docs/PASSAGGIO.md):
##   godot --path . res://tools/foto/animali.tscn -- file=/percorso/foto
## Esce da solo; senza `file=` non scrive niente.

const TREES: Array[String] = ["cinghiale", "lepre", "gatto", "cane_ottavio", "maiale_ernesto", "mucca", "pecora", "cavallo", "capra", "bianchina"]

var _frames := 0
var _out := ""
var _cam: Camera3D
var _step := 0
var _views: Array[Dictionary] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("file="):
			_out = a.substr(5)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.74, 0.77, 0.78)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.74, 0.8)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 30)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.38, 0.3)
	ground.material_override = gm
	add_child(ground)
	for i in TREES.size():
		var def := load("res://data/animali/%s.tres" % TREES[i]) as AnimalDefinition
		var scene := load(def.model_path) as PackedScene
		var t := scene.instantiate() as Node3D
		t.rotation_degrees.y = -50.0
		t.position = Vector3((i - (TREES.size() - 1) / 2.0) * 2.2, 0, 0)
		add_child(t)
	_cam = Camera3D.new()
	_cam.fov = 40
	add_child(_cam)
	_cam.make_current()
	_views = [
		{"file": "sinistra", "cx": -4.0, "d": 6.0, "y": 1.3},
		{"file": "destra", "cx": 4.0, "d": 6.0, "y": 1.3},
	]
	_place(_views[0])


func _place(v: Dictionary) -> void:
	_cam.position = Vector3(float(v["cx"]), float(v["y"]), float(v["d"]))
	_cam.look_at(Vector3(float(v["cx"]), float(v["y"]) * 0.9, 0.0))


func _process(_d: float) -> void:
	_frames += 1
	if _frames < 12 or _frames % 6 != 0:
		return
	if _out == "" or _step >= _views.size():
		get_tree().quit()
		return
	var v := _views[_step]
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_out, v["file"]])
	_step += 1
	if _step < _views.size():
		_place(_views[_step])
