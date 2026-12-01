class_name NpcZombieFlight
extends RefCounted
## Aiutante di Npc (come NpcRescue): un abitante e gli zombie. Ogni tanto guarda se ce
## n'è uno vicino (solo la distanza, da dentro casa quasi niente: ZombieScare.sees),
## lo dice a WorldState.report_zombie_seen() e, se è uno spavento nuovo, lo grida.
## Finché ha paura (ZombieScare.is_panicking): scappa dallo zombie se è vicino,
## altrimenti corre a casa e ci resta; la porta la tiene chiusa la casa in guardia.

## Ogni quanti secondi reali si guarda intorno.
const LOOK_EVERY := 0.4
## Sotto questa distanza scappa dritto dalla parte opposta, invece di andare a casa.
const FLEE_FROM := 12.0

var _npc: Npc
var _look_in := 0.0
var _zombie: Node3D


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
	if not ZombieScare.is_panicking(mind, now):
		return false
	if _zombie != null and is_instance_valid(_zombie) and not (_zombie as Character).is_dead():
		var away := _npc.global_position - _zombie.global_position
		away.y = 0.0
		if away.length() < FLEE_FROM:
			_npc.move_input = _npc.steer_to(_npc.global_position + away.normalized() * 6.0)
			_npc.wants_sprint = true
			return true
	# lontano dallo zombie: a casa. Se quello che sta facendo è già in casa sua (il letto), lo lasci fare.
	var target: PlaceInfo = WorldState.places.get(mind.current_target)
	if mind.home_place == &"" or (target != null and target.owner_id == mind.npc_id):
		return false
	if _npc.current_house == mind.npc_id:
		return true  # dentro: aspetta che passi
	_npc.move_input = _npc.steer_to(WorldState.place_position(mind.home_place, _npc.global_position))
	_npc.wants_sprint = true
	return true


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
