class_name NpcGun
extends RefCounted
## L'appuntato e la sua pistola (scheda 17, O3), tolto da npc.gd come NpcLaw: qui non si
## decide niente, lo decide LawForce. Se vede qualcuno armato che è un pericolo (pistola
## in mano, o un'arma in mano dopo aver appena colpito o sparato): tira fuori la pistola,
## glielo grida, la punta; se è un pericolo vero, dopo l'avvertimento spara. Quando il
## pericolo finisce la rimette via. I colpi passano dalla porta unica take_hit e lo
## sparo da WorldState.report_shot (R6); WorldLaw.force_target li segna "in servizio".

## Ogni quanti secondi reali ricontrolla chi è un pericolo.
const CHECK_SECONDS := 0.4
## Da così vicino (metri) se ne accorge anche senza guardare (come NpcLaw).
const NOTICE_DISTANCE := 3.0
## Si avvicina fino a questa distanza (metri) da chi punta, poi resta fermo.
const STAND_OFF := 8.0
## Il punto che mira, sopra i piedi del bersaglio (metri): il petto.
const AIM_HEIGHT := 1.1

var _npc: Npc
var _target_id: StringName = &""
var _target: Node3D
var _level := LawForce.Level.NONE
var _threat := ArmedRules.Threat.NONE
var _check_left := 0.0
var _warned_for := -1.0
var _shot_left := 0.0
var _drawn: ItemInstance
var _before: ItemInstance


func _init(npc: Npc) -> void:
	_npc = npc


## Una passata: true se ha la pistola in mano per qualcuno (il resto aspetta).
func update(delta: float) -> bool:
	var mind := _npc.mind
	if WorldState.policing.officer() != mind.npc_id or mind.is_asleep() or WorldState.law.is_jailed(mind.npc_id):
		_stand_down(false)
		return false
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_scan()
	if _target == null or not is_instance_valid(_target):
		_stand_down(false)
		return false
	var gun := _draw()
	if gun == null:
		_stand_down(false)
		return false
	var weapon := WeaponData.for_item(gun.definition.id)
	var fs := gun.firearm_for(weapon) if weapon != null else null
	if fs == null:
		_stand_down(false)
		return false
	fs.tick(delta)
	WorldState.policing.force_target = _target_id
	var aim := _target.global_position + Vector3.UP * AIM_HEIGHT
	var to := _target.global_position - _npc.global_position
	to.y = 0.0
	var dist := to.length()
	if _warned_for < 0.0:
		_warned_for = 0.0
		_npc.say_line(LineGrammar.finish(_npc.line_for(&"legge_fermo_o_sparo", LawForce.LINES[&"legge_fermo_o_sparo"], _target_id), {}))
		_npc.voice.hush(3.0)
	else:
		_warned_for += delta
	if dist > STAND_OFF:
		_npc.move_input = _npc.steer_to(_target.global_position)
		_npc.wants_sprint = _level == LawForce.Level.SHOOT and dist > LawForce.MAX_RANGE
	_npc.face(aim, delta)
	_aim(dist <= STAND_OFF)
	_shot_left -= delta
	if _shot_left <= 0.0 and LawForce.may_fire(_level, _warned_for, dist, _threat) and _clear_line(aim):
		_shot_left = LawForce.SHOT_EVERY
		_shoot(gun, weapon, fs, aim, dist)
	return true


## Pistola puntata a braccia tese quando è fermo a distanza di tiro; in cammino la tiene giù.
func _aim(standing: bool) -> void:
	var model := _npc.model
	if model == null:
		return
	if not standing:
		if model.current_action() == &"mirare_arma":
			model.stop_action()
		return
	if not model.is_playing_action():
		model.play_action(&"mirare_arma")


## Il pericolo più grave che vede adesso (a pari livello il più vicino).
func _scan() -> void:
	var best: Node3D = null
	var best_id := &""
	var best_level := LawForce.Level.NONE
	var best_threat := ArmedRules.Threat.NONE
	var best_d := INF
	for id: StringName in _candidates():
		var body := _body_of(id)
		if body == null:
			continue
		var d := body.global_position.distance_to(_npc.global_position)
		if d > LawForce.MAX_RANGE * 1.5 or not _sees(id, body, d):
			continue
		var agent: AgentState = null
		if id == AgentState.PLAYER_ID:
			agent = WorldState.agents.get(id) as AgentState
		else:
			agent = (WorldState.minds[id] as NpcMind).agent
		var held := ArmedRules.carried(agent)
		var threat := ArmedRules.threat_of(held.definition) if held != null else ArmedRules.Threat.NONE
		var lvl := LawForce.level(threat, LawForce.hours_since_violence(_npc.mind, id, GameClock.time.total_hours, WorldState.alarms))
		if lvl == LawForce.Level.NONE:
			continue
		if lvl > best_level or (lvl == best_level and d < best_d):
			best = body
			best_id = id
			best_level = lvl
			best_threat = threat
			best_d = d
	if best == null:
		if _target_id != &"":
			_stand_down(_warned_for >= 0.0)  # ha posato l'arma, o se n'è andato
		return
	if best_id != _target_id:
		_warned_for = -1.0  # un altro: un altro avvertimento
	_target = best
	_target_id = best_id
	_level = best_level
	_threat = best_threat


## Chi può essere un pericolo: il giocatore e gli abitanti svegli in piedi, non lui.
func _candidates() -> Array[StringName]:
	var out: Array[StringName] = [AgentState.PLAYER_ID]
	for id: StringName in WorldState.minds:
		var m: NpcMind = WorldState.minds[id]
		if id != _npc.mind.npc_id and not m.is_asleep() and not m.is_knocked_out():
			out.append(id)
	return out


## Lo vede: il giocatore con la percezione (Awareness), un abitante a vista libera entro
## PerceptionRules.VIEW_DISTANCE; da vicino comunque.
func _sees(id: StringName, body: Node3D, d: float) -> bool:
	if d < NOTICE_DISTANCE:
		return true
	if id == AgentState.PLAYER_ID:
		var aw: Awareness = _npc.mind.awareness.get(id)
		return aw != null and aw.detected
	return d <= PerceptionRules.VIEW_DISTANCE and _clear_line(body.global_position + Vector3.UP * 1.5)


## Niente muri tra i suoi occhi e `point`.
func _clear_line(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_npc.head_position(), point)
	var exclude: Array[RID] = [_npc.get_rid()]
	if _target is CollisionObject3D:
		exclude.append((_target as CollisionObject3D).get_rid())
	query.exclude = exclude
	return _npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Un colpo verso `aim`, disperso secondo la distanza (LawForce.spread).
func _shoot(gun: ItemInstance, weapon: WeaponData, fs: FirearmState, aim: Vector3, dist: float) -> void:
	if fs.magazine <= 0:
		if fs.reserve <= 0:
			fs.add_ammo(weapon.magazine_size)  # in caserma i colpi non mancano
		fs.start_reload()
		return
	var origin := _npc.head_position() - Vector3.UP * 0.15
	var forward := (aim - origin).normalized()
	var basis := Basis.looking_at(forward, Vector3.UP)
	var dirs := fs.fire(WorldState.rng, LawForce.spread(dist) * _npc.agent.condition.wounds.aim_factor())
	if dirs.is_empty():
		return
	var scene := _npc.get_tree().current_scene
	if _npc.model != null:
		_npc.model.play_action(&"sparare")  # il rinculo: poi torna a mirare da solo
	for d in dirs:
		var dir := (basis * d).normalized()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * weapon.range_m)
		query.exclude = [_npc.get_rid()] as Array[RID]
		var hit := _npc.get_world_3d().direct_space_state.intersect_ray(query)
		var end := origin + dir * minf(weapon.range_m, 80.0)
		var on_player := false
		if not hit.is_empty():
			end = hit.position
			var target: Node = hit.collider
			on_player = target.is_in_group(&"player")
			if target.has_method(&"take_hit"):
				target.take_hit(weapon.damage, hit.position, dir, gun.definition.id, _npc.mind.npc_id)
				var blood: Variant = target.get(&"blood_fx")
				PixelFx.burst(scene, hit.position, -dir, blood if blood is StringName else &"sangue")
			else:
				PixelFx.burst(scene, hit.position, hit.normal, &"polvere")
		ShotFx.npc_fire(scene, origin, dir, end, gun.definition.id, on_player)
	WorldState.report_shot(_npc.mind.npc_id, origin, weapon.noise_radius, false)


## La pistola di servizio in mano (la tira fuori dalla tasca se serve); null se non ce l'ha.
func _draw() -> ItemInstance:
	var agent := _npc.agent
	if agent == null or agent.inventory == null:
		return null
	var main := agent.equipped_in(AgentState.SLOT_MAIN)
	if main != null and main == _drawn:
		return _drawn
	for item in agent.inventory.items:
		if item != null and item.definition != null and item.definition.id == LawForce.SERVICE_GUN:
			_before = main
			if _npc.equip(item):
				_drawn = item
				return item
	return null


## Il pericolo è finito: rimette via la pistola (e, se aveva avvertito, lo dice).
func _stand_down(say: bool) -> void:
	if _target_id != &"" or _drawn != null:
		WorldState.policing.force_target = &""
	if say and _target_id != &"":
		_npc.say_line(LineGrammar.finish(_npc.line_for(&"legge_arma_giu", LawForce.LINES[&"legge_arma_giu"], _target_id), {}))
		_npc.voice.hush(2.0)
	_target = null
	_target_id = &""
	_level = LawForce.Level.NONE
	_warned_for = -1.0
	if _npc.model != null and _npc.model.current_action() in [&"mirare_arma", &"sparare"]:
		_npc.model.stop_action()
	if _drawn != null:
		var agent := _npc.agent
		if agent != null and agent.equipped_in(AgentState.SLOT_MAIN) == _drawn:
			_npc.equip(_before if _before != null and agent.inventory.items.has(_before) else null)
		_drawn = null
		_before = null


## Il corpo di `id`: il giocatore o un abitante (null se non c'è).
func _body_of(id: StringName) -> Node3D:
	if id == AgentState.PLAYER_ID:
		return _npc.get_tree().get_first_node_in_group(&"player") as Node3D
	for n in _npc.get_tree().get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == id:
			return n as Node3D
	return null
