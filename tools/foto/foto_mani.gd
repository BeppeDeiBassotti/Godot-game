extends Node3D
## Foto delle mani in prima persona per la PR (non fa parte del gioco): una camera con le
## mani che impugnano a turno un po' di oggetti. Uso (xvfb-run):
##   godot --path . res://tools/foto/mani.tscn -- file=/percorso/foto [oggetti=katana,ak47,...] [mira=1]
## Con `mira=1` le armi da fuoco sono fotografate mentre si mira (tasto destro).
## Esce da solo; senza `file=` non scrive niente.

var items: Array[String] = ["accetta", "coltello", "pistola", "ak47", "mela", "piccone"]

var _frames := 0
var _out := ""
var _hands: PlayerHands
var _step := 0
var _aim := false
var _relief := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("file="):
			_out = a.substr(5)
		elif a == "mira=1":
			_aim = true
			process_priority = 100  # dopo le mani, che rimettono a posto l'arma
		elif a.begins_with("distanza="):
			_relief = float(a.substr(9))  # prova un'altra sight_relief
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
	var cam := Camera3D.new()
	cam.fov = 75
	add_child(cam)
	cam.make_current()
	_hands = PlayerHands.new()
	cam.add_child(_hands)


func _process(_d: float) -> void:
	if _aim and _hands.firearm != null:
		if _relief > 0.0:
			_hands.weapon.sight_relief = _relief
		_hands._weapons._aim = 1.0  # come mirando: niente mirino a tacche sopra la vista
		_hands.camera().near = HandsWeapons.AIM_NEAR
		if _hands.weapon.aim_fov > 0.0:
			_hands.camera().fov = _hands.weapon.aim_fov
		_hands._weapons.rig.position = _hands._weapons.sight_offset()
		_hands._weapons.rig.rotation = Vector3.ZERO
	_frames += 1
	if _frames < 10 or _frames % 8 != 0:
		return
	if _out == "" or _step > items.size():
		get_tree().quit()
		return
	if _step > 0:
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_out, items[_step - 1]])
	if _step < items.size():
		_hands.hold(load("res://assets/oggetti/%s.tscn" % items[_step]) as PackedScene)
	_step += 1
