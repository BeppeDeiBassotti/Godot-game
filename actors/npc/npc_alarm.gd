class_name NpcAlarm
extends RefCounted
## Le gambe dell'allarme di paese (scheda 26; chi fa cosa lo decide AlarmRules, in sim/):
## chi si è preso la parte di avvertire l'autorità corre da lei e glielo dice; chi va a
## vedere cammina svelto fin dove è successo e guarda cosa trova. Come NpcReport: qui non
## si decide niente.

## Ogni quanti secondi reali ricontrolla dove deve andare.
const CHECK_SECONDS := 1.0
## Chi va a vedere si ferma a questa distanza dal punto, o appena vede il giocatore da
## meno di SPOT metri; rinuncia dopo PATIENCE secondi di strada.
const REACH := 5.0
const SPOT := 12.0
const PATIENCE := 90.0
## Secondi che resta lì a guardare (e a chiedere conto) dopo essere arrivato.
const STARE_SECONDS := 4.0

## Chi deve chiedere conto al giocatore gli va fin qui, e gli apre il discorso; lo lascia
## perdere se si allontana oltre ASK_LOSE metri o dopo ASK_PATIENCE secondi senza risposta.
const ASK_REACH := 2.6
const ASK_LOSE := 24.0
const ASK_PATIENCE := 25.0

var _npc: Npc
var _ask_left := 0.0
var _check_left := 0.0
var _target: StringName = &""
var _walking := 0.0
var _standoff := 0.0
var _stare := 0.0
var _stare_at := Vector3.ZERO


func _init(npc: Npc) -> void:
	_npc = npc


## Una passata: true se se ne occupa (il resto aspetta).
func update(delta: float) -> bool:
	if _stare > 0.0:
		_stare -= delta
		_npc.face(_stare_at, delta)
		return true
	var mind := _npc.mind
	if _ask_left > 0.0:
		return _ask(delta)
	var alarm: Alarm = WorldState.alarms.errand_of(mind.npc_id)
	if alarm == null or mind.is_asleep():
		_walking = 0.0
		return false
	match alarm.note_of(mind.npc_id).role:
		AlarmRules.Role.WARN:
			return _warn(delta)
		AlarmRules.Role.CHECK:
			return _check(delta, alarm)
		AlarmRules.Role.CONFRONT:
			return _confront(delta, alarm)
	return false


## Va ad affrontare chi è stato (per ora il giocatore), in proporzione: contro un'arma
## da fuoco si ferma a distanza e lo tiene d'occhio; altrimenti gli arriva vicino e poi
## ci pensano la rissa o il cacciarlo (il grado lo mette WorldAlarm.confront). L'autorità
## ha il suo corpo (NpcLaw, NpcGun); chi sta già menando o scappando non passa di qui.
func _confront(delta: float, alarm: Alarm) -> bool:
	var mind := _npc.mind
	if mind.npc_id == LawRules.authority(WorldState.minds) or alarm.culprit != AgentState.PLAYER_ID:
		return false
	var gap := _npc.global_position.distance_to(WorldState.player_position)
	var level := mind.hostility_toward(AgentState.PLAYER_ID)
	if level == Hostility.Level.FLEEING or (level == Hostility.Level.ATTACKING and gap <= NpcFight.ENGAGE_DISTANCE):
		return false
	if Terror.is_terrified(mind, GameClock.time.total_hours):
		return false  # gli è venuta meno la voglia
	_walking += delta
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	# da vicino non si può non vederlo, anche se non si è ancora girato (come WorldAlarm.arrive)
	var close: bool = gap <= WorldAlarm.CLOSE_METERS and WorldState.buildings.building_at(_npc.global_position + Vector3.UP) == WorldState.buildings.building_at(WorldState.player_position + Vector3.UP)
	var sees := close or (aw != null and aw.detected and gap <= WorldAlarm.SEE_METERS * 2.0)
	var goal := WorldState.player_position if sees else alarm.pos
	var mode: StringName = WorldState.alarm_watch.confront_mode(mind.npc_id)
	var stop := AlarmRules.STANDOFF_METERS if mode == AlarmRules.MODE_STANDOFF else AlarmRules.CLOSE_IN_METERS
	if sees and gap <= stop:
		_npc.face(WorldState.player_position, delta)
		if mode == AlarmRules.MODE_STANDOFF:
			_standoff += delta
			if _standoff < AlarmRules.STANDOFF_SECONDS:
				return true  # fermo a distanza: se mette via l'arma gli va addosso
		elif WorldState.alarm_watch.wants_question(mind.npc_id):
			_ask_left = ASK_PATIENCE
			return true  # l'autorità non c'è: prima lo interroga lui (AlarmTalk), poi decide
		_finish_confront(mode, WorldState.player_position)
		return true
	var to := goal - _npc.global_position
	to.y = 0.0
	if (not sees and to.length() <= REACH) or _walking >= PATIENCE:
		_finish_confront(&"", alarm.pos)
		return true
	_npc.move_input = _npc.steer_to(goal)
	_npc.wants_sprint = to.length() > 12.0
	return true


func _finish_confront(mode: StringName, at: Vector3) -> void:
	_walking = 0.0
	_standoff = 0.0
	WorldState.alarm_watch.confront(_npc.mind.npc_id, mode)
	if mode != AlarmRules.MODE_ATTACK:
		_look(at)


func _warn(delta: float) -> bool:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_target = WorldState.alarm_watch.warn_target(_npc.mind.npc_id)
	if _target == &"" or not WorldState.npc_positions.has(_target):
		return false  # l'autorità dorme o non c'è: ci riprova appena può
	var at: Vector3 = WorldState.npc_positions[_target]
	var to := at - _npc.global_position
	to.y = 0.0
	if to.length() > LawRules.TELL_DISTANCE or absf(at.y - _npc.global_position.y) > PerceptionRules.FLOOR_GAP:
		_npc.move_input = _npc.steer_to(at)
		_npc.wants_sprint = to.length() > 3.0
		return true
	_npc.face(at, delta)
	WorldState.alarm_watch.tell(_npc.mind.npc_id, _target)
	_look(at)
	return true


func _check(delta: float, alarm: Alarm) -> bool:
	_walking += delta
	var to := alarm.pos - _npc.global_position
	to.y = 0.0
	var aw: Awareness = _npc.mind.awareness.get(AgentState.PLAYER_ID)
	var player_near := aw != null and aw.detected and _npc.global_position.distance_to(WorldState.player_position) <= SPOT and WorldState.player_position.distance_to(alarm.pos) <= WorldAlarm.SEE_METERS * 2.0
	if (to.length() > REACH or _walled_off(alarm.pos)) and not player_near and _walking < PATIENCE:
		_npc.move_input = _npc.steer_to(alarm.pos)
		_npc.wants_sprint = to.length() > 25.0  # da lontano corre, poi si avvicina guardingo
		return true
	_walking = 0.0
	var verdict: StringName = WorldState.alarm_watch.arrive(_npc.mind.npc_id)
	_look(alarm.pos if verdict == &"niente" else WorldState.player_position)
	if verdict == &"teso" or verdict == &"calmo":
		_stare = 0.6  # un attimo, poi gli va incontro a chiedere
		_ask_left = ASK_PATIENCE
	return true


## Va dal giocatore a chiedergli conto: il discorso lo apre lui (AlarmTalk fa la domanda).
func _ask(delta: float) -> bool:
	var id := _npc.mind.npc_id
	if not WorldState.alarm_watch.asking(id):
		_ask_left = 0.0
		return false  # ha già risposto, o nel frattempo ha saputo chi è stato
	var player := _npc.get_tree().get_first_node_in_group(&"player") as Character
	if player == null:
		_ask_left = 0.0
		return false
	var to := player.global_position - _npc.global_position
	to.y = 0.0
	_ask_left -= delta
	if to.length() > ASK_LOSE or _ask_left <= 0.0:
		_ask_left = 0.0
		WorldState.alarm_watch.ran_off(id, to.length() > ASK_REACH * 2.0)
		_look(player.global_position)
		return true
	if to.length() > ASK_REACH:
		_npc.move_input = _npc.steer_to(player.global_position)
		_npc.wants_sprint = to.length() > 8.0
		return true
	_npc.face(player.global_position, delta)
	if player.has_method(&"controls_locked") and not player.call(&"controls_locked"):
		DialogueBox.open_for(_npc, player)
	return true


func _look(at: Vector3) -> void:
	_stare = STARE_SECONDS
	_stare_at = at
	_npc.navigation.reset()


## Il posto da vedere è dentro un edificio e lui è ancora fuori (o in un altro): a cinque
## metri ma di là dal muro non ha visto niente. Continua verso la porta, e se è chiusa a
## chiave bussa e, chi può, la sfonda (NpcBreakIn). Dalla prova "porta sfondata": chi
## arrivava davanti alla casa di Don Livio chiusa dava "niente" e se ne andava.
func _walled_off(pos: Vector3) -> bool:
	var there: StringName = WorldState.buildings.building_at(pos + Vector3.UP)
	return there != &"" and WorldState.buildings.building_at(_npc.global_position + Vector3.UP) != there
