class_name NpcNavigation
extends RefCounted
## Come un NPC arriva a un punto: segue la navmesh del paese, gira attorno agli
## altri personaggi e, se resta bloccato, prova i rimedi di StuckTracker dal più
## leggero al più drastico (ricalcola, torna indietro, chiede permesso, si rimette
## sul percorso, chiede aiuto e rinuncia). Aiutante di actors/npc/npc.gd.

## Ha chiesto aiuto e rinuncia alla meta: l'NPC lo dice alla mente, che sceglie altro.
signal gave_up
## Ha provato un rimedio (per il pannello di debug e per i test).
signal recovery_tried(step: StuckTracker.Step)

## Entro questa distanza (in pianta) dalla meta, se non riesce più ad avvicinarsi
## (c'è gente, una sedia in mezzo) e la vede, si considera arrivato.
const NEAR_RADIUS := 3.0
const NEAR_HEIGHT := 1.2
## Si allontana dal punto in cui si era fermato vicino alla meta: non è più "arrivato".
const SETTLE_LEASH := 1.5
const BACK_OFF_SECONDS := 0.7
const PASS_SECONDS := 2.5
## Un punto del percorso è raggiunto entro questa distanza in pianta. Stretta: nelle
## porte il corridoio camminabile è largo pochi centimetri, e tagliare la curva anche
## solo di mezzo metro manda contro lo stipite.
const WAYPOINT_RADIUS := 0.25
## ...e a questa in altezza: sulle scale non deve "toccare" i punti del piano di sopra.
const WAYPOINT_HEIGHT := 0.5
## Ogni quanti secondi ricalcola il percorso mentre cammina.
const REPATH_SECONDS := 2.0
## Ogni quanti metri lascia una "briciola": un punto buono a cui tornare.
const CRUMB_SPACING := 1.0
const MAX_CRUMBS := 8
## Chi si muove da sé: personaggi e animali. Non sono muri: si può chiedere permesso.
const MOVING_GROUPS: Array[StringName] = [&"character", &"animal"]
## Distanza dal segnaposto del luogo a cui ogni NPC si ferma (vedi spot_near()).
const SPOT_RADIUS := 0.6
## Quanto stare lontani dal centro di un vano per fermarsi (punto personale o arrivato).
## Era 1,1 m: l'utente (12/12/2026) vedeva chi entrava restare "sulla porta" (Nino al
## negozio, Tóni alla baita, l'appuntato in caserma si fermavano a 1,15 m dal vano).
const DOORWAY_KEEP_CLEAR := 1.7
## E dai capi delle scale.
const STAIRS_KEEP_CLEAR := 1.3
## Quanto può avanzare lungo il percorso quando si rimette in strada (m).
const SKIP_AHEAD := 1.5
## Se il prossimo punto del percorso è più in alto di così, c'è un gradino da scavalcare.
const STEP_UP := 0.3

var agent: NavigationAgent3D
var tracker := StuckTracker.new()
## L'ultimo rimedio provato e quanti in tutto (debug).
var last_step := StuckTracker.Step.NONE
var recoveries := 0
## L'ultimo blocco scritto nel diario (BlockDiary), per F3.
var last_block := ""

var _npc: Character
var _safe_velocity := Vector3.ZERO
var _has_safe := false
var _back_off_left := 0.0
var _back_off_dir := Vector3.ZERO
var _pass_left := 0.0
var _passing: Array[PhysicsBody3D] = []
var _crumbs: Array[Vector3] = []
var _side := 1.0
var _settled_target := Vector3.INF
var _settled_at := Vector3.INF
var _path := PackedVector3Array()
var _types := PackedInt32Array()  # per ogni punto: regione o collegamento (scala)
var _query := NavigationPathQueryParameters3D.new()
var _result := NavigationPathQueryResult3D.new()
var _index := 0
var _path_target := Vector3.INF
var _path_age := 0.0
var _region: Node
var _spots: Dictionary = {}  # centro del luogo -> punto personale
## Il turno alle porte (DoorwayRules): la porta più vicina sul cammino e da quanto aspetta.
var _door: Node3D
var _door_look := 0.0
var _door_waited := 0.0


func _init(npc: Character, _arrive_distance: float) -> void:
	_npc = npc
	# Il NavigationAgent3D qui serve solo a girarsi attorno a vicenda (RVO): il percorso
	# lo seguiamo noi (vedi _next_point), misurando le distanze in pianta.
	agent = NavigationAgent3D.new()
	agent.radius = 0.3
	agent.height = 1.8
	agent.avoidance_enabled = true
	agent.neighbor_distance = 5.0
	agent.max_neighbors = 6
	agent.time_horizon_agents = 1.2
	agent.max_speed = npc.sprint_speed
	agent.velocity_computed.connect(_on_velocity_computed)
	_query.metadata_flags = NavigationPathQueryParameters3D.PATH_METADATA_INCLUDE_TYPES
	npc.add_child(agent)


## Direzione in cui camminare (lunghezza 0..1) per arrivare a `target`.
## Vector3.ZERO = sta fermo (navmesh in cottura, o arrivato abbastanza vicino).
func steer(target: Vector3, delta: float) -> Vector3:
	var pos := _npc.global_position
	if not _navmesh_ready():
		return Vector3.ZERO  # il paese sta ancora cuocendo la navmesh: aspetta
	if not _path_target.is_equal_approx(target):
		_settled_target = Vector3.INF
		tracker.new_goal()
		_plan(target)
	if is_settled_at(target):
		return Vector3.ZERO
	_update_pass(delta)
	var wait := _wait_for_door(delta, pos)
	if wait != Vector3.INF:
		tracker.update(delta, false, pos)  # si fa da parte apposta: non è un blocco
		return wait
	var step := tracker.update(delta, true, pos, remaining_distance())
	if _back_off_left > 0.0:
		_back_off_left -= delta
		if _back_off_left <= 0.0:
			_plan(target)
		return _back_off_dir
	var next := _next_point(pos, target, delta)
	var dir := _flat(next - pos).normalized()
	_drop_crumb(pos)
	if is_path_finished() and _try_settle(target):
		return Vector3.ZERO
	if step != StuckTracker.Step.NONE:
		last_step = step
		recoveries += 1
		recovery_tried.emit(step)
		if step >= StuckTracker.Step.BACK_OFF:
			_note_block(step, next)
		if _recover(step, target, next, dir):
			return Vector3.ZERO
	if _pass_left > 0.0:
		return dir  # sta passando in mezzo agli altri: tira dritto
	return _avoid(dir)


# --- Porte: chi passa per primo ----------------------------------------------------

## Ogni quanti secondi cerca la porta più vicina, e quanto lontano.
const DOOR_LOOK_SECONDS := 0.3
const DOOR_LOOK_RADIUS := 2.6


## Se deve aspettare il suo turno a una porta: la direzione per farsi da parte (fuori
## dal vano, dalla sua parte) o ZERO se è già in attesa al posto giusto; INF se passa.
func _wait_for_door(delta: float, pos: Vector3) -> Vector3:
	_door_look -= delta
	if _door_look <= 0.0:
		_door_look = DOOR_LOOK_SECONDS
		_door = _nearest_door()
	if _door == null or not is_instance_valid(_door) or _pass_left > 0.0 or _on_link():
		_door_waited = 0.0
		return Vector3.INF
	var dist: float = _door.call(&"distance_to_doorway", _npc)
	var has_turn: bool = dist > DoorwayRules.WAIT_DISTANCE + 0.4 or _door.call(&"claim", _npc)
	if not DoorwayRules.must_wait(dist, has_turn, _door_waited):
		_door_waited = 0.0
		return Vector3.INF
	_door_waited += delta
	var away := _flat(pos - (_door.call(&"doorway_center") as Vector3))
	if away.length() >= DoorwayRules.WAIT_DISTANCE or away.length() < 0.05:
		return Vector3.ZERO  # fuori dal vano: aspetta lì
	return away.normalized()


func _nearest_door() -> Node3D:
	var best: Node3D = null
	var best_d := DOOR_LOOK_RADIUS
	for door: Node in _npc.get_tree().get_nodes_in_group(&"porte"):
		if not door.has_method(&"claim"):
			continue
		var d: float = door.call(&"distance_to_doorway", _npc)
		if d < best_d:
			best_d = d
			best = door as Node3D
	return best


## Vero se `point` è sulla soglia di una porta (entro DOORWAY_KEEP_CLEAR dal centro del
## vano) o a un capo di una scala (entro STAIRS_KEEP_CLEAR): lì non ci si ferma, né come
## punto personale né come "arrivato abbastanza vicino". L'utente vedeva l'appuntato
## sempre "incastrato" in cima alla scala di casa sua: era arrivato e stava lì.
func in_doorway(point: Vector3) -> bool:
	for end: Vector3 in _stair_ends():
		if Vector2(point.x - end.x, point.z - end.z).length() < STAIRS_KEEP_CLEAR and absf(point.y - end.y) < 1.0:
			return true
	for door: Node in _npc.get_tree().get_nodes_in_group(&"porte"):
		if not door.has_method(&"doorway_center") or not bool(door.get(&"npc_auto_open")):
			continue  # le finestre non sono un passaggio: davanti ci si può stare
		var c: Vector3 = door.call(&"doorway_center")
		if Vector2(point.x - c.x, point.z - c.z).length() < DOORWAY_KEEP_CLEAR and absf(point.y - c.y) < 1.5:
			return true
	return false


## I capi delle scale (NavigationLink3D) in coordinate del mondo, cercati una volta.
static var _stairs: Array[Vector3] = []
static var _stairs_tree_id := -1


func _stair_ends() -> Array[Vector3]:
	var scene := _npc.get_tree().current_scene
	if scene == null:
		return _stairs
	if _stairs_tree_id != scene.get_instance_id():
		_stairs.clear()
		_stairs_tree_id = scene.get_instance_id()
		for node: Node in scene.find_children("*", "NavigationLink3D", true, false):
			var link := node as NavigationLink3D
			_stairs.append(link.global_transform * link.start_position)
			_stairs.append(link.global_transform * link.end_position)
	return _stairs


# --- Percorso ---------------------------------------------------------------------

## Calcola il percorso da dove si trova a `target` (porte e scale comprese).
## Con `keep_better` tiene quello che ha se il nuovo non arriva alla meta e il vecchio
## sì: a metà scala la navmesh è un'isola, e da lì un percorso nuovo finirebbe subito.
func _plan(target: Vector3, keep_better := false) -> void:
	_query.map = agent.get_navigation_map()
	_query.start_position = _npc.global_position
	_query.target_position = target
	NavigationServer3D.query_path(_query, _result)
	_path_age = 0.0
	if keep_better and _path_target.is_equal_approx(target) and is_target_reachable() and not _reaches(_result.path, target):
		return
	_path = _result.path
	_types = _result.path_types
	_index = 1 if _path.size() > 1 else 0
	_path_target = target
	tracker.replanned(remaining_distance())


## Metri di strada che restano lungo il percorso (in pianta, più i dislivelli): da qui
## StuckTracker capisce se si avvicina davvero o gira in tondo. -1 se non c'è percorso.
func remaining_distance() -> float:
	if _path.is_empty() or _index >= _path.size():
		return -1.0
	var total := _npc.global_position.distance_to(_path[_index])
	for i in range(_index, _path.size() - 1):
		total += _path[i].distance_to(_path[i + 1])
	return total


## Sta percorrendo un collegamento (una scala): il tratto è una linea tesa tra due
## piani, fuori dalla navmesh. Qui non si ricalcola: da metà scala la strada "più
## breve" per la navmesh sarebbe tornare giù a riprendere il collegamento.
func _on_link() -> bool:
	return _index > 0 and _index < _path.size() and _index - 1 < _types.size() \
		and _types[_index - 1] == NavigationPathQueryResult3D.PATH_SEGMENT_TYPE_LINK


## Il prossimo punto verso cui camminare. I punti del percorso si considerano
## raggiunti misurando in pianta: la navmesh sta qualche centimetro sopra il
## terreno (di più sui pendii), e in 3D un punto "sospeso" non si tocca mai.
func _next_point(pos: Vector3, target: Vector3, delta: float) -> Vector3:
	_path_age += delta
	if _path_age > REPATH_SECONDS and not _on_link() and _is_on_navmesh(pos):
		_plan(target, true)  # ogni tanto ricontrolla: l'hanno spinto, ha girato attorno a qualcuno
	while _index < _path.size() and _flat(_path[_index] - pos).length() < WAYPOINT_RADIUS and absf(_path[_index].y - pos.y) < WAYPOINT_HEIGHT:
		_index += 1
	if _index >= _path.size():
		return target  # percorso finito (o nessun percorso): l'ultimo tratto va dritto
	return _path[_index]


## Ha percorso tutta la strada che la navmesh gli dava.
func is_path_finished() -> bool:
	return _index >= _path.size()


## Vero se il percorso calcolato porta davvero alla meta (e non al punto più vicino raggiungibile).
func is_target_reachable() -> bool:
	return _reaches(_path, _path_target)


static func _reaches(path: PackedVector3Array, target: Vector3) -> bool:
	if path.is_empty():
		return false
	var end := path[path.size() - 1]
	return _flat(end - target).length() < NEAR_RADIUS and absf(end.y - target.y) < NEAR_HEIGHT + 0.5


func _is_on_navmesh(pos: Vector3) -> bool:
	var on_mesh := NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), pos)
	return _flat(on_mesh - pos).length() < 0.3 and absf(on_mesh.y - pos.y) < 0.6


## Da chiamare quando l'NPC non vuole camminare: per gli altri è un ostacolo fermo.
func idle() -> void:
	if agent.avoidance_enabled:
		agent.velocity = Vector3.ZERO
	_has_safe = false


## Nuova azione o nuova meta: si ricomincia da capo.
func reset() -> void:
	tracker.reset()
	_path_target = Vector3.INF
	_settled_target = Vector3.INF
	_back_off_left = 0.0
	_crumbs.clear()
	_end_pass()


## Vero se si è fermato abbastanza vicino a `target` da contare come arrivato
## (vedi NEAR_RADIUS) e da allora non si è allontanato.
func is_settled_at(target: Vector3) -> bool:
	return _settled_target.is_equal_approx(target) and _npc.global_position.distance_to(_settled_at) < SETTLE_LEASH


## Il punto in cui questo NPC si mette quando va in un luogo: a SPOT_RADIUS dal
## segnaposto, ognuno dalla sua parte, così in cinque all'osteria non puntano tutti
## allo stesso metro quadro. Se lì non si può stare (muro, altra stanza) resta il centro.
func spot_near(center: Vector3) -> Vector3:
	if not _navmesh_ready():
		return center
	if _spots.has(center):
		return _spots[center]
	var map := agent.get_navigation_map()
	var base := NavigationServer3D.map_get_closest_point(map, center)
	if base.is_zero_approx() and not center.is_zero_approx():
		return center  # la navmesh non è ancora sulla mappa: non si tiene in memoria un punto sbagliato
	var angle := deg_to_rad(float(String(_npc.character_id).hash() % 360))
	var wanted := NavigationServer3D.map_get_closest_point(map, center + Vector3(SPOT_RADIUS, 0.0, 0.0).rotated(Vector3.UP, angle))
	var spot := center
	if _flat(base - center).length() < 1.0 and _flat(wanted - center).length() <= SPOT_RADIUS + 0.2 and absf(wanted.y - base.y) < 0.3:
		var path := NavigationServer3D.map_get_path(map, base, wanted, true)
		var length := 0.0
		for i in range(1, path.size()):
			length += path[i - 1].distance_to(path[i])
		if not path.is_empty() and length < SPOT_RADIUS * 2.5 and not in_doorway(wanted):
			spot = Vector3(wanted.x, center.y, wanted.z)
	if in_doorway(spot):
		spot = _clear_spot(map, center, base, angle, spot)
	_spots[center] = spot
	return spot


## Due corpi non ricompaiono nello stesso punto (salto dell'ora): messi uno dentro
## l'altro la fisica li spinge in alto, fin sul soffitto, e da lì non si scende più
## (Gigi e Rosa al bancone dell'osteria: lui non arrivava più dall'appuntato). Se entro
## BODY_GAP da `point` c'è già qualcuno (`taken`), cerca lì attorno un punto libero della
## navmesh allo stesso piano; se non c'è resta `point`.
const BODY_GAP := 0.7

func free_spot(point: Vector3, taken: Array[Vector3]) -> Vector3:
	if _is_free(point, taken) or not _navmesh_ready():
		return point
	var map := agent.get_navigation_map()
	var base := NavigationServer3D.map_get_closest_point(map, point)
	var angle := deg_to_rad(float(String(_npc.character_id).hash() % 360))
	for radius: float in [0.9, 1.4, 1.9]:
		for i in 8:
			var probe := point + Vector3(radius, 0.0, 0.0).rotated(Vector3.UP, angle + TAU * float(i) / 8.0)
			var p := NavigationServer3D.map_get_closest_point(map, probe)
			if _flat(p - probe).length() > 0.3 or absf(p.y - base.y) > 0.3 or in_doorway(p):
				continue
			var spot := Vector3(p.x, point.y, p.z)
			if _is_free(spot, taken) and not NavigationServer3D.map_get_path(map, base, p, true).is_empty():
				return spot
	return point


func _is_free(point: Vector3, taken: Array[Vector3]) -> bool:
	for other: Vector3 in taken:
		if _flat(other - point).length() < BODY_GAP and absf(other.y - point.y) < 1.5:
			return false
	return true


## Il segnaposto sta su una soglia o in cima a una scala: cerca attorno, sempre più
## lontano, un punto della navmesh allo stesso piano che non lo sia.
func _clear_spot(map: RID, center: Vector3, base: Vector3, angle: float, fallback: Vector3) -> Vector3:
	for radius: float in [1.2, 1.8, 2.4, 3.0, 3.6]:
		for i in 8:
			var probe := center + Vector3(radius, 0.0, 0.0).rotated(Vector3.UP, angle + TAU * float(i) / 8.0)
			var p := NavigationServer3D.map_get_closest_point(map, probe)
			if _flat(p - probe).length() > 0.3 or absf(p.y - base.y) > 0.3 or in_doorway(p):
				continue
			var path := NavigationServer3D.map_get_path(map, base, p, true)
			var length := 0.0
			for k in range(1, path.size()):
				length += path[k - 1].distance_to(path[k])
			if not path.is_empty() and length < radius * 2.5:
				return Vector3(p.x, center.y, p.z)
	return fallback


## Un blocco vero: una riga nel diario dei blocchi (user://blocchi.txt) e in F3.
func _note_block(step: StuckTracker.Step, next: Vector3) -> void:
	var mind: Variant = _npc.get(&"mind")
	var target := String(mind.current_target) if mind != null else "?"
	var clock: Node = _npc.get_node_or_null(^"/root/GameClock")
	var when := ""
	if clock != null:
		var time: GameTime = clock.get(&"time")
		when = "g%d %02d:%02d" % [time.day(), time.hour_int(), int(fposmod(time.hour(), 1.0) * 60.0)]
	var line := BlockDiary.note(_npc, step, next, target, when)
	if line != "":
		last_block = line
		var game_log: Node = _npc.get_node_or_null(^"/root/GameLog")
		if game_log != null:
			game_log.call(&"add", EventLog.Kind.BLOCCO, line.substr(line.find(" ", line.find(" ") + 1) + 1))


## Seduto o in piedi: chi è seduto non conta per chi gli gira attorno.
func set_avoidance(enabled: bool) -> void:
	agent.avoidance_enabled = enabled


## Una riga per il pannello di debug (F3).
func debug_text() -> String:
	const NAMES := ["nessuno", "ricalcola", "torna indietro", "chiede permesso", "si rimette in strada", "chiede aiuto"]
	var state := "libero"
	if tracker.is_stalled():
		state = "FERMO da %.0f s" % tracker.stalled
	elif _settled_target != Vector3.INF:
		state = "arrivato lì vicino"
	var text := "%s · rimedi provati %d (ultimo: %s) · rinunce %d" % [state, recoveries, NAMES[last_step], tracker.give_ups]
	if tracker.no_progress >= StuckTracker.NO_PROGRESS_GRACE:
		text += " · NON SI AVVICINA da %.0f s" % tracker.no_progress
	if last_block != "":
		text += "\n    ultimo blocco: " + last_block
	return text


## Il punto verso cui sta camminando e il resto del percorso (per le prove lunghe).
func debug_next_point() -> Vector3:
	return _path[_index] if _index < _path.size() else _path_target


func debug_path() -> String:
	var points: PackedStringArray = []
	for i in range(_index, mini(_index + 4, _path.size())):
		points.append(str(_path[i].snappedf(0.01)))
	return "%d/%d: %s" % [_index, _path.size(), " > ".join(points)]


# --- Rimedi ---------------------------------------------------------------------

## Esegue il rimedio. Vero se per questo passo deve stare fermo.
func _recover(step: StuckTracker.Step, target: Vector3, next: Vector3, dir: Vector3) -> bool:
	match step:
		StuckTracker.Step.REPATH:
			if _try_settle(target):
				return true
			_repath(target)
			_start_pass([&"animal"])  # un cane o un maiale tra i piedi si scavalca subito
			if next.y - _npc.global_position.y > STEP_UP:
				_npc.jump()  # un gradino sul percorso: lo scavalca
		StuckTracker.Step.BACK_OFF:
			if _try_settle(target):
				return true
			_start_back_off(dir)
		StuckTracker.Step.PASS_THROUGH:
			_start_pass()
		StuckTracker.Step.RESCUE:
			_rescue(target)
		StuckTracker.Step.GIVE_UP:
			gave_up.emit()
			return true
	return false


func _repath(target: Vector3) -> void:
	if not _on_link() and _is_on_navmesh(_npc.global_position):
		_plan(target, true)  # a metà scala si tiene il percorso che ha


## Torna verso l'ultimo punto buono, un po' di lato (una volta a destra, una a sinistra).
func _start_back_off(dir: Vector3) -> void:
	var back := -dir
	if _crumbs.size() >= 2:
		var to_crumb := _flat(_crumbs[-2] - _npc.global_position)
		if to_crumb.length() > 0.3:
			back = to_crumb.normalized()
	_side = -_side
	_back_off_dir = back.rotated(Vector3.UP, deg_to_rad(35.0) * _side)
	_back_off_left = BACK_OFF_SECONDS


## "Permesso!": per qualche secondo non urta gli altri personaggi.
func _start_pass(groups: Array[StringName] = MOVING_GROUPS) -> void:
	_end_pass()
	for group: StringName in groups:
		for node in _npc.get_tree().get_nodes_in_group(group):
			var body := node as PhysicsBody3D
			if body != null and body != _npc:
				_npc.add_collision_exception_with(body)
				_passing.append(body)
	_pass_left = PASS_SECONDS


## Si fa largo subito tra gli abitanti, senza aspettare di restare bloccato: chi ha appena
## sfondato una porta non si ferma dietro al curioso rimasto nel vano. Il giocatore no: è
## un muro come sempre.
func make_way() -> void:
	_start_pass([&"npc"])


## Si era accontentato di fermarsi lì vicino perché gli altri gli chiudevano la strada:
## non si accontenta più e passa in mezzo a loro.
func push_through() -> void:
	_settled_target = Vector3.INF
	if _pass_left <= 0.0:
		make_way()


func _update_pass(delta: float) -> void:
	if _pass_left <= 0.0:
		return
	_pass_left -= delta
	if _pass_left <= 0.0:
		_end_pass()


func _end_pass() -> void:
	for body in _passing:
		if is_instance_valid(body):
			_npc.remove_collision_exception_with(body)
	_passing.clear()
	_pass_left = 0.0


## Si rimette in strada: sulla navmesh se ne era uscito (salito su un mobile),
## all'ultimo punto buono se da qui la meta non si raggiunge, oppure un passo più
## avanti lungo il percorso se niente di solido lo separa da lì.
func _rescue(target: Vector3) -> void:
	var pos := _npc.global_position
	var map := agent.get_navigation_map()
	var on_mesh := NavigationServer3D.map_get_closest_point(map, pos)
	var off := on_mesh - pos
	if _flat(off).length() > 0.3 or absf(off.y) > 0.45:
		_move_to(on_mesh)
	elif not is_target_reachable() and not _crumbs.is_empty():
		_move_to(_crumbs[-1])
	else:
		var ahead := _point_ahead(pos)
		if ahead != Vector3.INF and _is_clear(pos, ahead):
			_move_to(ahead)
	_plan(target)


func _move_to(point: Vector3) -> void:
	_npc.global_position = point + Vector3(0.0, 0.05, 0.0)
	_npc.velocity = Vector3.ZERO


## Il punto a SKIP_AHEAD metri da qui lungo il percorso (INF se non c'è percorso).
func _point_ahead(pos: Vector3) -> Vector3:
	var path := _path
	var i := _index
	if path.is_empty() or i >= path.size():
		return Vector3.INF
	var left := SKIP_AHEAD
	var from := pos
	while i < path.size():
		var d := from.distance_to(path[i])
		if d >= left:
			return from.lerp(path[i], left / d)
		left -= d
		from = path[i]
		i += 1
	return path[path.size() - 1]


## Niente di solido (muro, porta, mobile) tra `from` e `to`, a mezza altezza.
## Gli altri personaggi non contano.
func _is_clear(from: Vector3, to: Vector3) -> bool:
	var up := Vector3(0.0, 0.9, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from + up, to + up)
	var exclude: Array[RID] = []
	for group: StringName in MOVING_GROUPS:
		for node in _npc.get_tree().get_nodes_in_group(group):
			if node is CollisionObject3D:
				exclude.append((node as CollisionObject3D).get_rid())
	query.exclude = exclude
	query.collision_mask = 1  # non gli oggetti per terra
	return _npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Vicino alla meta e in vista: conta come arrivato (c'è gente o un mobile sul punto esatto).
func _try_settle(target: Vector3) -> bool:
	var pos := _npc.global_position
	if _flat(target - pos).length() > NEAR_RADIUS or absf(target.y - pos.y) > NEAR_HEIGHT:
		return false
	if not _is_clear(pos, Vector3(target.x, pos.y, target.z)):
		return false
	if in_doorway(pos):
		return false  # non si pianta sulla soglia: la porta resterebbe aperta e chiude il passo
	_settled_target = target
	_settled_at = pos
	tracker.reset()
	return true


# --- Interni ----------------------------------------------------------------------

func _avoid(dir: Vector3) -> Vector3:
	if not agent.avoidance_enabled:
		return dir
	var speed := _npc.current_speed()
	agent.velocity = dir * speed
	if not _has_safe or speed <= 0.0:
		return dir
	var safe := _flat(_safe_velocity) / speed
	return safe.limit_length(1.0)


func _on_velocity_computed(safe_velocity: Vector3) -> void:
	_safe_velocity = safe_velocity
	_has_safe = true


## Lascia una briciola ogni metro, ma solo dove si cammina davvero e da dove la meta si raggiunge.
func _drop_crumb(pos: Vector3) -> void:
	if not _npc.is_on_floor() or not is_target_reachable():
		return
	if not _crumbs.is_empty() and pos.distance_to(_crumbs[-1]) < CRUMB_SPACING:
		return
	var on_mesh := NavigationServer3D.map_get_closest_point(agent.get_navigation_map(), pos)
	if on_mesh.distance_to(pos) > 0.45:
		return
	_crumbs.append(on_mesh)
	if _crumbs.size() > MAX_CRUMBS:
		_crumbs.pop_front()


func _navmesh_ready() -> bool:
	if _region == null or not is_instance_valid(_region):
		_region = _npc.get_tree().get_first_node_in_group(&"navigazione")
	return _region == null or bool(_region.get(&"baked"))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
