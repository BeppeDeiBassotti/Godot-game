extends SceneTree
## Reazioni umane: sulla scena vera rifà le scene che facevano reagire male gli abitanti.
##  1. Il giocatore si ferma vicino all'orto di Ernesto, appena fuori: Ernesto lo vede e
##     non succede niente (non è "entrato in casa sua").
##  2. Ci resta dentro a lungo: Ernesto gli chiede cosa ci fa lì (non lo tratta da ladro).
##  3. Prende in mano la sedia di Don Livio davanti a casa sua, sotto gli occhi di Ernesto:
##     un rimprovero ("mettila giù", non "ridammela"), nessun ladro.
##  4. Se la porta via: Ernesto lo avverte e gli deve una spiegazione, ma gli parla ancora.
##  5. La rimette a posto: a Ernesto passa.
##  6. Ernesto sa di un furto e ha Giulia vicino, con il giocatore lì: glielo dice.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/reazioni_umane.gd

const P := &"player"
const CHAIR := "sedia_casa_don_livio_1"

var _f := 0
var _player: CharacterBody3D
var _ernesto: CharacterBody3D
var _giulia: CharacterBody3D
var _ws: Node
var _mind: NpcMind
var _chair: RigidBody3D
var _chair_home: Vector3
var _step := 0
var _wait := 0
var _walk_to: Variant = null
var _walk_frames := 0
var _problems: Array[String] = []
var _yard: Array[StringName] = []
var _meddled: Array[Dictionary] = []
var _denounced: Array[StringName] = []
var _spot: Vector3


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f < 30:
		return false
	if _f > 30 * 400:
		print("  NO  la prova non finisce (passo %d, cammina verso %s, giocatore a %s)" % [_step, _walk_to, _player.global_position])
		quit(1)
		return true
	if _player == null:
		_setup()
		return false
	# Ernesto e Giulia restano dove li mettiamo, girati verso il giocatore
	for n: CharacterBody3D in [_ernesto, _giulia]:
		var to := _player.global_position
		to.y = n.global_position.y
		if to.distance_to(n.global_position) > 0.3:
			n.look_at(to)
	if _walk_to != null:
		var target: Vector3 = _walk_to
		var d := target - _player.global_position
		d.y = 0.0
		_walk_frames += 1
		if d.length() < 0.15 or _walk_frames > 600:
			_walk_to = null
			_walk_frames = 0
		else:
			_player.global_position += d.normalized() * minf(0.12, d.length())
		return false
	if _wait > 0:
		_wait -= 1
		return false
	_step += 1
	return _run_step()


func _setup() -> void:
	_ws = root.get_node("WorldState")
	_player = get_first_node_in_group(&"player") as CharacterBody3D
	for n in get_nodes_in_group(&"npc"):
		var body := n as CharacterBody3D
		body.set_physics_process(false)
		match body.get(&"character_id"):
			&"ernesto": _ernesto = body
			&"giulia": _giulia = body
			_: _place(body, body.global_position + Vector3(0.0, 0.0, 400.0))  # gli altri fuori dai piedi
	_mind = _ws.minds[&"ernesto"]
	_chair = root.find_child(CHAIR, true, false) as RigidBody3D
	_chair_home = _chair.global_position
	_ws.connect(&"yard_event", func(owner_id: StringName, _who: StringName, situation: StringName) -> void:
		if owner_id == &"ernesto":
			_yard.append(situation))
	_ws.connect(&"thing_meddled", func(_taker: StringName, owner_id: StringName, _item: StringName, lines: Dictionary) -> void:
		_meddled.append({"owner": owner_id, "lines": lines}))
	_ws.connect(&"denounced", func(accuser: StringName, listener: StringName, _about: StringName, verdict: int) -> void:
		_denounced.append(StringName("%s>%s:%d" % [accuser, listener, verdict])))
	# l'orto di Ernesto: la sua postazione all'aperto più lontana da casa
	for s: Dictionary in _ws.buildings.spots:
		var place: PlaceInfo = _ws.places.get(s["place"])
		if place != null and place.owner_id == &"ernesto" and _ws.buildings.building_at((s["pos"] as Vector3) + Vector3.UP) == &"":
			if (s["pos"] as Vector3).z > _spot.z:
				_spot = s["pos"]
	_place(_giulia, Vector3(0.0, 0.0, 400.0))
	print("=== Reazioni umane ===")


func _place(body: CharacterBody3D, pos: Vector3) -> void:
	body.global_position = pos + Vector3(0.0, 0.1, 0.0)
	body.set(&"velocity", Vector3.ZERO)
	_ws.npc_positions[body.get(&"character_id")] = body.global_position


## Un punto a `distance` metri dalla sedia dove si arriva dritti e che Ernesto vede: attorno
## alla casa ci sono altri edifici, e dietro un muro non si accorgerebbe di niente.
func _open_spot(distance: float) -> Vector3:
	var space := _player.get_world_3d().direct_space_state
	for k in 16:
		var spot := _chair_home + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 16.0) * distance
		var free := true
		for from: Vector3 in [_chair_home, _ernesto.global_position]:
			var ray := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.2, spot + Vector3.UP * 1.2, 1)
			ray.exclude = [_player.get_rid(), _ernesto.get_rid(), _chair.get_rid()]
			free = free and space.intersect_ray(ray).is_empty()
		if free:
			return spot
	_check(false, "attorno alla sedia c'è un punto libero in vista")
	return _chair_home + Vector3.RIGHT * distance


## Il giocatore è fermo nell'orto: Ernesto arriva lì accanto e apre la domanda.
func _step_yard_talk() -> void:
	var approach: Object = _ernesto.get(&"approach")
	_place(_ernesto, _player.global_position + Vector3(1.5, 0.0, 0.0))
	approach.call(&"call_over", _player)
	for i in 40:
		approach.call(&"update", 0.05, _player, &"")
	var box := get_first_node_in_group(&"dialogue_box")
	var s: DialogueSession = box.get(&"session") if box != null else null
	_check(s != null and not s.trespass.is_empty(), "gli si avvicina e gli chiede conto nel dialogo (%s)" % (s.npc_line if s != null else "nessun dialogo"))
	if s == null:
		return
	for o in s.options():
		if o.move == TrespassTalk.Move.SORRY:
			s.choose_option(o, _ws.call(&"make_context"), _ws.get(&"rng"))
			break
	box.call(&"close")
	_check(_mind.awareness_of(P).loiter_hours <= 0.0, "si scusa: ha di nuovo tutto il tempo di andarsene")


func _level() -> Hostility.Level:
	return _mind.hostility_toward(P)


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok " if ok else "NO ", what])
	if not ok:
		_problems.append(what)


func _run_step() -> bool:
	match _step:
		1:
			# 1. appena fuori dall'orto
			_place(_ernesto, _spot + Vector3(0.6, 0.0, 0.0))
			var out := _spot + Vector3(0.0, 0.0, BuildingZones.SPOT_RADIUS + 1.5)
			if _ws.property.in_yard_of(_mind, out):
				out = _spot + Vector3(-(BuildingZones.SPOT_RADIUS + 1.5), 0.0, 0.0)
			_place(_player, out)
			_wait = 25 * 30
		2:
			var aw: Awareness = _mind.awareness.get(P)
			_check(aw != null and aw.detected, "Ernesto vede il giocatore accanto all'orto")
			_check(_player.get(&"current_house") == &"", "accanto all'orto non si è in casa di nessuno (%s)" % _player.get(&"current_house"))
			_check(_level() == Hostility.Level.NONE and _yard.is_empty(), "passarci vicino non gli dà fastidio (%s, %s)" % [Hostility.Level.keys()[_level()], _yard])
			var rel: Relationship = _mind.relationships.get(P)
			_check(rel == null or rel.intrusions == 0, "nessuna intrusione segnata")
			# 2. dentro l'orto, a lungo
			_place(_player, _spot + Vector3(-0.8, 0.0, 0.5))
			_wait = int((YardRules.ASK_AFTER + 0.08) * GameTime.REAL_SECONDS_PER_GAME_HOUR * 30.0)
		3:
			_check(_yard.size() == 1 and _yard[0] == &"cortile_chiede", "dopo un bel po' nell'orto gli chiede cosa ci fa (%s)" % [_yard])
			_check(Hostility.rank(_level()) <= Hostility.rank(Hostility.Level.SUSPICIOUS), "e non lo tratta da ladro (%s)" % Hostility.Level.keys()[_level()])
			# 2b. gli va incontro e apre il dialogo: "cosa ci fai lì?" (TrespassTalk)
			_step_yard_talk()
			# 3. la sedia di Don Livio
			_mind.relationships.erase(P)
			_mind.awareness.erase(P)
			_place(_ernesto, _chair_home + Vector3(0.5, 0.0, 4.0))
			_place(_player, _chair_home + Vector3(1.1, 0.0, 0.3))
			_wait = 4 * 30
		4:
			var to := _chair_home
			to.y = _player.global_position.y
			_player.look_at(to, Vector3.UP)
			var why: String = _player.get(&"_grab").call(&"grab", _chair)
			_check(why == "" and _player.get(&"_grab").call(&"is_grabbing"), "il giocatore prende in mano la sedia (%s)" % why)
			_wait = 3 * 30
		5:
			_check(_meddled.size() == 1 and _meddled[0]["owner"] == &"don_livio" and _meddled[0]["lines"].get(&"ernesto") == &"roba_posa",
				"Ernesto gli dice di metterla giù, con le parole di chi non è il padrone (%s)" % [_meddled])
			_check(Hostility.rank(_level()) <= Hostility.rank(Hostility.Level.SUSPICIOUS), "per una sedia in mano niente di più (%s)" % Hostility.Level.keys()[_level()])
			_check(Offense.grade(_mind, P) == Offense.Grade.ODD, "per lui è 'un tipo strambo' (%s)" % Offense.label(_mind, P))
			# 4. se la porta via
			_walk_to = _open_spot(GrabRules.TAKEN_DISTANCE + 2.5)
		6:
			_wait = 3 * 30
		7:
			var rel: Relationship = _mind.relationships.get(P)
			_check(_mind.memory.about(P).any(func(m: Memory) -> bool: return m.verb == Offense.VERB_TOOK_AWAY), "Ernesto ricorda che se l'è portata via")
			_check(rel != null and not rel.has_tag(&"thief"), "ma non è ancora un ladro")
			_check(Offense.label(_mind, P) == "un teppista", "per lui è 'un teppista' (%s)" % Offense.label(_mind, P))
			_check(not Hostility.refuses_talk(_level()) or ExplainTalk.pending(_mind, P) != null, "gli parla ancora: gli chiede conto (%s)" % Hostility.Level.keys()[_level()])
			_check(ExplainTalk.pending(_mind, P) != null, "c'è una spiegazione da dare")
			# 5. la riporta
			_walk_to = _chair_home + Vector3(1.1, 0.0, 0.3)
		8:
			_wait = 2 * 30
		9:
			_player.get(&"_grab").call(&"release")
			_wait = 3 * 30
		10:
			_check(_chair.global_position.distance_to(_chair_home) <= GrabRules.RETURNED_DISTANCE + 0.5, "la sedia è di nuovo al suo posto (%.1f m)" % _chair.global_position.distance_to(_chair_home))
			_check(_level() == Hostility.Level.NONE, "rimessa a posto, a Ernesto passa (%s)" % Hostility.Level.keys()[_level()])
			# 6. Ernesto sa di un furto e ha Giulia vicino
			var m := Memory.new()
			m.subject = P
			m.verb = &"stole_from"
			m.object = &"ernesto"
			m.emotional_weight = -50.0
			m.game_time = _ws.get_node("/root/GameClock").time.total_hours
			_mind.memory.add(m)
			TheftRules.caught(_mind, P)
			_place(_giulia, _ernesto.global_position + Vector3(2.0, 0.0, 0.0))
			_wait = 20 * 30
		11:
			_check(_denounced.any(func(d: StringName) -> bool: return String(d).begins_with("ernesto>giulia")), "Ernesto dice a Giulia che il giocatore è un ladro (%s)" % [_denounced])
			var giulia: NpcMind = _ws.minds[&"giulia"]
			_check(giulia.memory.about(P).any(func(m: Memory) -> bool: return m.verb == &"stole_from"), "e Giulia adesso lo sa")
			print("ESITO: %s" % ("ok" if _problems.is_empty() else "%d problemi" % _problems.size()))
			quit(0 if _problems.is_empty() else 1)
			return true
	return false
