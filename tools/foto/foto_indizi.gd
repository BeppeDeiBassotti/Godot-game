extends SceneTree
## Foto di tutti i modelli degli indizi (world/clue_shapes.gd), in fila con il nome (non fa
## parte del gioco). Uso, con uno schermo anche finto:
## xvfb-run godot --path . --resolution 1800x1200 --script res://tools/foto/foto_indizi.gd
## Scrive user://foto_indizi/tutti.png ed esce.

const OUT := "user://foto_indizi/"
const COLUMNS := 8
const STEP := 1.0

var _frames := 0
var _cameras: Array[Camera3D] = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.68)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_box := CSGBox3D.new()
	floor_box.size = Vector3(30, 0.1, 30)
	floor_box.position = Vector3(3.5, -0.05, 2.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.45, 0.38)
	floor_box.material = mat
	world.add_child(floor_box)
	var i := 0
	for shape in ClueShapes.SHAPES:
		var model := ClueShapes.build(shape)
		var box := ClueShapes.bounds(model)
		var big := maxf(box.size.x, maxf(box.size.y, box.size.z))
		model.scale = Vector3.ONE * clampf(0.7 / big, 0.4, 3.0)
		model.position = Vector3((i % COLUMNS) * STEP, 0, floorf(i / float(COLUMNS)) * STEP)
		model.rotation.y = 0.5
		world.add_child(model)
		var label := Label3D.new()
		label.text = String(shape)
		label.font_size = 40
		label.pixel_size = 0.004
		label.position = model.position + Vector3(0, 0.02, 0.42)
		label.rotation.x = -PI / 2
		label.modulate = Color.BLACK
		world.add_child(label)
		i += 1
	var cam := Camera3D.new()
	cam.position = Vector3(3.5, 4.2, 7.6)
	cam.rotation = Vector3(-0.62, 0, 0)
	cam.fov = 50
	world.add_child(cam)
	cam.make_current()
	_cameras.append(cam)
	# da vicino: la lattina piena di monete (l'esempio dell'utente)
	var near := Camera3D.new()
	var k := ClueShapes.SHAPES.find(&"lattina_monete")
	near.position = Vector3((k % COLUMNS) * STEP, 1.0, floorf(k / float(COLUMNS)) * STEP + 1.0)
	near.rotation = Vector3(-0.72, 0, 0)
	near.fov = 40
	world.add_child(near)
	_cameras.append(near)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 20:
		_save("tutti")
		_cameras[1].make_current()
	if _frames == 30:
		_save("lattina")
		return true
	return false


func _save(file: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(OUT + file + ".png")
	print("foto: ", ProjectSettings.globalize_path(OUT + file + ".png"))
