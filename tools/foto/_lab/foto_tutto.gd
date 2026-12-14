extends Node3D
## Esempio "rifare tutto": corpo, collo, spalle, forme, vestiti (prova, non nel gioco). dir=
const MODEL := preload("res://actors/character/character_model.tscn")
const HEAD := CharacterOutfit.HEAD
const SPINE := CharacterOutfit.SPINE
const HIPS := CharacterOutfit.HIPS
## busto maschile / femminile: [y, larghezza, profondità, spostamento z]
const MT := [[-0.01, 0.31, 0.195, 0.0], [0.12, 0.298, 0.19, 0.0], [0.26, 0.35, 0.225, -0.004], [0.36, 0.39, 0.236, -0.008], [0.43, 0.41, 0.23, -0.002], [0.475, 0.4, 0.21, 0.004], [0.515, 0.3, 0.172, 0.008], [0.548, 0.19, 0.145, 0.01], [0.565, 0.14, 0.125, 0.01]]
const FT := [[-0.01, 0.29, 0.185, 0.0], [0.12, 0.272, 0.172, 0.0], [0.22, 0.318, 0.212, -0.008], [0.3, 0.352, 0.258, -0.03], [0.36, 0.356, 0.252, -0.026], [0.43, 0.366, 0.205, -0.002], [0.475, 0.36, 0.195, 0.004], [0.515, 0.27, 0.16, 0.008], [0.548, 0.17, 0.14, 0.01], [0.565, 0.13, 0.12, 0.01]]
const FH := [[-0.11, 0.31, 0.2, 0.0], [-0.06, 0.375, 0.225, 0.0], [0.03, 0.38, 0.225, 0.0], [0.085, 0.31, 0.19, 0.0]]
const NECK_UP := 0.035

var _cam: Camera3D
var _out := ""
var _jobs: Array = []
var _step := 0
var _frames := 0
var _model: Node3D
var _o: CharacterOutfit
var _def: NpcDefinition
var _sec: Array = MT

func L(at: NodePath, n: String, s: Array, c: Color, b := 0.28) -> void:
	_o._loft(at, n, s, c, b)
func B(at: NodePath, n: String, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	_o._box(at, n, size, pos, c, rot)

func secs(base: Array, y_max: float, g: float) -> Array:
	var out: Array = []
	for i in base.size():
		var r: Array = base[i]
		if float(r[0]) < y_max - 0.001:
			out.append([r[0], float(r[1]) + g, float(r[2]) + g, r[3]])
		else:
			var a: Array = base[i - 1]
			var t := (y_max - float(a[0])) / (float(r[0]) - float(a[0]))
			out.append([y_max, lerpf(a[1], r[1], t) + g, lerpf(a[2], r[2], t) + g, lerpf(a[3], r[3], t)])
			break
	return out

# ---------------------------------------------------------------- corpo nuovo
func new_body(m: Node3D, fem: bool) -> void:
	_sec = FT if fem else MT
	var T: Array = []
	BodyMesh.loft_y(T, _sec)
	_swap(m, "Busto", T)
	if fem:
		var H: Array = []
		BodyMesh.loft_y(H, FH)
		_swap(m, "Bacino", H)
		var w: Array = []
		BodyMesh.loft_y(w, [[0.035, 0.30, 0.2], [0.075, 0.292, 0.196]], 0.3)
		_swap(m, "Cintura", w)
		(m.find_child("ShoulderL", true, false) as Node3D).position.x *= 0.9
		(m.find_child("ShoulderR", true, false) as Node3D).position.x *= 0.9
		(m.find_child("LegL", true, false) as Node3D).position.x *= 1.1
		(m.find_child("LegR", true, false) as Node3D).position.x *= 1.1
	for side: String in ["L", "R"]:
		var sx := -1.0 if side == "L" else 1.0
		var a: Array = []
		# spalla: la calotta del braccio più piena e più alta, raccordata alla linea del busto
		BodyMesh.loft_y(a, [[0.075, 0.106, 0.112, 0.0, -0.022 * sx], [0.04, 0.128, 0.132, 0.0, -0.012 * sx], [-0.01, 0.134, 0.136], [-0.1, 0.126, 0.128], [-0.18, 0.108, 0.112], [-0.26, 0.092, 0.096], [-0.3, 0.086, 0.092]])
		_swap(m, "Braccio" + side, a)
	# collo: più lungo e più grosso, si apre a cono sulle spalle (la testa sale di 3,5 cm)
	var head := m.get_node(^"Hips/Spine/Head") as Node3D
	head.position.y += NECK_UP
	var neck: Array = []
	var nw := 0.118 if not fem else 0.1
	BodyMesh.loft_y(neck, [[-0.1 - NECK_UP, nw * 1.45, nw * 1.2, 0.0], [-0.045 - NECK_UP, nw * 1.18, nw * 1.1, 0.008], [0.0, nw, nw, 0.012], [0.07, nw * 0.95, nw * 0.98, 0.012], [0.1, nw * 0.95, nw * 0.98, 0.012]], 0.3)
	var skin := m.find_child("Testa", true, false) as MeshInstance3D
	var mi := MeshInstance3D.new()
	mi.name = "Collo nuovo"
	mi.mesh = BodyMesh.to_mesh(neck, skin.mesh.surface_get_material(0))
	mi.material_override = skin.material_override
	mi.set_meta(&"part", &"skin")
	head.add_child(mi)

func _swap(m: Node3D, nm: String, tris: Array) -> void:
	var mi := m.find_child(nm, true, false) as MeshInstance3D
	if mi != null:
		mi.mesh = BodyMesh.to_mesh(tris, mi.mesh.surface_get_material(0))

# ---------------------------------------------------------------- vestiti nuovi
func sleeves(c: Color, cuff: Color, ln := -1.0) -> void:
	for side: String in ["L", "R"]:
		var sh := NodePath("Hips/Spine/Shoulder" + side)
		var el := NodePath("Hips/Spine/Shoulder%s/Elbow%s" % [side, side])
		var sx := -1.0 if side == "L" else 1.0
		if ln > 0.0:
			L(sh, "Manichetta", [[0.085, 0.118, 0.124, 0.0, -0.022 * sx], [0.04, 0.142, 0.146, 0.0, -0.012 * sx], [-0.01, 0.15, 0.152], [-0.07, 0.148, 0.15], [-ln, 0.14, 0.142]], c, 0.22)
			continue
		L(sh, "Manica alta", [[0.085, 0.118, 0.124, 0.0, -0.022 * sx], [0.04, 0.142, 0.146, 0.0, -0.012 * sx], [-0.01, 0.15, 0.152], [-0.1, 0.14, 0.142], [-0.2, 0.118, 0.122], [-0.27, 0.106, 0.11]], c, 0.22)
		L(el, "Manica bassa", [[0.03, 0.108, 0.114], [-0.07, 0.11, 0.12], [-0.19, 0.092, 0.098]], c)
		L(el, "Polsino", [[-0.18, 0.1, 0.106], [-0.235, 0.096, 0.102]], cuff, 0.3)

func jacket(c: Color) -> void:
	L(SPINE, "Giacca", secs(MT, 0.5, 0.014), c)
	L(HIPS, "Falda giacca", [[0.09, 0.335, 0.215], [-0.05, 0.36, 0.238], [-0.24, 0.368, 0.248]], c, 0.3)
	for sx: float in [-1.0, 1.0]:
		var w: Array = []
		BodyMesh.loft_between(w, Vector3(sx * 0.04, 0.5, -0.115), Vector3(sx * 0.115, 0.22, -0.14), [[0.0, 0.07, 0.03], [0.45, 0.115, 0.034], [1.0, 0.05, 0.026]], 0.3)
		_o._add(SPINE, "Bavero", w, c.lightened(0.07))
	for y: float in [0.2, 0.1]:
		B(SPINE, "Bottone", Vector3(0.026, 0.026, 0.02), Vector3(0.025, y, -0.141), c.darkened(0.5))

func shirt_collar() -> void:
	var w := Color(0.92, 0.9, 0.84)
	L(SPINE, "Colletto", [[0.5, 0.2, 0.185], [0.56, 0.158, 0.15], [0.625, 0.14, 0.135]], w, 0.3)
	for sx: float in [-1.0, 1.0]:
		var wing: Array = []
		BodyMesh.loft_between(wing, Vector3(sx * 0.04, 0.62, -0.075), Vector3(sx * 0.1, 0.45, -0.115), [[0.0, 0.07, 0.02], [1.0, 0.04, 0.016]], 0.3)
		_o._add(SPINE, "Punta colletto", wing, w)
	var t: Array = []
	BodyMesh.loft_between(t, Vector3(0, 0.55, -0.1), Vector3(0, 0.2, -0.13), [[0.0, 0.045, 0.03], [0.12, 0.05, 0.03], [0.8, 0.07, 0.022], [1.0, 0.0, 0.018]], 0.3)
	_o._add(SPINE, "Cravatta", t, Color(0.5, 0.14, 0.16))

func trousers(c: Color) -> void:
	for side: String in ["L", "R"]:
		var leg := NodePath("Hips/Leg" + side)
		var knee := NodePath("Hips/Leg%s/Knee%s" % [side, side])
		L(leg, "Coscia capo", [[0.05, 0.165, 0.18], [-0.1, 0.172, 0.18], [-0.38, 0.14, 0.148], [-0.44, 0.132, 0.14]], c)
		L(knee, "Stinco capo", [[0.03, 0.132, 0.14], [-0.12, 0.14, 0.154, 0.01], [-0.33, 0.122, 0.126], [-0.385, 0.126, 0.13]], c)

func feltro(c: Color) -> void:
	L(HEAD, "Tesa", [[0.272, 0.34, 0.36, -0.005], [0.29, 0.35, 0.37, -0.005]], c, 0.35)
	L(HEAD, "Cupola", [[0.28, 0.226, 0.236], [0.36, 0.215, 0.225, 0.004], [0.4, 0.2, 0.21, 0.006], [0.41, 0.15, 0.16, 0.006]], c, 0.3)
	L(HEAD, "Nastro", [[0.292, 0.232, 0.242], [0.332, 0.228, 0.238]], c.darkened(0.5), 0.3)

func dress_top(c: Color, top_y: float) -> void:
	var e := secs(FT, top_y, 0.012)
	L(SPINE, "Corpetto", e, c)
	var last: Array = e[e.size() - 1]
	L(SPINE, "Bordo scollo", [[top_y - 0.012, last[1], last[2], last[3]], [top_y + 0.006, last[1], last[2], last[3]]], c.lightened(0.12), 0.4)

func dress_skirt(c: Color, y_end: float, flare: float) -> void:
	var s: Array = [[0.09, 0.33, 0.2], [0.02, 0.39, 0.235], [-0.1, 0.4, 0.24]]
	for y: float in [-0.2, -0.32]:
		if y > y_end + 0.001:
			var t := (-0.1 - y) / (-0.1 - y_end)
			s.append([y, 0.4 + flare * 0.5 * t, 0.24 + flare * 0.3 * t])
	s.append([y_end, 0.41 + flare * 0.5, 0.24 + flare * 0.3])
	L(HIPS, "Gonna", s, c, 0.3)

func belt(c: Color, buckle: Color) -> void:
	L(SPINE, "Cintura", [[0.07, 0.3, 0.198], [0.14, 0.29, 0.192]], c, 0.3)
	B(SPINE, "Fibbia", Vector3(0.05, 0.05, 0.016), Vector3(0, 0.105, -0.1), buckle)

func sleeve_cap(c: Color) -> void:
	sleeves(c, c, 0.1)

func dress_new() -> void:
	var c := Color(0.12, 0.4, 0.34)
	dress_top(c, 0.39); sleeve_cap(c); dress_skirt(c, -0.4, 0.14); belt(Color(0.9, 0.86, 0.78), Color(0.9, 0.86, 0.78))

func man_new() -> void:
	var g := Color(0.3, 0.27, 0.26)
	jacket(g); sleeves(g, g.lightened(0.08)); trousers(Color(0.22, 0.22, 0.25)); shirt_collar(); feltro(Color(0.2, 0.18, 0.18))

# ---------------------------------------------------------------- scena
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
	_jobs.append({"who": "ernesto", "mode": "old", "yaw": 200.0, "view": "full", "dummy": true})
	for who: String in ["ernesto", "giulia"]:
		for mode: String in ["old", "new"]:
			for v: Array in [["full", 200.0], ["full", 250.0], ["close", 200.0], ["close", 250.0], ["close", 0.0]]:
				_jobs.append({"who": who, "mode": mode, "view": v[0], "yaw": v[1]})

func _build(j: Dictionary) -> void:
	if _model != null:
		_model.queue_free()
	var base := load("res://data/npcs/%s.tres" % j["who"]) as NpcDefinition
	_def = base
	var m := MODEL.instantiate() as CharacterModel
	add_child(m)
	var fem: bool = j["who"] == "giulia"
	if j["mode"] == "old":
		var worn: Array[ItemInstance] = []
		var n := 1
		for id in ClothingRules.set_items(base, &"festa"):
			worn.append(ItemInstance.create(load("res://data/items/%s.tres" % id), n))
			n += 1
		var d := ClothingRules.compose(base, worn)
		m.apply_appearance(d.skin_color, d.shirt_color, d.pants_color, d.hair_color, d.shoes_color)
		m.scale = Vector3.ONE * base.height_scale
		var face := CharacterFace.new()
		(m.get_node(^"Hips/Spine/Head") as Node3D).add_child(face)
		face.build(d.hair_color, d.beard)
		CharacterOutfit.apply(m, d)
	else:
		var shirt := base.skin_color if fem else Color(0.92, 0.9, 0.84)
		var legs := base.skin_color.darkened(0.12) if fem else Color(0.22, 0.22, 0.25)
		m.apply_appearance(base.skin_color, shirt, legs, base.hair_color, Color(0.62, 0.15, 0.18) if fem else Color(0.09, 0.08, 0.08))
		m.scale = Vector3.ONE * base.height_scale
		var face := CharacterFace.new()
		(m.get_node(^"Hips/Spine/Head") as Node3D).add_child(face)
		face.build(base.hair_color, base.beard)
		new_body(m, fem)
		_o = CharacterOutfit.new()
		_o._model = m
		_o._hair(base.hair_style, base.hair_color)
		for g: StringName in base.outfit:
			if [&"nasone", &"orecchie", &"occhiali"].has(g):
				_o._garment(g, base)
		if fem:
			dress_new()
		else:
			man_new()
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
		if j["view"] == "full":
			_cam.position = Vector3(0, 1.0, 4.3)
			_cam.look_at(Vector3(0, 0.8, 0))
		else:
			_cam.position = Vector3(0, 1.62, 1.7)
			_cam.look_at(Vector3(0, 1.4, 0))
	elif _frames % 6 == 3:
		if not j.has("dummy"):
			get_viewport().get_texture().get_image().save_png("%s/tutto_%s_%s_%s_%d.png" % [_out, j["who"], j["mode"], j["view"], int(j["yaw"])])
		_step += 1
