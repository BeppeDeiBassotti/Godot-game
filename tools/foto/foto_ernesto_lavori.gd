extends Node3D
## Foto di Ernesto che fa i suoi lavori (intagliare, spaccare legna, zappare) in tre momenti
## dell'animazione, con l'abito da lavoro (il grembiule solo per intagliare). Non fa parte
## del gioco. Uso: godot --path . res://tools/foto/ernesto_lavori.tscn -- file=/percorso/foto

const MODEL := preload("res://actors/character/character_model.tscn")
const JOBS: Array[StringName] = [&"intagliare", &"spaccare_legna", &"zappare"]
const PHASES: Array[float] = [0.15, 0.5, 0.85]

var _out := ""
var _only := ""
var _frames := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("file="):
			_out = a.substr(5)
		elif a.begins_with("lavoro="):
			_only = a.substr(7)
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
	for r in JOBS.size():
		if _only != "" and String(JOBS[r]) != _only:
			continue
		var def: NpcDefinition = (load("res://data/npcs/ernesto.tres") as NpcDefinition).duplicate()
		def.shirt_color = Color(0.46, 0.5, 0.4)
		def.pants_color = Color(0.4, 0.32, 0.24)
		def.shoes_color = Color(0.25, 0.18, 0.12)
		def.accent_color = Color(0.36, 0.25, 0.17)
		def.outfit = [&"bretelle", &"maniche_su", &"stivali", &"nasone"]
		if JOBS[r] == &"intagliare":
			def.outfit = [&"bretelle", &"maniche_su", &"grembiule", &"stivali", &"nasone"]
		for c in PHASES.size():
			var m := MODEL.instantiate() as CharacterModel
			m.position = Vector3((c - 1) * 1.6, 0, 0)
			add_child(m)
			m.apply_appearance(def.skin_color, def.shirt_color, def.pants_color, def.hair_color, def.shoes_color)
			m.scale = Vector3.ONE * def.height_scale
			var face := CharacterFace.new()
			(m.get_node(^"Hips/Spine/Head") as Node3D).add_child(face)
			face.build(def.hair_color, def.beard)
			CharacterOutfit.apply(m, def)
			m.rotation_degrees.y = 150.0
			m.anim.play(JOBS[r])
			m.anim.seek(m.anim.current_animation_length * PHASES[c], true)
			m.anim.pause()
			m.set_prop(ActivityProps.BY_ANIMATION.get(JOBS[r], &""))
	var cam := Camera3D.new()
	cam.fov = 34
	add_child(cam)
	cam.position = Vector3(0, 1.6, 6.0)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.make_current()


func _process(_d: float) -> void:
	_frames += 1
	if _frames == 14 and _out != "":
		get_viewport().get_texture().get_image().save_png(_out + ".png")
		print("foto: ", _out)
	if _frames > 16 or _out == "":
		get_tree().quit()
