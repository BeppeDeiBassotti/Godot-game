extends Node3D
## Foto dei modelli di armi e attrezzi uno alla volta, di fianco e di tre quarti, per le PR
## (non fa parte del gioco). Uso (xvfb-run):
##   godot --path . res://tools/foto/armi.tscn -- file=/percorso/foto oggetti=pistola,ak47
## Esce da solo; senza `file=` non scrive niente.

var items: Array[String] = ["pistola", "ak47", "fucile", "lanciamissili"]
var _out := ""
var _frames := 0
var _step := 0
var _pivot: Node3D
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("file="):
			_out = a.substr(5)
		elif a.begins_with("oggetti="):
			items.assign(a.substr(8).split(","))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.74, 0.77, 0.78)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.84)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 30
	add_child(_cam)
	_cam.make_current()
	_pivot = Node3D.new()
	add_child(_pivot)


func _process(_d: float) -> void:
	_frames += 1
	if _frames < 6 or _frames % 4 != 0:
		return
	var total := items.size() * 2
	if _out == "" or _step > total:
		get_tree().quit()
		return
	if _step > 0:
		var prev := _step - 1
		get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [_out, items[floori(prev / 2.0)], prev % 2])
	if _step < total:
		_show(items[floori(_step / 2.0)], _step % 2)
	_step += 1


func _show(id: String, side: int) -> void:
	for c in _pivot.get_children():
		c.queue_free()
	var sample := (load("res://assets/oggetti/%s.tscn" % id) as PackedScene).instantiate()
	var model := HandsEffects.model_of(sample)
	sample.queue_free()
	if model == null:
		return
	_pivot.add_child(model)
	model.transform = Transform3D.IDENTITY
	var box := _aabb(model)
	var c := box.get_center()
	var r := maxf(box.size.length() * 0.5, 0.05)
	var dir := (Vector3(1, 0.15, 0) if box.size.z > box.size.y else Vector3(0.12, 0.1, 1)).normalized() if side == 0 else (Vector3(0.7, 0.45, 0.8) if not OS.get_cmdline_user_args().has("dietro=1") else Vector3(0.15, 0.35, 1)).normalized()
	_cam.position = c + dir * r / tan(deg_to_rad(_cam.fov * 0.5)) * 1.1
	_cam.look_at(c)


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := mi.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out
