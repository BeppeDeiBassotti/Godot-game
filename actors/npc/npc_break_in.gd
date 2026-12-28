class_name NpcBreakIn
extends RefCounted
## Il corpo davanti a una porta chiusa a chiave quando ha una cosa urgente da fare di là
## (BreakIn): bussa, chiama, e se può la sfonda. Tolto da npc.gd come NpcLaw: qui non si
## decide niente, le regole sono in sim/property/break_in.gd.

var _npc: Npc
var _door: Door
## Una porta a cui ha già rinunciato: non ci riprova (finché non ne trova un'altra).
var _gave_up: Door
var _time := 0.0
var _force_time := -1.0
var _call_in := 0.0


func _init(npc: Npc) -> void:
	_npc = npc


## Ha una cosa urgente da fare: cerca un colpevole (l'appuntato), è in giro per
## un'emergenza (va a vedere, affronta, corre dall'autorità) o corre a soccorrere.
func urgent() -> bool:
	var id := _npc.mind.npc_id
	if _npc.mind.rescuing != &"":
		return true
	if WorldState.law.pursuit != &"" and WorldState.policing.officer() == id:
		return true
	return WorldState.alarms.errand_of(id) != null


## Ha una cosa urgente di là e la può sfondare: davanti alla folla ferma alla porta non
## aspetta il suo turno (l'appuntato restava dietro ai curiosi, prova del 23/12/2026).
func can_break() -> bool:
	return urgent() and BreakIn.can_force(_npc.mind, WorldState.policing.officer() == _npc.mind.npc_id)


## Una porta chiusa a chiave l'ha fermato: true se ci si mette lui (bussa, chiama, sfonda),
## false se non è cosa urgente e fa come sempre (rinuncia e sceglie altro).
func start(door: Door) -> bool:
	if door == null or door == _gave_up or not door.is_locked() or not urgent():
		return false
	if door != _door:
		_door = door
		_time = 0.0
		_force_time = -1.0
		_call_in = 0.0
	return true


## Una passata: true finché è alla porta a bussare o a sfondarla.
func update(delta: float) -> bool:
	if _door == null:
		return false
	if not is_instance_valid(_door) or _door.is_open() or not _door.is_locked() or not urgent():
		_door = null
		return false
	var at := _door.doorway_center()
	var to := at - _npc.global_position
	to.y = 0.0
	if to.length() > BreakIn.AT_DOOR:
		_door = null
		return false
	_npc.face(at, delta)
	_time += delta
	_call_in -= delta
	if _call_in <= 0.0 and _force_time < 0.0:
		_call_in = BreakIn.CALL_EVERY
		Audio.play_at(&"bussa", at, 0.0, 25.0)
		_npc.say_line(LineGrammar.finish(_npc.line_for(&"porta_aprite", BreakIn.LINES[&"porta_aprite"]), {}))
		WorldState.npc_event.emit(_npc.mind.npc_id, &"bussa_e_chiama", {"porta": _door.door_id})
	if not can_break():
		if _time >= BreakIn.GIVE_UP_SECONDS:
			_gave_up = _door
			_door = null
			# non ha con cosa aprirla: se andava a soccorrere uno, corre a chiamare l'autorità
			var ctx := WorldState.make_context()
			if _npc.mind.rescuing == &"" or not WorldState.alarms.run_for_help(_npc.mind.rescuing, _npc.mind, ctx.total_hours(), ctx.rng):
				_npc.mind.door_blocked(ctx)
			return false
		return true
	if _time < BreakIn.KNOCK_SECONDS:
		return true
	if _force_time < 0.0:
		_force_time = 0.0
		_npc.say_line(LineGrammar.finish(_npc.line_for(&"porta_sfondo", BreakIn.LINES[&"porta_sfondo"]), {}))
	_force_time += delta
	if _force_time < BreakIn.FORCE_SECONDS:
		return true
	var tool := BreakIn.tool_of(_npc.mind.agent)
	WorldState.locks.break_lock(_door.lock_id)
	Audio.play_at(&"scasso", at, 0.0, 30.0)
	WorldState.noise_made.emit(at, LockRules.FORCE_NOISE_RADIUS, &"forzare")
	WorldState.npc_event.emit(_npc.mind.npc_id, &"sfonda_porta", {"porta": _door.door_id, "con": tool.definition.id if tool != null else &"spallate"})
	_door.open(_npc)
	_npc.navigation.make_way()
	_door = null
	return true
