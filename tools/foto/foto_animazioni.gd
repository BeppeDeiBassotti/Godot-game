extends Node3D
## Foto di tutte le animazioni dell'omino, a gruppi di 8, ferme a metà, con l'oggetto di
## scena dell'attività in mano (non fa parte del gioco). Serve per le PR sul corpo.
## Uso (con xvfb-run e Vulkan, vedi docs/PASSAGGIO.md):
##   godot --path . res://tools/foto/animazioni.tscn -- file=/percorso/foto [a=0.5] [solo=nome1,nome2] [lato=1]
## Scrive <file>_1.png, <file>_2.png, ... Esce da solo.

const MODEL := preload("res://actors/character/character_model.tscn")
const PER_PAGE := 8
const SPACING := 1.25

var _out := ""
var _at := 0.5
var _only: PackedStringArray = []
var _side := false
var _names: PackedStringArray = []
var _page := 0
var _frames := 0
var _models: Array[Node3D] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("file="):
			_out = a.substr(5)
		elif a.begins_with("a="):
			_at = float(a.substr(2))
		elif a.begins_with("solo="):
			_only = a.substr(5).split(",")
		elif a == "lato=1":
			_side = true  # di fianco: si vedono meglio passi e strisciate
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.68, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.74, 0.8)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 10)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.position = Vector3(0, 2.2, 7.6)
	cam.look_at(Vector3(0, 0.75, 0))
	cam.make_current()
	var probe := MODEL.instantiate() as CharacterModel
	_names = (probe.get_node("AnimationPlayer") as AnimationPlayer).get_animation_list()
	probe.free()
	if not _only.is_empty():
		var kept: PackedStringArray = []
		for n in _names:
			if _only.has(n):
				kept.append(n)
		_names = kept
	_show_page()


func _show_page() -> void:
	for m in _models:
		m.queue_free()
	_models.clear()
	var from := _page * PER_PAGE
	var count := mini(PER_PAGE, _names.size() - from)
	for i in count:
		var anim_name := StringName(_names[from + i])
		var m := MODEL.instantiate() as CharacterModel
		add_child(m)
		m.position = Vector3((i - (count - 1) * 0.5) * SPACING, 0, 0)
		m.rotation_degrees.y = 90.0 if _side else 150.0  # di fianco, o di tre quarti verso la camera
		m.anim.play(anim_name)
		m.anim.seek(m.anim.current_animation_length * _at, true)
		m.anim.pause()
		m.set_prop(ActivityProps.BY_ANIMATION.get(anim_name, &""))
		var label := Label3D.new()
		label.text = anim_name
		label.font_size = 28
		label.outline_size = 8
		label.position = Vector3(0, 2.05, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		m.add_child(label)
		_models.append(m)


func _process(_d: float) -> void:
	_frames += 1
	if _out == "":
		get_tree().quit()
		return
	if _frames % 8 != 0:
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s_%d.png" % [_out, _page + 1])
	print("foto: %s_%d.png" % [_out, _page + 1])
	_page += 1
	if _page * PER_PAGE >= _names.size():
		get_tree().quit()
		return
	_show_page()
