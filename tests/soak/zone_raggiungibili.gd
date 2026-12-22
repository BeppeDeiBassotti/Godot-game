extends SceneTree
## Zone raggiungibili: sulla scena vera porta il giocatore, camminando con i suoi tasti
## (avanti, chinarsi, saltare), in ogni posto del paese: ogni luogo (case, piani di sopra,
## edifici della 0.7, osteria, chiesa, stalla, cascina, pascolo, bosco), la cantina di
## Ernesto fino alla botola, l'imbocco della miniera in cima ai tornanti, la fine di ogni
## sentiero, il cartello della zona degli zombie, il fondo della cava dell'arena; poi apre e scavalca ogni finestra da fuori.
## Il percorso lo dà la navmesh del paese (fuori dall'area cotta: le strisce di strade e
## sentieri in data/terreno/valle.json); le porte che incontra le apre (chiavi a parte: qui
## si chiede se ci si arriva, non se è permesso). Le persone e gli zombie stanno fermi
## lontano, così non sbarrano la strada.
## Fallisce se un posto non si raggiunge: dice dov'era rimasto il giocatore e contro cosa
## sbatteva. Vedi tests/soak/README.md.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/zone_raggiungibili.gd [-- solo=cantina]

const SPAWN := Vector3(1.2, 0.1, 22.0)
const VALLE := "res://data/terreno/valle.json"
## Strisce di valle.json: 1 = strada nord, 2..6 = sentieri (6 = tornanti della miniera),
## 7 = il sentiero dalla strada nord alla cava dell'arena (comincia in cima alla rampa).
const ROAD_NORTH := 1
const MINE_PATH := 6
const ARENA_PATH := 7
const TRAILS := [2, 3, 4, 5, 6]
## L'armeria (a nord, fuori dalla navmesh): quanto davanti alla porta, dal centro, si
## comincia ad andare dritti (metà del capanno in genera_armeria.py più un paio di metri).
const ARMORY_DOOR := 6.0
## Dove il sentiero della miniera si stacca dalla strada nord.
const MINE_PATH_START := Vector3(-26.9, 0.0, -120.0)
## Cantina di Ernesto, in coordinate della casa (vedi kit_casa.py, sottoscala()):
## davanti alla porta, appena dentro, e chinati accanto alla botola.
## Prima si va in cucina (sulla navmesh), poi dritti nel corridoio tra la scala e il muro
## di fondo, che è troppo stretto per la navmesh ma non per il giocatore.
const CELLAR_KITCHEN := Vector3(-0.9, 0.0, -1.9)
const CELLAR_POINTS := [Vector3(-0.9, 0.0, -2.62), Vector3(-1.96, 0.0, -2.62), Vector3(-1.96, 0.0, -1.9), Vector3(-1.96, 0.0, -1.25)]
## Ogni quanti fotogrammi senza muoversi prova un rimedio, e quando rinuncia.
const STALL_FRAMES := 60
const GIVE_UP_FRAMES := 330
const REACH := 0.45
## Postazioni su un posto a sedere: l'NPC ci sta seduto, il punto è sopra la panca.
const SEATED_KINDS := [&"carte", &"scrivere", &"leggere", &"letto"]

var only := ""
var trace := false
var _f := 0
var _phase := 0
var _player: CharacterBody3D
var _strips: Array = []
var _targets: Array[Dictionary] = []
var _t := -1
var _legs: Array = []
var _points: Array[Vector3] = []
var _i := 0
var _frames := 0
var _limit := 0
var _stall := 0
var _best := INF
var _crouch := false
var _side := 0
var _jump := false
var _results: Array[String] = []
var _failed: Array[String] = []
var _last_hit := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("solo="):
			only = arg.substr(5)
		elif arg == "traccia=1":
			trace = true
	var file := FileAccess.open(VALLE, FileAccess.READ)
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	_strips = data.get("strips", [])
	change_scene_to_file("res://world/test_scene.tscn")


func _physics_process(_delta: float) -> bool:
	if current_scene == null:
		return false
	_f += 1
	match _phase:
		0:
			var nav := current_scene.find_child("Navigazione", true, false)
			if nav == null or not nav.get(&"baked"):
				return _f > 3000 and _abort("la navmesh non si è cotta")
			_prepare()
			_phase = 1
			_f = 0
		1:
			# la mappa di navigazione si aggiorna qualche fotogramma dopo la cottura
			if _nav_path(SPAWN, Vector3.ZERO).size() < 2:
				return _f > 3000 and _abort("la mappa di navigazione resta vuota")
			_check_workstations()
			_phase = 2
		2:
			if _t < 0 or _step():
				_t += 1
				if _t >= _targets.size():
					return _report()
				_begin(_targets[_t])
	return false


# --- Preparazione -------------------------------------------------------------

func _prepare() -> void:
	var menu := root.find_child("MenuIniziale", true, false)
	if menu != null:
		menu.call(&"_close")
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	# chi cammina per il paese sta fermo lontano: qui si prova la strada, non la folla
	var far := 0
	for node in get_nodes_in_group(&"npc") + get_nodes_in_group(&"zombie") + get_nodes_in_group(&"animal"):
		var body := node as Node3D
		if body == null:
			continue
		body.process_mode = Node.PROCESS_MODE_DISABLED
		body.global_position = Vector3(400.0 + far * 3.0, -40.0, 400.0)
		far += 1
	var zone := current_scene.get_node_or_null(^"ZonaZombie")
	if zone != null:
		zone.process_mode = Node.PROCESS_MODE_DISABLED
	_build_targets()


func _build_targets() -> void:
	var places := current_scene.find_child("Luoghi", true, false)
	for marker: Node in places.get_children():
		var m := marker as Node3D
		if m == null:
			continue
		var id := String(m.get(&"place_id"))
		if id == "armeria":
			# fuori dalla navmesh, a nord: strada nord, davanti alla porta (−X del capanno), dentro
			var shed := m.global_transform
			var outside := shed * Vector3(-ARMORY_DOOR, 0.0, 0.0)
			_add(id, [_strip_leg(ROAD_NORTH, outside), {"to": outside, "direct": true}, {"to": m.global_position, "direct": true}], m.global_position)
		elif id == "imbocco_miniera":
			# in cima ai tornanti: strada nord, poi il sentiero della miniera
			_add(id, [_strip_leg(ROAD_NORTH, MINE_PATH_START), _strip_leg(MINE_PATH, m.global_position), {"to": m.global_position}], m.global_position)
		else:
			_add(id, [{"to": m.global_position}], m.global_position)
	# la cantina di Ernesto, fino alla botola (chinati)
	var house := current_scene.find_child("Case", true, false).get_node(^"casa_ernesto") as Node3D
	var cellar: Array = [{"to": house.to_global(CELLAR_KITCHEN)}]
	for p: Vector3 in CELLAR_POINTS:
		cellar.append({"to": house.to_global(p), "direct": true})
	_add("cantina_ernesto", cellar, house.to_global(CELLAR_POINTS[-1]), true)
	# la fine di ogni sentiero
	for k: int in TRAILS:
		var end := _strip_point(k, _strips[k][0].size() - 1)
		var legs: Array = []
		if k == MINE_PATH:
			legs.append(_strip_leg(ROAD_NORTH, MINE_PATH_START))
		legs.append(_strip_leg(k, end))
		_add("fine_sentiero_%d" % k, legs, end)
	# il cartello della zona degli zombie: strada nord, poi in mezzo al bosco
	var zone := current_scene.get_node_or_null(^"ZonaZombie") as Node3D
	if zone != null:
		var sign_at: Vector3 = zone.global_position + (zone.get(&"sign_offset") as Vector3)
		_add("cartello_zombie", [_strip_leg(ROAD_NORTH, sign_at), {"to": sign_at, "direct": true}], sign_at, false, 2.5)
	# la cava dell'arena: strada nord, il sentiero fino alla rampa, giù in fondo alla fossa
	var arena := current_scene.find_child("ArenaCava", true, false) as Node3D
	if arena != null and _strips.size() > ARENA_PATH:
		var half: float = arena.get(&"HALF")
		var depth: float = arena.get(&"DEPTH")
		var top := _strip_point(ARENA_PATH, 0)
		var bottom := arena.to_global(Vector3(0.0, -depth, half - 2.0))
		# al centro c'è il masso (ArenaObstacles): ci si ferma nello spiazzo prima della barricata
		var middle := arena.to_global(Vector3(0.0, -depth, 8.0))
		_add("fossa_arena", [_strip_leg(ROAD_NORTH, _strip_point(ARENA_PATH, _strips[ARENA_PATH][0].size() - 1)),
			_strip_leg(ARENA_PATH, top), {"to": bottom, "direct": true}, {"to": middle, "direct": true}], middle)
	# le finestre: da fuori si apre e si scavalca, e da lì si va in casa
	for node in get_nodes_in_group(&"porte"):
		if node.has_method(&"climb_through"):
			_add(String(node.name), [{"window": node}], Vector3.ZERO)


func _add(id: String, legs: Array, final: Vector3, crouch_ok := false, tolerance := REACH) -> void:
	if only != "" and not id.contains(only):
		return
	_targets.append({"id": id, "legs": legs, "final": final, "crouch": crouch_ok, "tol": tolerance})


func _strip_leg(k: int, to: Vector3) -> Dictionary:
	return {"strip": k, "to": to}


func _strip_point(k: int, i: int) -> Vector3:
	var p: Array = _strips[k][0][i]
	return Vector3(p[0], p[1], p[2])


func _nearest_on_strip(k: int, p: Vector3) -> int:
	var best := 0
	var best_d := INF
	var pts: Array = _strips[k][0]
	for i in pts.size():
		var d := Vector2(pts[i][0] - p.x, pts[i][2] - p.z).length()
		if d < best_d:
			best_d = d
			best = i
	return best


## Ogni postazione (cucina, banco, orto...) deve stare sulla navmesh, se no l'abitante non
## ci arriva e il giocatore che passa di lì resta incastrato.
func _check_workstations() -> void:
	var map := _player.get_world_3d().navigation_map
	var group := current_scene.find_child("Postazioni", true, false)
	if group == null or only != "":
		return
	var bad := 0
	for node: Node in group.get_children():
		var p := (node as Node3D).global_position
		if node.get(&"kind") in SEATED_KINDS:
			continue
		var c := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(c.x - p.x, c.z - p.z).length() > 0.75 or absf(c.y - p.y) > 0.6:
			_failed.append(String(node.name))
			_results.append("  NO  postazione %-24s fuori dalla navmesh: la più vicina è a %.1f m" % [node.name, p.distance_to(c)])
			bad += 1
	_results.append("  %s  postazioni sulla navmesh: %d fuori su %d" % ["ok" if bad == 0 else "NO", bad, group.get_child_count()])


# --- Un posto da raggiungere -----------------------------------------------------

func _begin(target: Dictionary) -> void:
	_player.global_position = SPAWN
	_player.velocity = Vector3.ZERO
	_legs = (target.legs as Array).duplicate()
	_points.clear()
	_i = 0
	_frames = 0
	_crouch = false
	_last_hit = ""
	_next_leg()


## Prepara i punti della tappa successiva. false se non ce ne sono più.
func _next_leg() -> bool:
	_points.clear()
	_i = 0
	_stall = 0
	_best = INF
	if _legs.is_empty():
		return false
	var leg: Dictionary = _legs.pop_front()
	var here := _player.global_position
	if leg.has("window"):
		return _window_leg(leg.window as Node3D)
	if leg.has("after_window"):
		return _climb(leg.after_window as Node3D, leg.house)
	if leg.has("strip"):
		var k: int = leg.strip
		var a := _nearest_on_strip(k, here)
		var b := _nearest_on_strip(k, leg.to)
		var start := _strip_point(k, a)
		if here.distance_to(start) > 3.0:
			_points.append_array(_nav_path(here, start))
		var step := 1 if b >= a else -1
		for i in range(a, b + step, step):
			_points.append(_strip_point(k, i))
	elif leg.get("direct", false):
		_points.append(leg.to)
	else:
		# fuori dall'area cotta la navmesh porta al suo bordo, lontano: lì si va dritti
		var path := _nav_path(here, leg.to)
		if trace:
			print("navmesh da %s a %s: %d punti, l'ultimo %s" % [_fmt(here), _fmt(leg.to), path.size(), _fmt(path[path.size() - 1]) if not path.is_empty() else "-"])
		if not path.is_empty() and path[path.size() - 1].distance_to(leg.to) < 1.5:
			_points.append_array(path)
		_points.append(leg.to)
	var length := 0.0
	var prev := here
	for p in _points:
		length += prev.distance_to(p)
		prev = p
	_limit = _frames + int((length / 1.2 + 30.0) * 30.0)
	return true


func _nav_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var map := _player.get_world_3d().navigation_map
	return NavigationServer3D.map_get_path(map, from, to, true)


## true quando il posto è finito (raggiunto o perso).
func _step() -> bool:
	var target: Dictionary = _targets[_t]
	_frames += 1
	_release()
	if _points.is_empty() or _i >= _points.size():
		_crouch = target.crouch and _crouch  # a ogni tappa si torna in piedi, se si può
		if not _next_leg():
			return _finish(target)
		if _points.is_empty():
			return false
	var wp := _points[_i]
	var to := wp - _player.global_position
	var flat := Vector2(to.x, to.z)
	var last := _i == _points.size() - 1 and _legs.is_empty()
	if flat.length() < (float(target.tol) if last else REACH):
		_i += 1
		_stall = 0
		_best = INF
		return false
	# chi va avanti guarda dove va
	_player.rotation.y = atan2(-to.x, -to.z)
	Input.action_press(&"move_forward")
	if _side != 0:
		Input.action_press(&"move_right" if _side > 0 else &"move_left")
	if _crouch:
		Input.action_press(&"crouch")
	if _jump:
		Input.action_press(&"jump")
		_jump = false
	_open_doors()
	if trace and _frames % 10 == 0:
		print("%d %s -> %s [%d/%d] stallo %d %s" % [_frames, _fmt(_player.global_position), _fmt(wp), _i + 1, _points.size(), _stall, _last_hit])
	# rimedi quando non si avvicina: chinarsi, saltare, scansarsi di lato
	if flat.length() < _best - 0.02:
		_best = flat.length()
		_stall = 0
		_side = 0
	else:
		_stall += 1
	# prima ci si scansa a destra e a sinistra (uno spigolo preso in pieno), poi ci si china
	# (dove serve) e si salta; il lato cambia ogni mezzo secondo finché non si sblocca
	_side = 0
	if _stall > STALL_FRAMES * 0.5:
		_side = 1 if int(_stall / 15.0) % 2 == 0 else -1
	if _stall == STALL_FRAMES and (target.crouch or _low_ceiling()):
		_crouch = true  # sotto una gronda bassa o un soffitto in pendenza ci si china
	elif _stall == STALL_FRAMES * 2:
		_jump = true
	if _stall > GIVE_UP_FRAMES or _frames > _limit:
		var why := "fermo" if _stall > GIVE_UP_FRAMES else "troppo lento"
		_fail(target, "%s a %s, a %.1f m dal punto %d di %d (sbatte contro %s)" % [why, _fmt(_player.global_position), flat.length(), _i + 1, _points.size(), _last_hit])
		return true
	return false


## Vero se poco sopra la testa c'è qualcosa (gronda, soffitto in pendenza): lì chinarsi aiuta.
func _low_ceiling() -> bool:
	var from := _player.global_position + Vector3.UP * 1.0
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 1.3, 1, [_player.get_rid()])
	return not _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _open_doors() -> void:
	for c in _player.get_slide_collision_count():
		var hit := _player.get_slide_collision(c).get_collider() as Node
		if hit == null:
			continue
		_last_hit = String(hit.name) if hit.get_parent() == null else "%s/%s" % [hit.get_parent().name, hit.name]
		if hit.has_method(&"try_open") and not hit.has_method(&"climb_through") and not hit.call(&"is_open") and not hit.get(&"sealed"):
			hit.call(&"open", _player)


func _release() -> void:
	for action: StringName in [&"move_forward", &"move_left", &"move_right", &"crouch", &"jump"]:
		Input.action_release(action)


## Finestra: si va davanti da fuori, la si apre, la si scavalca e si va in casa.
func _window_leg(window: Node3D) -> bool:
	var house_id := String(window.name).trim_prefix("finestra_")
	var frame := window.get_parent() as Node3D
	var center := window.global_transform * Vector3(float(window.get(&"_width")) / 2.0, float(window.get(&"_height")) / 2.0, 0.0)
	var marker := current_scene.find_child("Luoghi", true, false).get_node_or_null(NodePath(house_id)) as Node3D
	if marker == null:
		_fail(_targets[_t], "nessun luogo %s per la finestra" % house_id)
		return false
	# il lato di fuori: quello lontano dal luogo della casa
	var normal := (window.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
	if (marker.global_position - center).dot(normal) > 0.0:
		normal = -normal
	var outside := center + normal * 1.0
	outside.y = frame.global_position.y if frame != null else center.y
	_legs.push_front({"after_window": window, "house": marker.global_position})
	_points.append_array(_nav_path(_player.global_position, outside))
	_points.append(outside)
	_limit = _frames + 30 * 120
	return true


## Davanti alla finestra: la apre e la scavalca come farebbe E, poi va al luogo della casa
## da dentro (un percorso corto: se è lungo, la finestra l'ha lasciato fuori).
func _climb(window: Node3D, house: Vector3) -> bool:
	var target: Dictionary = _targets[_t]
	var eye := _player.global_position + Vector3.UP * 1.6
	var sill := window.global_transform * Vector3(float(window.get(&"_width")) / 2.0, 0.0, 0.0)
	if eye.distance_to(sill) > 2.6:
		_fail(target, "la finestra è a %.1f m dagli occhi: non ci si arriva" % eye.distance_to(sill))
		_points.clear()
		_legs.clear()
		target.final = Vector3.ZERO
		return true
	window.call(&"open", _player)
	window.call(&"climb_through", _player)
	var path := _nav_path(_player.global_position, house)
	var length := 0.0
	for k in range(1, path.size()):
		length += path[k - 1].distance_to(path[k])
	if trace:
		print("dopo la finestra: ", _fmt(_player.global_position), " percorso ", path)
	if length > 12.0:
		_fail(target, "scavalcata la finestra, ma il giocatore è a %s, a %.0f m di strada dal luogo" % [_fmt(_player.global_position), length])
		_points.clear()
		_legs.clear()
		target.final = Vector3.ZERO
		return true
	_points.append_array(path)
	_points.append(house)
	target.final = house
	_limit = _frames + 30 * 30
	return true


func _finish(target: Dictionary) -> bool:
	if target.get("failed", false):
		return true
	var final: Vector3 = target.final
	if final != Vector3.ZERO:
		var gap := _player.global_position - final
		var loose := float(target.tol) > 1.0  # un punto all'aperto: conta la pianta, non la quota
		if Vector2(gap.x, gap.z).length() > float(target.tol) + 0.3 or (absf(gap.y) > 1.2 and not loose):
			_fail(target, "arrivato a %s invece che a %s" % [_fmt(_player.global_position), _fmt(final)])
			return true
	_results.append("  ok  %-24s in %4.0f s" % [target.id, _frames / 30.0])
	return true


func _fail(target: Dictionary, why: String) -> void:
	target.failed = true
	_failed.append("%s: %s" % [target.id, why])
	_results.append("  NO  %-24s %s" % [target.id, why])


func _fmt(p: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]


func _abort(why: String) -> bool:
	print("=== Zone raggiungibili: interrotta: ", why)
	quit(1)
	return true


func _report() -> bool:
	print("=== Zone raggiungibili: %d posti, %d non raggiunti" % [_targets.size(), _failed.size()])
	for line in _results:
		print(line)
	quit(1 if not _failed.is_empty() or _targets.is_empty() else 0)
	return true
