extends SceneTree
## Strada senza gradini: sul terreno vero fa camminare in linea retta tanti corpi con la
## stessa capsula del giocatore attraverso strade, sentieri e il bordo della piazza (di
## traverso, in diagonale, lungo la strada) e pretende che nessuno si pianti contro un
## bordo: chi rallenta a meno di metà passo per un terzo di secondo ha trovato un gradino.
## Niente abitanti né case: solo terreno.glb. Dura pochi secondi.
## Uso: godot --headless --fixed-fps 60 --path . --script res://tests/soak/strada_senza_gradini.gd [-- tutti=1]

const VALLE := "res://data/terreno/valle.json"
const TERRAIN := "res://assets/modelli/paesaggio/terreno.glb"
const WALK := 3.8  # passo del giocatore (FeelParams.walk_speed)
const GRAVITY := 9.8
## Da quanto fuori dal bordo si parte: lì il terreno è spianato alla quota della strada.
const OUTSIDE := 2.5
## Un attraversamento ogni tanti metri di strada o sentiero.
## Il sentiero della cava (indice in "strips").
const ARENA_PATH := 7
const EVERY := 6.0
const WINDOW := 20
const PLAZA_R := 10.5
const SETTLE := 30
const MAX_FRAMES := 260

var _walkers: Array[Dictionary] = []
var _f := 0
var _stuck: Array[String] = []
var _all := false


func _initialize() -> void:
	_all = OS.get_cmdline_user_args().has("tutti=1")


func _prepare() -> void:
	root.add_child((load(TERRAIN) as PackedScene).instantiate())
	var file := FileAccess.open(VALLE, FileAccess.READ)
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	var strips: Array = data["strips"]
	for k in strips.size():
		_cross_strip(k, strips[k][0], float(strips[k][1]))
	# la piazza: dentro e fuori da ogni lato, e lungo le due strade che ci arrivano
	for i in 24:
		var a := TAU * i / 24.0
		var out := Vector3(cos(a), 0.0, sin(a))
		_add("piazza, verso fuori a %d°" % (i * 15), out * (PLAZA_R - 2.5) + Vector3.UP * 0.4, out, 5.0)
		_add("piazza, verso dentro a %d°" % (i * 15), out * (PLAZA_R + 2.5) + Vector3.UP * 0.4, -out, 5.0)


func _cross_strip(k: int, pts: Array, half: float) -> void:
	var since := EVERY
	for i in range(0, pts.size() - 1):
		var p := Vector3(pts[i][0], pts[i][1], pts[i][2])
		var q := Vector3(pts[i + 1][0], pts[i + 1][1], pts[i + 1][2])
		var along := (q - p) * Vector3(1, 0, 1)
		since += along.length()
		if since < EVERY and i > 0:
			continue
		since = 0.0
		along = along.normalized()
		var side := Vector3(-along.z, 0.0, along.x)
		for s: float in [1.0, -1.0]:
			# il fianco è un muretto (la striscia passa sopra un altro giro): lì non si sale
			var wall := float(pts[i][1]) - float(pts[i][3 if s < 0.0 else 4]) > 1.0
			if wall:
				continue
			for slant: float in [0.0, 1.2]:
				var dir := (-side * s + along * slant).normalized()
				var reach := (half + OUTSIDE) / maxf(-dir.dot(side * s), 0.1)
				_add("striscia %d punto %d (%.0f, %.0f) da %s%s" % [k, i, p.x, p.z, "destra" if s > 0.0 else "sinistra", " in diagonale" if slant > 0.0 else ""], p - dir * reach + Vector3.UP * 0.4, dir, reach + half * 0.5)
	# in testa e in coda, camminando lungo la striscia
	for e: Array in [[0, 1], [pts.size() - 1, pts.size() - 2]]:
		if k == ARENA_PATH and e[0] == 0:
			continue  # comincia in cima alla rampa della cava, che sta in arena_zombie.tscn
		var p := Vector3(pts[e[0]][0], pts[e[0]][1], pts[e[0]][2])
		var q := Vector3(pts[e[1]][0], pts[e[1]][1], pts[e[1]][2])
		var dir := ((q - p) * Vector3(1, 0, 1)).normalized()
		for off: float in [0.0, half * 0.7, -half * 0.7]:
			var lane := Vector3(-dir.z, 0.0, dir.x) * off
			_add("striscia %d, capo %d (%.0f, %.0f)" % [k, e[0], p.x, p.z], p - dir * 2.0 + lane + Vector3.UP * 0.4, dir, 5.0)


func _add(what: String, from: Vector3, dir: Vector3, length: float) -> void:
	var body := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	body.collision_layer = 0
	body.position = from
	root.add_child(body)
	_walkers.append({"what": what, "body": body, "dir": dir, "from": from, "length": length, "trail": [] as Array[float], "done": false})


func _physics_process(delta: float) -> bool:
	if _walkers.is_empty():
		_prepare()
	_f += 1
	var busy := 0
	for w in _walkers:
		if w["done"]:
			continue
		busy += 1
		_walk(w, delta)
	if busy > 0 and _f < MAX_FRAMES + SETTLE:
		return false
	print("Attraversamenti: %d, piantati: %d" % [_walkers.size(), _stuck.size()])
	for i in (_stuck.size() if _all else mini(_stuck.size(), 40)):
		print("  ", _stuck[i])
	quit(0 if _stuck.is_empty() else 1)
	return true


func _walk(w: Dictionary, delta: float) -> void:
	var body: CharacterBody3D = w["body"]
	var dir: Vector3 = w["dir"]
	var go := dir * WALK if _f > SETTLE else Vector3.ZERO
	body.velocity = Vector3(go.x, body.velocity.y - GRAVITY * delta if not body.is_on_floor() else 0.0, go.z)
	body.move_and_slide()
	if _f <= SETTLE:
		return
	var done := (body.global_position - (w["from"] as Vector3)).dot(dir)
	var trail: Array[float] = w["trail"]
	trail.append(done)
	if done >= float(w["length"]):
		w["done"] = true
	elif trail.size() > WINDOW and done - trail[trail.size() - 1 - WINDOW] < WALK * WINDOW / 60.0 * 0.5:
		w["done"] = true
		if done < 0.1:
			return  # partito già dentro una scarpata del versante: non è il bordo della strada
		var hit := ""
		for c in body.get_slide_collision_count():
			var col := body.get_slide_collision(c)
			hit += " %s %.0f°" % [(col.get_collider() as Node).name, rad_to_deg(col.get_normal().angle_to(Vector3.UP))]
		_stuck.append("%s: fermo a %.2f m,%s" % [w["what"], done, hit])
