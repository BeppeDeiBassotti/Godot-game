extends Node3D
## Prova abiti da festa nuovi (non nel gioco). dir=/percorso
const MODEL := preload("res://actors/character/character_model.tscn")
const HEAD := CharacterOutfit.HEAD
const SPINE := CharacterOutfit.SPINE
const HIPS := CharacterOutfit.HIPS
var _o: CharacterOutfit
var _def: NpcDefinition
var _cam: Camera3D
var _out := ""
var _jobs: Array = []
var _step := 0
var _frames := 0
var _model: Node3D
var _list: Array[Dictionary] = []

func L(at: NodePath, n: String, s: Array, c: Color, b := 0.28) -> void:
	_o._loft(at, n, s, c, b)
func B(at: NodePath, n: String, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	_o._box(at, n, size, pos, c, rot)

func torso(c: Color, g := 0.01) -> void:
	L(SPINE, "Corpetto", [[-0.02, 0.335 + g, 0.215 + g], [0.12, 0.325 + g, 0.21 + g], [0.3, 0.4 + g, 0.255 + g, -0.008], [0.43, 0.425 + g, 0.247 + g, -0.002], [0.5, 0.37 + g, 0.21 + g, 0.004]], c)

func sleeves(c: Color, cuff: Color, puff := 1.0) -> void:
	for side: String in ["L", "R"]:
		var sh := NodePath("Hips/Spine/Shoulder" + side)
		var el := NodePath("Hips/Spine/Shoulder%s/Elbow%s" % [side, side])
		L(sh, "Manica alta", [[0.045, 0.108, 0.118], [-0.01, 0.14 * puff, 0.142 * puff], [-0.1, 0.15 * puff, 0.15 * puff], [-0.27, 0.115, 0.12]], c, 0.4)
		L(el, "Manica bassa", [[0.03, 0.112, 0.116], [-0.07, 0.112, 0.12], [-0.19, 0.094, 0.1]], c)
		L(el, "Polsino", [[-0.18, 0.1, 0.106], [-0.235, 0.096, 0.102]], cuff, 0.3)

func skirt_w(y: float, y_end: float, flare: float) -> float:
	var t := clampf((0.09 - y) / (0.09 - y_end), 0.0, 1.0)
	return 0.345 + (0.055 + flare) * pow(t, 0.8) * 1.0 + 0.0

func skirt(c: Color, y_end: float, flare: float, hem: Color) -> void:
	var secs: Array = [[0.09, 0.33, 0.2], [0.02, 0.39, 0.235], [-0.1, 0.4, 0.24]]
	for y: float in [-0.2, -0.32, -0.45, y_end]:
		if y <= y_end + 0.001:
			continue
		var t := (-0.1 - y) / (-0.1 - y_end)
		secs.append([y, 0.4 + flare * 0.5 * t, 0.24 + flare * 0.3 * t])
	secs.append([y_end, 0.4 + flare * 0.5 + 0.01, 0.24 + flare * 0.3])
	L(HIPS, "Gonna", secs, c, 0.3)

func sash(c: Color, bow: Color) -> void:
	L(HIPS, "Fusciacca", [[0.015, 0.352, 0.232], [0.1, 0.345, 0.226]], c, 0.3)
	for sx: float in [-1.0, 1.0]:
		var lp: Array = []
		BodyMesh.loft_between(lp, Vector3(0, 0.075, 0.12), Vector3(sx * 0.13, 0.12, 0.175), [[0.0, 0.05, 0.04], [0.5, 0.07, 0.05], [1.0, 0.08, 0.04]], 0.35)
		_o._add(HIPS, "Occhiello fiocco", lp, bow)
		var tl: Array = []
		BodyMesh.loft_between(tl, Vector3(sx * 0.02, 0.07, 0.13), Vector3(sx * 0.07, -0.26, 0.2), [[0.0, 0.05, 0.03], [1.0, 0.065, 0.03]], 0.3)
		_o._add(HIPS, "Coda fiocco", tl, bow)
	B(HIPS, "Nodo fiocco", Vector3(0.06, 0.06, 0.05), Vector3(0, 0.075, 0.125), bow.darkened(0.2))

func lace_collar(c: Color) -> void:
	L(SPINE, "Collo pizzo", [[0.4, 0.43, 0.285], [0.46, 0.42, 0.275], [0.5, 0.33, 0.24], [0.6, 0.18, 0.16]], c, 0.4)

func necklace(c: Color, pendant: Color) -> void:
	L(SPINE, "Collana", [[0.405, 0.3, 0.26, -0.01], [0.44, 0.3, 0.26, -0.01]], c, 0.4)
	B(SPINE, "Ciondolo", Vector3(0.05, 0.06, 0.03), Vector3(0, 0.37, -0.135), pendant)

func brooch(c: Color, x := 0.0, y := 0.42) -> void:
	B(SPINE, "Spilla", Vector3(0.06, 0.06, 0.03), Vector3(x, y, -0.133), c)

func bodice(c: Color, trim: Color) -> void:
	L(SPINE, "Bustino", [[0.0, 0.345, 0.225, -0.002], [0.12, 0.335, 0.222, -0.004], [0.26, 0.4, 0.262, -0.01], [0.34, 0.41, 0.262, -0.01]], c, 0.3)
	L(SPINE, "Bordo bustino", [[0.34, 0.415, 0.266, -0.01], [0.375, 0.415, 0.266, -0.01]], trim, 0.3)
	L(SPINE, "Orlo bustino", [[-0.005, 0.35, 0.23, -0.002], [0.03, 0.35, 0.23, -0.002]], trim, 0.3)
	for y: float in [0.06, 0.15, 0.24]:
		B(SPINE, "Bottone", Vector3(0.026, 0.026, 0.02), Vector3(0, y, -0.123 - (0.012 if y > 0.2 else 0.0)), trim.lightened(0.2))

func shawl(c: Color, fringe: Color) -> void:
	L(SPINE, "Scialle", [[0.54, 0.3, 0.23], [0.5, 0.46, 0.31], [0.4, 0.48, 0.32, -0.004], [0.3, 0.45, 0.3, -0.006], [0.22, 0.38, 0.27, -0.01]], c, 0.4)
	for sx: float in [-1.0, 1.0]:
		var t: Array = []
		BodyMesh.loft_between(t, Vector3(sx * 0.07, 0.4, -0.15), Vector3(-sx * 0.05, 0.06, -0.165), [[0.0, 0.1, 0.04], [0.5, 0.115, 0.04], [1.0, 0.04, 0.034]], 0.3)
		_o._add(SPINE, "Lembo scialle", t, c)
	L(SPINE, "Frangia scialle", [[0.205, 0.38, 0.28, -0.01], [0.24, 0.38, 0.28, -0.01]], fringe, 0.3)

func flower(c: Color, x: float, y: float, z: float, at := HEAD) -> void:
	B(at, "Fiore", Vector3(0.06, 0.06, 0.04), Vector3(x, y, z), c)
	B(at, "Cuore fiore", Vector3(0.03, 0.03, 0.045), Vector3(x, y, z - 0.006), Color(0.9, 0.8, 0.3))

func headband(c: Color) -> void:
	L(HEAD, "Cerchietto", [[0.262, 0.238, 0.25, 0.0], [0.292, 0.238, 0.25, 0.0]], c, 0.3)

func cuffia(c: Color, trim: Color) -> void:
	L(HEAD, "Cuffia", [[0.2, 0.236, 0.248], [0.27, 0.238, 0.25, 0.004], [0.33, 0.2, 0.21, 0.01], [0.36, 0.11, 0.12, 0.012]], c, 0.3)
	L(HEAD, "Bordo cuffia", [[0.255, 0.244, 0.256, -0.002], [0.285, 0.244, 0.256, -0.002]], trim, 0.3)

func cappellino(c: Color, band: Color) -> void:
	L(HEAD, "Tesa", [[0.272, 0.33, 0.35, -0.005], [0.29, 0.34, 0.36, -0.005]], c, 0.4)
	L(HEAD, "Cupola", [[0.282, 0.228, 0.238], [0.34, 0.215, 0.225, 0.004], [0.385, 0.17, 0.18, 0.006], [0.395, 0.11, 0.12, 0.006]], c, 0.3)
	L(HEAD, "Nastro", [[0.292, 0.234, 0.244], [0.326, 0.23, 0.24]], band, 0.3)

func boots(c: Color) -> void:
	for side: String in ["L", "R"]:
		var ank := NodePath("Hips/Leg%s/Knee%s/Ankle%s" % [side, side, side])
		L(ank, "Scarpetta", [[0.0, 0.124, 0.1, -0.004], [-0.06, 0.134, 0.1, -0.012]], c, 0.3)


func priest_base() -> void:
	_def = _def.duplicate() as NpcDefinition
	_def.shirt_color = Color(0.1, 0.1, 0.12)
	_o._garment(&"tonaca", _def)

func priest_collar() -> void:
	var blk := Color(0.1, 0.1, 0.12)
	L(SPINE, "Collo nero", [[0.48, 0.225, 0.205, -0.005], [0.53, 0.2, 0.19, -0.002], [0.585, 0.17, 0.162]], blk, 0.3)
	# la placca bianca del colletto romano: volume vero, sul davanti della gola
	B(SPINE, "Placca colletto", Vector3(0.066, 0.05, 0.022), Vector3(0, 0.532, -0.097), Color(0.95, 0.94, 0.9))
	B(SPINE, "Bordo placca", Vector3(0.08, 0.012, 0.024), Vector3(0, 0.505, -0.1), Color(0.95, 0.94, 0.9))

func cassock_buttons() -> void:
	var g := Color(0.28, 0.28, 0.3)
	for y: float in [0.43, 0.36, 0.29, 0.22, 0.15, 0.08]:
		B(SPINE, "Bottone tonaca", Vector3(0.024, 0.024, 0.02), Vector3(0, y, -0.128 + (0.012 if y < 0.2 else 0.0)), g)
	for y: float in [0.0, -0.1, -0.2, -0.3, -0.4, -0.5, -0.6]:
		B(HIPS, "Bottone tonaca", Vector3(0.026, 0.026, 0.02), Vector3(0, y + 0.02, -0.118 + y * 0.06), g)

func priest_sash() -> void:
	var c := Color(0.16, 0.1, 0.14)
	L(HIPS, "Fusciacca tonaca", [[0.0, 0.352, 0.236], [0.1, 0.346, 0.228]], c, 0.3)
	var t: Array = []
	BodyMesh.loft_between(t, Vector3(0.12, 0.05, -0.122), Vector3(0.13, -0.3, -0.142), [[0.0, 0.04, 0.024], [0.8, 0.05, 0.024], [1.0, 0.07, 0.034]], 0.3)
	_o._add(HIPS, "Nappa", t, c)

func pectoral_cross() -> void:
	var pts: Array[Vector3] = [Vector3(-0.1, 0.52, -0.08), Vector3(-0.075, 0.44, -0.126), Vector3(0, 0.36, -0.14), Vector3(0.075, 0.44, -0.126), Vector3(0.1, 0.52, -0.08)]
	var s: Array = []
	BodyMesh.sweep(s, pts, 0.016, 0.016, 0.4)
	_o._add(SPINE, "Cordone croce", s, Color(0.5, 0.36, 0.2))
	var wood := Color(0.55, 0.4, 0.22)
	B(SPINE, "Croce asta", Vector3(0.03, 0.12, 0.022), Vector3(0, 0.3, -0.142), wood)
	B(SPINE, "Croce braccio", Vector3(0.08, 0.03, 0.022), Vector3(0, 0.33, -0.142), wood)

func surplice() -> void:
	var w := Color(0.94, 0.93, 0.88)
	L(SPINE, "Cotta alta", [[-0.02, 0.35, 0.235], [0.12, 0.34, 0.23], [0.3, 0.42, 0.272, -0.008], [0.43, 0.445, 0.262, -0.002], [0.5, 0.39, 0.225, 0.004]], w, 0.3)
	L(HIPS, "Cotta", [[0.09, 0.37, 0.25], [-0.1, 0.43, 0.285], [-0.35, 0.5, 0.33], [-0.5, 0.54, 0.35]], w, 0.3)
	L(HIPS, "Merletto cotta", [[-0.4, 0.515, 0.34], [-0.5, 0.54, 0.352], [-0.54, 0.545, 0.355]], Color(0.86, 0.84, 0.78), 0.35)
	for side: String in ["L", "R"]:
		var sh := NodePath("Hips/Spine/Shoulder" + side)
		L(sh, "Manica cotta", [[0.045, 0.115, 0.125], [-0.1, 0.17, 0.17], [-0.27, 0.2, 0.2], [-0.3, 0.2, 0.2]], w, 0.35)

func stole(c: Color, gold: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		var t: Array = []
		BodyMesh.loft_between(t, Vector3(sx * 0.075, 0.54, -0.1), Vector3(sx * 0.09, -0.1, -0.2), [[0.0, 0.07, 0.03], [0.5, 0.085, 0.03], [1.0, 0.1, 0.034]], 0.3)
		_o._add(SPINE, "Stola", t, c)
		B(SPINE, "Croce stola", Vector3(0.04, 0.04, 0.034), Vector3(sx * 0.088, 0.1, -0.168), gold)
	L(SPINE, "Giro stola", [[0.52, 0.27, 0.235, 0.0], [0.56, 0.24, 0.21, 0.0]], c, 0.4)

func belt_plain(c: Color, buckle: Color) -> void:
	L(SPINE, "Cintura", [[0.07, 0.3, 0.198], [0.14, 0.29, 0.192]], c, 0.3)
	B(SPINE, "Fibbia", Vector3(0.05, 0.05, 0.016), Vector3(0, 0.105, -0.1), buckle)

func small_collar(c: Color) -> void:
	L(SPINE, "Colletto", [[0.44, 0.4, 0.27], [0.49, 0.34, 0.24], [0.555, 0.21, 0.18]], c, 0.4)

func hem(c: Color, y_end: float, flare: float) -> void:
	var y1 := y_end + 0.07
	var w1 := skirt_w(y1, y_end, flare) + 0.006
	var w0 := skirt_w(y_end, y_end, flare) + 0.006
	L(HIPS, "Orlo", [[y1, w1, w1 * 0.66 + 0.026], [y_end, w0, w0 * 0.66 + 0.026]], c, 0.35)

const FT := [[-0.01, 0.29, 0.185, 0.0], [0.12, 0.272, 0.172, 0.0], [0.22, 0.318, 0.212, -0.008], [0.3, 0.352, 0.258, -0.03], [0.36, 0.356, 0.252, -0.026], [0.43, 0.366, 0.205, -0.002], [0.5, 0.3, 0.17, 0.005], [0.545, 0.16, 0.12, 0.01]]
const FH := [[-0.11, 0.31, 0.2, 0.0], [-0.06, 0.375, 0.225, 0.0], [0.03, 0.38, 0.225, 0.0], [0.085, 0.31, 0.19, 0.0]]

func fem_secs(y_max: float, g: float) -> Array:
	var out: Array = []
	for i in FT.size():
		var r: Array = FT[i]
		if float(r[0]) < y_max - 0.001:
			out.append([r[0], float(r[1]) + g, float(r[2]) + g, r[3]])
		else:
			var a: Array = FT[i - 1]
			var t := (y_max - float(a[0])) / (float(r[0]) - float(a[0]))
			out.append([y_max, lerpf(a[1], r[1], t) + g, lerpf(a[2], r[2], t) + g, lerpf(a[3], r[3], t)])
			break
	return out

func fem_body(m: Node3D) -> void:
	var T: Array = []
	BodyMesh.loft_y(T, FT)
	var H: Array = []
	BodyMesh.loft_y(H, FH)
	for pair: Array in [["Busto", T], ["Bacino", H]]:
		var mi := m.find_child(pair[0], true, false) as MeshInstance3D
		if mi != null:
			var mat := mi.mesh.surface_get_material(0)
			mi.mesh = BodyMesh.to_mesh(pair[1], mat)
	var w := m.find_child("Cintura", true, false) as MeshInstance3D
	if w != null:
		var tris: Array = []
		BodyMesh.loft_y(tris, [[0.035, 0.30, 0.2], [0.075, 0.292, 0.196]], 0.3)
		w.mesh = BodyMesh.to_mesh(tris, w.mesh.surface_get_material(0))
	for side: String in ["ShoulderL", "ShoulderR"]:
		var sh := m.find_child(side, true, false) as Node3D
		sh.position.x *= 0.9
	for side: String in ["LegL", "LegR"]:
		var lg := m.find_child(side, true, false) as Node3D
		lg.position.x *= 1.1

func top(c: Color, top_y: float, g := 0.012) -> void:
	L(SPINE, "Corpetto", fem_secs(top_y, g), c)
	var e: Array = fem_secs(top_y, g + 0.004)
	var last: Array = e[e.size() - 1]
	L(SPINE, "Bordo scollo", [[top_y - 0.012, last[1], last[2], last[3]], [top_y + 0.006, last[1], last[2], last[3]]], c.lightened(0.12), 0.4)

func short_sleeves(c: Color, ln := 0.16) -> void:
	for side: String in ["L", "R"]:
		var sh := NodePath("Hips/Spine/Shoulder" + side)
		L(sh, "Manichetta", [[0.05, 0.12, 0.13], [-0.01, 0.152, 0.154], [-0.07, 0.15, 0.152], [-ln, 0.138, 0.14]], c, 0.22)

func skin_legs() -> void:
	pass

func pearls(c: Color) -> void:
	L(SPINE, "Perle", [[0.38, 0.33, 0.25, -0.012], [0.405, 0.33, 0.25, -0.012]], c, 0.5)

func heels(c: Color) -> void:
	for side: String in ["L", "R"]:
		var ank := NodePath("Hips/Leg%s/Knee%s/Ankle%s" % [side, side, side])
		L(ank, "Scarpa", [[0.0, 0.124, 0.1, -0.004], [-0.06, 0.134, 0.1, -0.012]], c, 0.3)

func _outfits() -> Array[Dictionary]:
	return [
	{"id": "rosa", "bare": true, "legs": Color(0.22, 0.2, 0.22), "shoes": Color(0.12, 0.1, 0.1),
	 "fn": func() -> void:
		var c := Color(0.5, 0.14, 0.22)
		top(c, 0.42); short_sleeves(c, 0.27); skirt(c, -0.56, 0.0, c); belt_plain(c.darkened(0.35), Color(0.8, 0.68, 0.4)); pearls(Color(0.92, 0.9, 0.84))},
	{"id": "pina", "bare": true, "legs": Color(0.2, 0.18, 0.2), "shoes": Color(0.14, 0.1, 0.1),
	 "fn": func() -> void:
		var c := Color(0.16, 0.24, 0.46)
		top(c, 0.405); short_sleeves(c, 0.2); skirt(c, -0.46, 0.04, c); belt_plain(Color(0.88, 0.84, 0.78), Color(0.88, 0.84, 0.78)); pearls(Color(0.88, 0.8, 0.5))},
	{"id": "ines", "bare": true, "legs": Color(0.78, 0.6, 0.5), "shoes": Color(0.1, 0.08, 0.08),
	 "fn": func() -> void:
		var c := Color(0.46, 0.1, 0.18)
		top(c, 0.395); short_sleeves(c, 0.1); skirt(Color(0.14, 0.14, 0.16), -0.42, -0.06, Color(0.14, 0.14, 0.16)); belt_plain(Color(0.14, 0.14, 0.16), Color(0.8, 0.68, 0.4))},
	{"id": "giulia", "bare": true, "legs": Color(0.78, 0.62, 0.52), "shoes": Color(0.62, 0.15, 0.18),
	 "fn": func() -> void:
		var c := Color(0.12, 0.4, 0.34)
		top(c, 0.385); short_sleeves(c, 0.1); skirt(c, -0.4, 0.14, c); belt_plain(Color(0.9, 0.86, 0.78), Color(0.9, 0.86, 0.78))},
	{"id": "chiara", "bare": true, "legs": Color(0.8, 0.64, 0.56), "shoes": Color(0.88, 0.82, 0.74),
	 "fn": func() -> void:
		var c := Color(0.86, 0.4, 0.38)
		top(c, 0.39); short_sleeves(c, 0.1); skirt(c, -0.38, 0.12, c); belt_plain(Color(0.95, 0.9, 0.82), Color(0.9, 0.78, 0.45)); pearls(Color(0.95, 0.92, 0.86))},
	]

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
	_list = _outfits()
	_jobs.append({"o": _list[0], "yaw": 200.0, "dummy": true})
	for o in _list:
		for yaw: float in [200.0, 0.0, 270.0]:
			_jobs.append({"o": o, "yaw": yaw})

func _build(o: Dictionary) -> void:
	if _model != null:
		_model.queue_free()
	_def = load("res://data/npcs/%s.tres" % o.get("npc", o["id"])) as NpcDefinition
	
	var m := MODEL.instantiate() as CharacterModel
	add_child(m)
	m.apply_appearance(_def.skin_color, _def.skin_color, o["legs"], _def.hair_color, o["shoes"])
	m.scale = Vector3.ONE * _def.height_scale * Childhood.body_scale(_def.age)
	var face := CharacterFace.new()
	(m.get_node(^"Hips/Spine/Head") as Node3D).add_child(face)
	face.build(_def.hair_color, _def.beard)
	if o.get("fem", true):
		fem_body(m)
	_o = CharacterOutfit.new()
	_o._model = m
	_o._colors = {}
	_o._hair(_def.hair_style, _def.hair_color)
	for g: StringName in _def.outfit:
		if CharacterOutfit.GARMENTS.has(g) and [&"nasone", &"orecchie", &"occhiali"].has(g):
			_o._garment(g, _def)
	(o["fn"] as Callable).call()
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
		_build(j["o"])
		_model.rotation_degrees.y = j["yaw"]
		_cam.position = Vector3(0, 1.0, 4.3)
		_cam.look_at(Vector3(0, 0.8, 0))
	elif _frames % 6 == 3:
		if j.has("dummy"):
			_step += 1
			return
		get_viewport().get_texture().get_image().save_png("%s/festa__%s__%d.png" % [_out, (j["o"] as Dictionary).get("tag", (j["o"] as Dictionary)["id"]), int(j["yaw"])])
		_step += 1
