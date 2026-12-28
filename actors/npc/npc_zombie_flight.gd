class_name NpcZombieFlight
extends RefCounted
## Aiutante di Npc (come NpcRescue): un abitante e gli zombie. Ogni tanto guarda se ce
## n'è uno vicino (solo la distanza, da dentro casa quasi niente: ZombieScare.sees),
## lo dice a WorldState.report_zombie_seen() e, se è uno spavento nuovo, lo grida.
## Finché ha paura (ZombieScare.is_panicking): scappa dallo zombie se è vicino,
## altrimenti corre a casa e ci resta; la porta la tiene chiusa la casa in guardia.
## Vale per ogni causa di terrore (Terror: spari, morti, zombie): in casa trema; se ha
## un morto da denunciare (mind.reporting) prima lascia fare NpcReport.

## Ogni quanti secondi reali si guarda intorno.
const LOOK_EVERY := 0.4
## Sotto questa distanza scappa, invece di andare a casa.
const FLEE_FROM := 12.0
## Una volta in fuga, smette solo oltre questa distanza: senza questo margine, a 12 metri
## tornerebbe verso casa (cioè verso lo zombie) e subito dopo scapperebbe, avanti e indietro.
const SAFE_FROM := 18.0
## Quanto lontano guarda per scegliere dove scappare, e in quante direzioni.
const FLEE_STEP := 7.0
const FLEE_DIRECTIONS := 12
## Quanto trema in casa (m) e quanto in fretta (rad/s), come NpcDread.
const SHAKE := 0.012
const SHAKE_SPEED := 46.0

var _npc: Npc
var _look_in := 0.0
var _zombie: Node3D
var _fleeing := false
## Dove sta scappando: un punto della navmesh scelto ogni LOOK_EVERY, non a ogni passo
## (un punto che cambia sempre fa ricalcolare il percorso e non lo fa partire mai).
var _flee_to := Vector3.INF
var _shake_time := 0.0
var _shaking := false


func _init(npc: Npc) -> void:
	_npc = npc


## True se se ne occupa lui (scappa o corre a casa): la routine aspetta.
func update(delta: float) -> bool:
	var mind := _npc.mind
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_look_around()
	var now: float = GameClock.time.total_hours
	if not ZombieScare.is_panicking(mind, now) or ((mind.reporting != &"" or WorldState.alarms.errand_of(mind.npc_id) != null) and not _fleeing):
		_still()
		return false
	var at_home := Household.same_home(_npc.current_house, mind.npc_id, WorldState.households)
	if at_home:
		_fleeing = false  # in casa sua è al sicuro (lo scorridore non entra): non esce a scappare
	elif _zombie != null and is_instance_valid(_zombie) and not (_zombie as Character).is_dead():
		var dist := _flat(_npc.global_position - _zombie.global_position).length()
		_fleeing = dist < (SAFE_FROM if _fleeing else FLEE_FROM)
		if _fleeing:
			if _flee_to == Vector3.INF or _flat(_flee_to - _npc.global_position).length() < 1.5:
				_flee_to = _pick_flee_point(mind)
			_npc.move_input = _npc.steer_to(_flee_to)
			_npc.wants_sprint = true
			return true
	else:
		_fleeing = false
	_flee_to = Vector3.INF
	# lontano dallo zombie: a casa, o al rifugio che si è scelto (Panic). Se quello che sta facendo è già in casa sua (il letto), lo lasci fare.
	var target: PlaceInfo = WorldState.places.get(mind.current_target)
	# (casa sua tra i muri: l'orto o il cortile no, revisione I4)
	var refuge := Panic.refuge(mind, now)
	if refuge == &"" or MoodRules.shelters(mind, target, WorldState.households, WorldState.buildings):
		_still()
		return false
	if at_home and refuge == mind.home_place:
		_shake(delta)  # dentro: trema e aspetta che passi
		return true
	_still()
	_npc.move_input = _npc.steer_to(WorldState.place_position(refuge, _npc.global_position))
	_npc.wants_sprint = true
	return true


## Dove scappare: fra i punti della navmesh tutt'intorno, quello che allontana di più dallo
## zombie, preferendo a parità quelli verso casa (così la fuga porta anche al riparo).
func _pick_flee_point(mind: NpcMind) -> Vector3:
	var pos := _npc.global_position
	var map := _npc.get_world_3d().navigation_map
	var home := WorldState.place_position(mind.home_place, pos) if mind.home_place != &"" else pos
	var best := pos
	var best_score := -INF
	for i in FLEE_DIRECTIONS:
		var a := TAU * float(i) / float(FLEE_DIRECTIONS)
		var point := NavigationServer3D.map_get_closest_point(map, pos + Vector3(cos(a), 0.0, sin(a)) * FLEE_STEP)
		if _flat(point - pos).length() < 2.0:
			continue  # lì c'è un ostacolo (una panca, un muro): non ci si allontana
		var score := _flat(point - _zombie.global_position).length() - 0.4 * _flat(point - home).length()
		if score > best_score:
			best_score = score
			best = point
	return best


func _shake(delta: float) -> void:
	if _npc.model == null:
		return
	_shake_time += delta
	_shaking = true
	_npc.activity = &""
	_npc.model.position.x = sin(_shake_time * SHAKE_SPEED) * SHAKE
	_npc.model.position.z = cos(_shake_time * SHAKE_SPEED * 0.77) * SHAKE * 0.6


func _still() -> void:
	if _shaking and _npc.model != null:
		_npc.model.position.x = 0.0
		_npc.model.position.z = 0.0
	_shaking = false


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _look_around() -> void:
	var best: Node3D = null
	var best_dist := INF
	for z: Node in _npc.get_tree().get_nodes_in_group(&"zombie"):
		var body := z as Character
		if body == null or body.is_dead():
			continue
		var d := body.global_position.distance_to(_npc.global_position)
		if d < best_dist:
			best_dist = d
			best = body
	_zombie = best
	if best == null:
		return
	if not ZombieScare.sees(best_dist, GameClock.time.hour(), _npc.is_indoor, _npc.mind.is_asleep()):
		return
	if WorldState.report_zombie_seen(_npc.mind.npc_id, best.global_position) and _npc.voice.can_speak():
		_npc.say_line(_npc.line_for(ZombieScare.SHOUT_SITUATION, ZombieScare.SHOUT_LINE))
		_npc.voice.hush(3.0)


## Cosa sta facendo, per la scritta sopra la testa (Npc.body_doing): scappa, trema in
## casa o corre a casa.
func doing() -> String:
	if _fleeing:
		return "scappa"
	return "trema" if _shaking else ("corre al riparo" if Panic.is_away(_npc.mind, GameClock.time.total_hours) else "corre a casa")
