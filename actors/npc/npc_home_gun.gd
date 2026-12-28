class_name NpcHomeGun
extends NpcShooter
## Chi tiene un'arma in casa (HomeGuns: Ernesto, Tóni, Don Livio): corre a prenderla dal
## suo mobile, si mette davanti alla porta di casa, la punta, avverte e, se serve, spara;
## passato il pericolo la rimette al suo posto. Perché e quando lo decidono HomeGuns e
## WorldHomeGuns; qui solo il corpo. Se nel mobile l'arma non c'è più lo dice, e torna a
## comportarsi come gli altri.

## A che distanza dal mobile ci arriva con le mani (metri), e il dislivello ammesso.
const REACH := 1.6
const REACH_UP := 1.3
## Dopo tanti secondi veri di strada lascia perdere (una porta chiusa, un intoppo).
const PATIENCE := 70.0
## Chi non ce l'ha fatta ad arrivare al mobile ci riprova dopo tante ore di gioco.
const RETRY_HOURS := 1.0
## Fin dove vede chi è un pericolo, e quanto vicino gli va (metri).
const SIGHT := 30.0
const STAND_OFF := 10.0
const NOTICE_DISTANCE := 3.0
## Quanto davanti alla porta si mette, e quando è arrivato.
const DOOR_STEP := 1.8
const GUARD_REACH := 1.2
## Ogni quanti secondi guarda se l'altro si allontana, e cerca il bersaglio.
const LOOK_EVERY := 0.4

var _walked := 0.0
var _look_in := 0.0
var _last_dist := -1.0
var _leaving := false
var _warned_for := -1.0
var _shot_left := 0.0
var _air_done := false
var _out := false
var _before: ItemInstance


## Una passata: true se se ne occupa (il resto aspetta).
func update(delta: float) -> bool:
	var mind := _npc.mind
	if not HomeGuns.owns(mind.npc_id):
		return false
	if mind.is_asleep() or WorldState.law.is_jailed(mind.npc_id):
		_lower()
		return false
	var now: float = GameClock.time.total_hours
	var why := HomeGuns.active(mind, now)
	var gun := HomeGuns.carried(_npc.agent, mind.npc_id)
	if why == HomeGuns.Motive.NONE:
		_lower()
		if gun == null:
			_walked = 0.0  # finita mentre correva al mobile: la prossima volta ricomincia da capo
			return false
		return _put_back(delta, gun, now)
	if gun == null:
		return _fetch(delta, now)
	return _defend(delta, why, gun)


## Ha l'arma in pugno per qualcuno (Npc.brushes_off: non è il momento di parlare).
func is_out() -> bool:
	return _out


func doing() -> String:
	return "arma in pugno" if _out else "corre a prendere l'arma"


func _fetch(delta: float, now: float) -> bool:
	var mind := _npc.mind
	var box := WorldState.home_guns.keeping_place(mind.npc_id)
	if box == null:
		HomeGuns.not_found(mind, now)
		return false
	if _walked <= 0.0:
		_say(&"arma_prende")
	if not _reached_box(delta, box):
		if _walked < PATIENCE:
			return true
		_walked = 0.0
		HomeGuns.not_found(mind, now)
		mind.reaction_watch["home_gun_missing"] = now + RETRY_HOURS
		return false
	_walked = 0.0
	var item := HomeGuns.find_in(box.inventory, mind.npc_id)
	if item == null or not Inventory.transfer(item, box.inventory, _npc.agent.inventory, mind.npc_id, now):
		HomeGuns.not_found(mind, now)
		_say(&"arma_sparita")
		WorldState.home_guns.note_missing(mind)
		return false
	WorldState.home_guns.note_taken(mind)
	_warned_for = -1.0
	_air_done = false
	return true


## La rimette nel mobile da cui l'ha presa.
func _put_back(delta: float, gun: ItemInstance, now: float) -> bool:
	var mind := _npc.mind
	var box := WorldState.home_guns.keeping_place(mind.npc_id)
	if box == null or HomeGuns.is_missing(mind, now):
		return false
	if not _reached_box(delta, box):
		if _walked < PATIENCE:
			return true
		_walked = 0.0
		mind.reaction_watch["home_gun_missing"] = now + RETRY_HOURS  # la tiene con sé, ci riprova
		return false
	_walked = 0.0
	if Inventory.transfer(gun, _npc.agent.inventory, box.inventory, mind.npc_id, now):
		HomeGuns.refill(gun)
		_say(&"arma_ripone")
		return true
	mind.reaction_watch["home_gun_missing"] = now + RETRY_HOURS
	return false


func _reached_box(delta: float, box: ItemContainer) -> bool:
	_walked += delta
	var to := box.global_position - _npc.global_position
	if Vector2(to.x, to.z).length() <= REACH and absf(to.y) <= REACH_UP:
		return true
	_npc.move_input = _npc.steer_to(box.global_position)
	_npc.wants_sprint = HomeGuns.active(_npc.mind, GameClock.time.total_hours) != HomeGuns.Motive.NONE
	return false


func _defend(delta: float, why: HomeGuns.Motive, gun: ItemInstance) -> bool:
	_raise(gun)
	var weapon := WeaponData.for_item(gun.definition.id)
	var fs := gun.firearm_for(weapon) if weapon != null else null
	if fs == null:
		return false
	fs.tick(delta)
	_shot_left -= delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_look(why)
	if _target == null or not is_instance_valid(_target):
		_aim(false)
		_go_guard(delta, why)
		return true
	var to := _target.global_position - _npc.global_position
	to.y = 0.0
	var dist := to.length()
	var aim := _target.global_position + Vector3.UP * AIM_HEIGHT
	_npc.face(aim, delta)
	if why == HomeGuns.Motive.BEAST and dist > STAND_OFF:
		_npc.move_input = _npc.steer_to(_target.global_position)  # per le bestie va incontro a chi è stato
		_aim(false)
	else:
		_aim(true)
	if _target.agent != null and Justice.holds_back(_npc.mind.npc_id, _target.agent.id, WorldState.law, WorldState.policing.officer()):
		_warned_for = -1.0  # l'appuntato gli sta parlando: lo tiene sotto tiro e basta, poi riavverte
		return true
	if _warned_for < 0.0:
		_warned_for = 0.0
		_say(&"arma_zombie" if why == HomeGuns.Motive.ZOMBIE else &"arma_avverte")
	else:
		_warned_for += delta
	if _shot_left > 0.0 or not _clear_line(aim):
		return true
	if HomeGuns.first_in_air(_npc.mind.npc_id, why) and not _air_done and _warned_for >= HomeGuns.RUSH_SECONDS:
		if _shoot(gun, weapon, fs, _npc.head_position() + Vector3.UP * 8.0 - _npc.global_basis.z * 2.0, 0.0):
			_air_done = true
			_warned_for = 0.0  # adesso sta all'altro andarsene
			_shot_left = HomeGuns.SHOT_EVERY
		return true
	if HomeGuns.may_fire(why, _warned_for, dist, _leaving):
		if _shoot(gun, weapon, fs, aim, HomeGuns.spread(_npc.mind.npc_id, dist)):
			_shot_left = HomeGuns.SHOT_EVERY
	return true


## Chi è il pericolo adesso: lo zombie più vicino, o il giocatore se lo vede.
func _look(why: HomeGuns.Motive) -> void:
	_target = null
	var best := SIGHT
	if why == HomeGuns.Motive.ZOMBIE:
		for z in _npc.get_tree().get_nodes_in_group(&"zombie"):
			var body := z as Character
			var d := body.global_position.distance_to(_npc.global_position) if body != null and not body.is_dead() else INF
			if d < best:
				best = d
				_target = body
	else:
		var player := _npc.get_tree().get_first_node_in_group(&"player") as Character
		if player != null and not player.is_knocked_out() and not WorldState.law.is_jailed(AgentState.PLAYER_ID):
			var d := player.global_position.distance_to(_npc.global_position)
			var aw: Awareness = _npc.mind.awareness.get(AgentState.PLAYER_ID)
			if d < best and (d < NOTICE_DISTANCE or (aw != null and aw.detected)):
				best = d
				_target = player
	if _target != null and best > NOTICE_DISTANCE and not _clear_line(_target.global_position + Vector3.UP * AIM_HEIGHT):
		_target = null
	if _target == null:
		_last_dist = -1.0
		_leaving = false
		return
	_leaving = _last_dist >= 0.0 and (best - _last_dist) / LOOK_EVERY >= HomeGuns.LEAVING_SPEED
	_last_dist = best


## Nessuno in vista: chi difende un segreto o ha un intruso in casa lo cerca dov'è, gli
## altri si mettono davanti alla porta di casa.
func _go_guard(delta: float, why: HomeGuns.Motive) -> void:
	var at := WorldState.home_guns.guard_point(_npc.mind)
	if why in [HomeGuns.Motive.SECRET, HomeGuns.Motive.INTRUDER] and _npc.global_position.distance_to(WorldState.player_position) <= SIGHT:
		at = WorldState.player_position
	var to := at - _npc.global_position
	if Vector2(to.x, to.z).length() > GUARD_REACH or absf(to.y) > REACH_UP:
		_npc.move_input = _npc.steer_to(at)
		_npc.wants_sprint = true
	else:
		_npc.face(_npc.global_position + _outward(at), delta)


## Dà le spalle alla casa.
func _outward(at: Vector3) -> Vector3:
	var out := at - WorldState.place_position(_npc.mind.home_place, at - Vector3.FORWARD)
	out.y = 0.0
	return out.normalized() if out.length() > 0.1 else -_npc.global_basis.z


func _raise(gun: ItemInstance) -> void:
	_out = true
	var main := _npc.agent.equipped_in(AgentState.SLOT_MAIN)
	if main == gun:
		return
	_before = main
	_npc.equip(gun)


func _lower() -> void:
	if not _out:
		return
	_out = false
	_target = null
	_warned_for = -1.0
	_last_dist = -1.0
	_walked = 0.0
	if _npc.model != null and _npc.model.current_action() in [&"mirare_arma", &"sparare"]:
		_npc.model.stop_action()
	var held := _npc.agent.equipped_in(AgentState.SLOT_MAIN)
	if held != null and held == HomeGuns.carried(_npc.agent, _npc.mind.npc_id):
		_npc.equip(_before if _before != null and _npc.agent.inventory.items.has(_before) else null)
	_before = null


func _say(situation: StringName) -> void:
	_npc.say_line(LineGrammar.finish(_npc.line_for(situation, HomeGuns.LINES[situation], AgentState.PLAYER_ID), {}))
	_npc.voice.hush(3.0)
