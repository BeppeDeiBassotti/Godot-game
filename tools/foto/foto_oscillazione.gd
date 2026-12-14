extends Node3D
## Anteprima di gonne e grembiuli che oscillano: a sinistra il capo rigido (come oggi), a
## destra quello con la molla (GarmentSway). Non fa parte del gioco. Si gira con il movie
## maker di Godot, poi ffmpeg fa la GIF:
##   godot --path . res://tools/foto/oscillazione.tscn --write-movie /tmp/o.avi --fixed-fps 24 --quit-after 200 -- scena=cammina
## Scene: cammina (Rosa con gonna e grembiule va avanti e indietro), intaglia (Ernesto col
## grembiule che intaglia), legna (Ernesto che spacca la legna), tonaca (Don Livio).

const MODEL := preload("res://actors/character/character_model.tscn")

var _scene := "cammina"
var _models: Array[CharacterModel] = []
var _t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scena="):
			_scene = a.substr(6)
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
	var floor_mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(10, 0.1, 6)
	floor_mi.mesh = box
	floor_mi.position.y = -0.05
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.5, 0.55, 0.45)
	floor_mi.material_override = fm
	add_child(floor_mi)
	var who := "rosa"
	match _scene:
		"intaglia", "legna":
			who = "ernesto"
		"tonaca":
			who = "don_livio"
	for i in 2:
		var def: NpcDefinition = (load("res://data/npcs/%s.tres" % who) as NpcDefinition).duplicate()
		if _scene == "intaglia" or _scene == "legna":
			def.shirt_color = Color(0.46, 0.5, 0.4)
			def.pants_color = Color(0.4, 0.32, 0.24)
			def.shoes_color = Color(0.25, 0.18, 0.12)
			def.accent_color = Color(0.36, 0.25, 0.17)
			def.outfit = [&"bretelle", &"maniche_su", &"grembiule", &"stivali", &"nasone"]
		var m := MODEL.instantiate() as CharacterModel
		add_child(m)
		m.apply_appearance(def.skin_color, def.shirt_color, def.pants_color, def.hair_color, def.shoes_color)
		m.scale = Vector3.ONE * def.height_scale
		var face := CharacterFace.new()
		(m.get_node(^"Hips/Spine/Head") as Node3D).add_child(face)
		face.build(def.hair_color, def.beard)
		CharacterOutfit.apply(m, def)
		var drv := m.get_node_or_null(^"Oscillazione") as GarmentSway
		if drv != null and i == 0:
			drv.enabled = false
		_models.append(m)
		var lab := Label3D.new()
		lab.text = "rigido (oggi)" if i == 0 else "con molla"
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.font_size = 48
		lab.pixel_size = 0.004
		lab.position = Vector3(0, 2.0, 0)
		lab.no_depth_test = true
		m.add_child(lab)
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	if _scene == "cammina" or _scene == "tonaca":
		cam.position = Vector3(0.0, 2.2, 5.6)
		cam.look_at(Vector3(0, 0.8, 0))
	else:
		cam.position = Vector3(0.0, 1.45, 3.4)
		cam.look_at(Vector3(0, 1.0, 0))
	cam.make_current()
	_models[0].position = Vector3.ZERO if _scene.begins_with("cam") or _scene == "tonaca" else Vector3(-0.8, 0, 0)
	_models[1].position = Vector3.ZERO if _scene.begins_with("cam") or _scene == "tonaca" else Vector3(0.8, 0, 0)
	if not (_scene.begins_with("cam") or _scene == "tonaca"):
		for m in _models:
			m.rotation_degrees.y = 160.0 if m == _models[0] else 200.0
			m.anim.play(&"intagliare" if _scene == "intaglia" else &"spaccare_legna")
			m.set_prop(ActivityProps.BY_ANIMATION.get(&"intagliare" if _scene == "intaglia" else &"spaccare_legna", &""))


var _ang := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _scene.begins_with("cam") or _scene == "tonaca":
		# due giri in cerchio (curva, accelerazione), una sosta, e ancora
		var cyc := fposmod(_t, 7.0)
		var speed := 1.3 if cyc < 4.5 else 0.0
		var radius := 0.95
		_ang += speed / radius * delta
		for i in _models.size():
			var m := _models[i]
			var c := Vector3(-1.2 if i == 0 else 1.2, 0, 0)
			m.position = c + Vector3(sin(_ang), 0, cos(_ang)) * radius
			m.rotation.y = _ang + PI * 0.5
			if speed > 0.0:
				if m.anim.assigned_animation != &"cammina" or not m.anim.is_playing():
					m.anim.play(&"cammina")
				m.anim.speed_scale = speed / CharacterModel.WALK_ANIM_SPEED
			else:
				if m.anim.assigned_animation != &"fermo" or not m.anim.is_playing():
					m.anim.play(&"fermo", 0.2)
				m.anim.speed_scale = 1.0
