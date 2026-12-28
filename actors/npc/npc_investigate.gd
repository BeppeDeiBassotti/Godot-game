class_name NpcInvestigate
extends RefCounted
## Va a vedere cos'è stato (scheda 25, R3; chi va e chi resta lo decide Investigate): dopo
## un rumore che non torna o uno finito a terra, uno solo tra i presenti lascia quello che
## fa, cammina fin lì, si guarda intorno, dice la sua e torna alla sua vita. Gli altri
## restano girati a guardare. Come NpcApproach: qui c'è solo la strada e il gesto.

## Si ferma a questa distanza dal punto; rinuncia dopo questi secondi di strada.
const REACH := 1.6
const PATIENCE := 14.0
## Secondi che resta a guardarsi intorno, arrivato.
const LOOK_SECONDS := 3.0
## Uno stimolo entro questi metri e questi secondi da un altro è "la stessa cosa".
const SAME_METERS := 6.0
const SAME_SECONDS := 20.0

## Chi sta andando a vedere che cosa, per tutti: [{point, at, count}].
static var _going: Array = []

var _npc: Npc
var _rng := RandomNumberGenerator.new()
var _point := Vector3.INF
var _kind: StringName = &""
var _left := 0.0
var _looking := 0.0


func _init(npc: Npc) -> void:
	_npc = npc
	_rng.seed = hash(npc.character_id) + 13


func is_active() -> bool:
	return _point != Vector3.INF


## Il riflesso è partito (NpcReflex): è il caso di andare a vedere?
func consider(kind: StringName, point: Vector3, grade: Reflex.Grade) -> Investigate.Role:
	if is_active() or _npc.conversation_partner != null:
		return Investigate.Role.NONE
	var mind := _npc.mind
	var p := mind.personality
	var entry := _entry(point)
	var going: int = entry["count"] if not entry.is_empty() else 0
	var role := Investigate.role(kind, grade, point.distance_to(_npc.global_position), Assault.courage(p, 0.0, 100.0, false),
		p.curiosity if p != null else 50.0, Childhood.is_child(mind), going,
		kind == AnimalHarm.YELP_KIND and WorldState.combat.yelp_owner(mind.npc_id, point))
	if role != Investigate.Role.GO:
		return role
	if entry.is_empty():
		_going.append({"point": point, "at": NpcReflex._seconds(), "count": 1})
	else:
		entry["count"] = going + 1
	_point = point
	_kind = kind
	_left = PATIENCE
	_looking = 0.0
	if _npc.voice.can_speak():
		_npc.say_line(_npc.line_for(&"controllo_vado", Investigate.fallback(&"controllo_vado", _rng)))
		_npc.voice.hush(0.6)
	return role


## Lo stimolo già noto vicino a `point` (o {}); toglie quelli vecchi.
static func _entry(point: Vector3) -> Dictionary:
	var now := NpcReflex._seconds()
	for i in range(_going.size() - 1, -1, -1):
		if now - float(_going[i]["at"]) > SAME_SECONDS:
			_going.remove_at(i)
	for e: Dictionary in _going:
		if (e["point"] as Vector3).distance_to(point) <= SAME_METERS:
			return e
	return {}


## Da chiamare nel _think del corpo: true finché se ne occupa.
func update(delta: float) -> bool:
	if not is_active():
		return false
	if _npc.mind.is_asleep():
		_stop()
		return false
	if _looking > 0.0:
		_looking -= delta
		_npc.activity = &"guardarsi_intorno"
		if _looking <= 0.0:
			_stop()
		return true
	_left -= delta
	var to := _point - _npc.global_position
	to.y = 0.0
	if to.length() > REACH and _left > 0.0:
		if _npc.spot != null and _npc.seated:
			_npc.spot.release()  # da seduto il corpo non cammina
		_npc.move_input = _npc.steer_to(_point)
		return true
	# arrivato (o non ci si arriva: guarda da dov'è)
	_npc.face(_point, delta)
	_looking = LOOK_SECONDS
	var situation: StringName = Investigate.info(_kind)["arrive"]
	_npc.say_line(_npc.line_for(situation, Investigate.fallback(situation, _rng)))
	_npc.voice.hush(0.6)
	return true


func _stop() -> void:
	_point = Vector3.INF
	_npc.navigation.reset()
