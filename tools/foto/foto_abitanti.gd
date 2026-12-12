extends Node3D
## Foto degli abitanti in fila per la PR (non fa parte del gioco): tutti e 15 con il loro
## aspetto (colori, viso, barba, pettinatura, capi), di fronte e di profilo.
## Uso (con xvfb-run, vedi docs/PASSAGGIO.md):
##   godot --path . res://tools/foto/abitanti.tscn -- file=/percorso/foto [senza]
## Senza `file=` non scrive niente. Esce da solo.

const MODEL := preload("res://actors/character/character_model.tscn")

var _frames := 0
var _cam: Camera3D
var _out := ""
var _views: Array[Dictionary] = []
var _step := 0
var _plain := false
## Con `solo=ernesto,rosa` fotografa solo quegli abitanti, più da vicino.
var _only: PackedStringArray = []
## Distanza e altezza guardata della camera (con `dist=` e `alt=`, per i primi piani).
var _dist := 7.0
var _alt := 0.9
## Con `vestito=lavoro|pigiama` Ernesto si fotografa con un altro abito (prova, non è nel gioco).
var _look := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("file="):
			_out = a.substr(5)
		elif a == "senza":
			_plain = true  # la foto "prima": solo i colori
		elif a.begins_with("solo="):
			_only = a.substr(5).split(",")
		elif a.begins_with("vestito="):
			_look = a.substr(8)
		elif a.begins_with("dist="):
			_dist = float(a.substr(5))
		elif a.begins_with("alt="):
			_alt = float(a.substr(4))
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
	sun.light_energy = 1.0
	add_child(sun)
	var ids: Array[String] = []
	for f in DirAccess.get_files_at("res://data/npcs"):
		if f.ends_with(".tres"):
			ids.append(f.get_basename())
	ids.sort()
	if not _only.is_empty():
		ids = ids.filter(func(id: String) -> bool: return _only.has(id))
	var n := ids.size()
	var step_x := 0.95
	for i in n:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % ids[i])
		var m := MODEL.instantiate() as CharacterModel
		m.position = Vector3((i - (n - 1) / 2.0) * step_x, 0, 0)
		add_child(m)
		m.apply_appearance(def.skin_color, def.shirt_color, def.pants_color, def.hair_color, def.shoes_color)
		m.scale = Vector3.ONE * def.height_scale * Childhood.body_scale(def.age)
		var head := m.get_node(^"Hips/Spine/Head") as Node3D
		var face := CharacterFace.new()
		head.add_child(face)
		face.build(def.hair_color, def.beard)
		if _look != "" and ids[i] == "ernesto":
			def = def.duplicate() as NpcDefinition
			_wear(def, _look)
			m.apply_appearance(def.skin_color, def.shirt_color, def.pants_color, def.hair_color, def.shoes_color)
		if not _plain:
			CharacterOutfit.apply(m, def)
		m.rotation_degrees.y = 0.0

	_cam = Camera3D.new()
	_cam.fov = 32
	add_child(_cam)
	_cam.position = Vector3(0, 1.5, 11.5)
	_cam.look_at(Vector3(0, 0.95, 0))
	_cam.make_current()
	# davanti = -Z del modello: yaw 180 li mostra di fronte alla camera, 215 di tre quarti
	for yaw: float in [180.0, 215.0, 0.0]:
		var nome := "fronte" if yaw == 180.0 else ("tre_quarti" if yaw == 215.0 else "dietro")
		if not _only.is_empty():
			_views.append({"file": nome, "cx": 0.0, "yaw": yaw})
			continue
		_views.append({"file": nome + "_sinistra", "cx": -3.6, "yaw": yaw})
		_views.append({"file": nome + "_destra", "cx": 3.6, "yaw": yaw})


func _process(_d: float) -> void:
	_frames += 1
	if _frames < 12:
		return
	if _out == "" or _step >= _views.size():
		get_tree().quit()
		return
	if _frames % 6 != 0:
		return
	var v := _views[_step]
	if v.has("shot"):
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%s.png" % [_out, v["file"]])
		print("foto: ", _out, "_", v["file"])
		_step += 1
		if _step < _views.size():
			_apply(_views[_step])
		return
	_apply(v)
	v["shot"] = true


func _apply(v: Dictionary) -> void:
	_cam.position = Vector3(float(v["cx"]), _alt + 0.25, _dist)
	_cam.look_at(Vector3(float(v["cx"]), _alt, 0.0))
	for c in get_children():
		if c is CharacterModel:
			c.rotation_degrees.y = float(v["yaw"])


## Abiti di prova di Ernesto (non nel gioco): cambiano colori e capi della scheda.
func _wear(def: NpcDefinition, look: String) -> void:
	match look:
		"lavoro":
			def.shirt_color = Color(0.46, 0.5, 0.4)
			def.pants_color = Color(0.4, 0.32, 0.24)
			def.shoes_color = Color(0.25, 0.18, 0.12)
			def.accent_color = Color(0.36, 0.25, 0.17)
			def.outfit = [&"bretelle", &"maniche_su", &"grembiule", &"stivali", &"nasone"]
		"pigiama":
			def.shirt_color = Color(0.7, 0.74, 0.84)
			def.pants_color = Color(0.64, 0.68, 0.8)
			def.shoes_color = Color(0.55, 0.22, 0.2)
			def.accent_color = Color(0.92, 0.92, 0.9)
			def.headwear = &"lana"
			def.outfit = [&"pigiama", &"nasone"]
