extends Node3D
## Foto di tutti gli abiti esistenti (prova, non nel gioco). dir=/percorso
const MODEL := preload("res://actors/character/character_model.tscn")
var _jobs: Array = []
var _step := 0
var _frames := 0
var _cam: Camera3D
var _out := ""
var _model: Node3D

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			_out = a.substr(4)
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
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 32
	add_child(_cam)
	_cam.make_current()
	var ids: Array[String] = []
	for f in DirAccess.get_files_at("res://data/npcs"):
		if f.ends_with(".tres"):
			ids.append(f.get_basename())
	ids.sort()
	for id in ids:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		var looks: Array = []
		for k in def.clothes:
			looks.append(String(k))
		looks.sort()
		for look in looks:
			for yaw: float in [200.0, 0.0]:
				_jobs.append({"id": id, "look": look, "yaw": yaw})

func _build(j: Dictionary) -> void:
	if _model != null:
		_model.queue_free()
	var base: NpcDefinition = load("res://data/npcs/%s.tres" % j["id"])
	var worn: Array[ItemInstance] = []
	var n := 1
	for id in ClothingRules.set_items(base, StringName(j["look"])):
		worn.append(ItemInstance.create(load("res://data/items/%s.tres" % id), n))
		n += 1
	var d := ClothingRules.compose(base, worn)
	var m := MODEL.instantiate() as CharacterModel
	add_child(m)
	m.apply_appearance(d.skin_color, d.shirt_color, d.pants_color, d.hair_color, d.shoes_color)
	m.scale = Vector3.ONE * base.height_scale * Childhood.body_scale(base.age)
	var face := CharacterFace.new()
	(m.get_node(^"Hips/Spine/Head") as Node3D).add_child(face)
	face.build(d.hair_color, d.beard)
	if not CharacterOverride.apply(m, d.id, StringName(j["look"])):
		CharacterOutfit.apply(m, d)
	m.rotation_degrees.y = j["yaw"]
	_model = m

func _process(_d: float) -> void:
	_frames += 1
	if _frames < 8 or _out == "":
		return
	if _step >= _jobs.size():
		get_tree().quit()
		return
	var j: Dictionary = _jobs[_step]
	if _frames % 6 == 0:
		_build(j)
		_cam.position = Vector3(0, 1.0, 4.3)
		_cam.look_at(Vector3(0, 0.8, 0))
	elif _frames % 6 == 3:
		var lk: String = j["look"] if j["look"] != "" else "quotidiano"
		get_viewport().get_texture().get_image().save_png("%s/%s__%s__%d.png" % [_out, j["id"], lk, int(j["yaw"])])
		_step += 1
