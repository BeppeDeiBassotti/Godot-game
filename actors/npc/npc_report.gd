class_name NpcReport
extends RefCounted
## Come un NPC porta la notizia di un morto (LawRules, deciso in sim/: mind.reporting):
## corre da chi di dovere (l'appuntato se c'è, sennò il sindaco, sennò il primo che
## trova) gridando, e quando gli arriva davanti glielo dice (WorldState.report_death_to).
## Tolto da npc.gd come NpcRescue: qui non si decide niente.

## Ogni quanti secondi reali ricontrolla da chi sta andando.
const CHECK_SECONDS := 2.0

var _npc: Npc
var _target: StringName = &""
var _check_left := 0.0
var _called := false
var _since := -1.0


func _init(npc: Npc) -> void:
	_npc = npc


## Una passata: true se sta correndo a dirlo (il resto aspetta).
func update(delta: float) -> bool:
	var mind := _npc.mind
	if mind.reporting == &"":
		_target = &""
		_called = false
		_since = -1.0
		return false
	var now := GameClock.time.total_hours
	if _since < 0.0:
		_since = now
	_check_left -= delta
	if _check_left <= 0.0 or _target == &"":
		_check_left = CHECK_SECONDS
		_target = WorldState.combat.report_target(mind.npc_id)
	if _target == &"" or now - _since > LawRules.GIVE_UP_HOURS or not WorldState.npc_positions.has(_target):
		# nessuno a cui dirlo: per adesso lascia perdere (ci ripenserà quando rivede il corpo)
		LawRules.learn_reported(mind, mind.reporting)
		mind.reporting = &""
		return false
	if not _called:
		_called = true
		var dead: NpcMind = WorldState.dead_minds.get(mind.reporting)
		var who: String = dead.first_name() if dead != null else "qualcuno"
		_npc.say_line(LineGrammar.finish(_npc.line_for(&"morto_corre", LawRules.LINES[&"morto_corre"]), {"morto": who}))
		_npc.voice.hush(1.5)
	var at: Vector3 = WorldState.npc_positions[_target]
	var to := at - _npc.global_position
	to.y = 0.0
	if to.length() > LawRules.TELL_DISTANCE or absf(at.y - _npc.global_position.y) > PerceptionRules.FLOOR_GAP:
		_npc.move_input = _npc.steer_to(at)
		_npc.wants_sprint = to.length() > 3.0
		return true
	_npc.face(at, delta)
	WorldState.report_death_to(mind.npc_id, _target)
	return true
