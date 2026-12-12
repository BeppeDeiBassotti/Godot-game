extends Node3D
## Fotogrammi dei lavori degli abitanti (intagliare, spaccare legna, zappare) visti da due
## lati, con l'abito che il gioco gli mette per quel lavoro, per controllare le animazioni
## e farne una GIF. Non fa parte del gioco.
## Uso: godot --path . res://tools/foto/lavori_npc.tscn -- cartella=/percorso [lavoro=zappare] [fotogrammi=12]
## Scrive <cartella>/<lavoro>_<NN>.png: a sinistra di tre quarti davanti, a destra di lato.

const MODEL := preload("res://actors/character/character_model.tscn")
const JOBS: Array[StringName] = [&"intagliare", &"spaccare_legna", &"zappare"]
const VIEWS: Array[float] = [-150.0, 90.0]

var _dir := ""
var _job := 0
var _frame := 0
var _count := 12
var _wait := 0
var _models: Array[CharacterModel] = []
var _jobs: Array[StringName] = []
var _def := load("res://data/npcs/ernesto.tres") as NpcDefinition


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cartella="):
			_dir = a.substr(9)
		elif a.begins_with("lavoro="):
			_jobs.append(StringName(a.substr(7)))
		elif a.begins_with("fotogrammi="):
			_count = int(a.substr(11))
	if _jobs.is_empty():
		_jobs = JOBS.duplicate()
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
	var ground := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(6, 0.02, 3)
	ground.mesh = plane
	ground.position.y = -0.01
	add_child(ground)
	for c in VIEWS.size():
		var m := MODEL.instantiate() as CharacterModel
		m.position = Vector3((c - 0.5) * 1.5, 0, 0)
		add_child(m)
		var face := CharacterFace.new()
		(m.get_node(^"Hips/Spine/Head") as Node3D).add_child(face)
		face.build(_def.hair_color, _def.beard)
		m.rotation_degrees.y = VIEWS[c]
		_models.append(m)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.position = Vector3(0, 1.2, 4.2)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.make_current()
	_pose()


func _pose() -> void:
	var job := _jobs[_job]
	# l'abito che il gioco gli mette per questo lavoro (OutfitRules), di giorno fuori casa
	var d := _def.with_look(OutfitRules.look_for_def(_def, job, 10.0, false))
	for m in _models:
		CharacterOutfit.clear(m)
		m.apply_appearance(d.skin_color, d.shirt_color, d.pants_color, d.hair_color, d.shoes_color)
		m.scale = Vector3.ONE * d.height_scale
		CharacterOutfit.apply(m, d)
		m.set_prop(ActivityProps.BY_ANIMATION.get(job, &""))
		m.anim.play(job)
		m.anim.seek(m.anim.current_animation_length * _frame / _count, true)
		m.anim.pause()
	_wait = 3


func _process(_d: float) -> void:
	_wait -= 1
	if _wait > 0:
		return
	if _dir != "":
		get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [_dir, _jobs[_job], _frame])
	_frame += 1
	if _frame >= _count:
		_frame = 0
		_job += 1
		if _job >= _jobs.size():
			get_tree().quit()
			return
	_pose()
