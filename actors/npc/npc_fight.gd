class_name NpcFight
extends RefCounted
## Come mena un NPC che ti aggredisce (Hostility.Level.ATTACKING, deciso da Assault
## in sim/): ti viene addosso, prepara il pugno (si vede arrivare: è il momento di
## spostarsi) e colpisce se sei ancora a tiro. Tolto da npc.gd come NpcApproach.
## Il pugno è lo stesso del giocatore (Character.punch); qui non si decide niente.

## Oltre questa distanza lascia perdere e torna alle sue cose (il grado scende col tempo).
const ENGAGE_DISTANCE := 20.0
## Da qui in poi è a tiro: si ferma e prepara il pugno.
const STRIKE_DISTANCE := 1.35
## Sotto questa distanza corre.
const RUN_FROM := 3.0

var _npc: Npc
var _windup := -1.0  # secondi al colpo (−1 = non sta caricando)


func _init(npc: Npc) -> void:
	_npc = npc


## Una passata: true se se ne sta occupando (inseguire o menare).
func update(delta: float, target: Character, dist: float) -> bool:
	if target == null or dist > ENGAGE_DISTANCE or target.is_knocked_out():
		_windup = -1.0
		return false
	_npc.face(target.global_position, delta)
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			_strike(target)
		return true
	if dist > STRIKE_DISTANCE:
		_npc.move_input = _npc.steer_to(target.global_position)
		_npc.wants_sprint = dist > RUN_FROM
		return true
	if _npc.can_punch():
		_windup = CombatRules.PUNCH_WINDUP
		if _npc.model != null:
			_npc.model.play_action(&"pugno")
	return true


func _strike(target: Character) -> void:
	var origin := _npc.head_position() - Vector3(0.0, 0.25, 0.0)
	var aim := target.global_position + Vector3(0.0, target.stand_height * 0.75, 0.0)
	_npc.punch(origin, aim - origin, target)
