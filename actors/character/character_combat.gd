class_name CharacterCombat
extends RefCounted
## I colpi dati e presi da un Character (giocatore e NPC, stesse regole). Tolto da
## character.gd per tenerlo leggibile: il corpo espone punch() e take_hit().
## Qui c'è solo la geometria (raggi, punto d'impatto, spinta, animazioni); i numeri
## stanno in CombatRules, la salute in AgentCondition e le conseguenze sociali
## passano da WorldState.report_hit() (R6).

var _body: Character
var _left := 0.0  # secondi prima del prossimo pugno


func _init(body: Character) -> void:
	_body = body


func tick(delta: float) -> void:
	_left = maxf(0.0, _left - delta)


func can_punch() -> bool:
	return _left <= 0.0 and not is_knocked_out() and not _body.seated


## Un pugno da `origin` verso `dir` (spazio del mondo): colpisce il primo corpo entro
## la portata. Restituisce chi ha colpito (null = a vuoto o non era il momento).
## `only`: se c'è, colpisce solo lui (un NPC non pesta per sbaglio chi passa).
func punch(origin: Vector3, dir: Vector3, only: Node = null) -> Node:
	return strike(origin, dir, null, only)


## Un colpo con l'arma da corpo a corpo `weapon` (null = pugno): stessa geometria del
## pugno, con la portata, la cadenza e il danno dell'arma (WeaponData). Lo usano gli
## NPC (NpcFight); il giocatore ha i suoi fendenti larghi in HandsWeapons.
func strike(origin: Vector3, dir: Vector3, weapon: WeaponData, only: Node = null) -> Node:
	if not can_punch():
		return null
	var armed := weapon != null and not weapon.is_firearm() and not weapon.is_thrown()
	_left = weapon.fire_interval if armed else CombatRules.PUNCH_INTERVAL
	_body.play_sound(&"fendente")  # l'animazione la sceglie chi tira (mani in prima persona, NpcFight)
	if not _body.is_inside_tree():
		return null
	var reach := weapon.reach if armed else CombatRules.PUNCH_REACH
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir.normalized() * reach)
	query.exclude = [_body.get_rid()]
	var hit := _body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var target: Node = hit.collider
	if only != null and target != only:
		return null
	if target.has_method(&"take_hit"):
		if armed:
			target.take_hit(weapon.damage, hit.position, dir.normalized(), weapon.item_id, _body.character_id)
		else:
			# il danno base serve solo a chi non usa la tabella dei pugni (gli animali)
			target.take_hit(CombatRules.FIST_DAMAGE[CombatRules.Zone.TORSO], hit.position, dir.normalized(), CombatRules.FIST, _body.character_id)
	return target


## Incassa un colpo: zona dal punto d'impatto, danno, spinta, animazione, poi la
## porta unica WorldState.report_hit(). `damage` è il danno base dell'arma
## (ignorato per i pugni, che usano la tabella di CombatRules).
func take_hit(damage: float, point: Vector3, dir: Vector3, item_id: StringName, attacker_id: StringName) -> void:
	if _body.agent == null:
		return
	var now := _body.game_hour()
	var cond := _body.agent.condition
	if cond.is_dead():
		return
	var feet := _body.global_position.y
	var zone := CombatRules.zone_at(point.y - feet, _body.stand_height)
	var weapon := WeaponData.for_item(item_id) if item_id != CombatRules.FIST else null
	# un'esplosione (razzo, granata) prende tutto il corpo: niente zone
	var blast := weapon != null and weapon.explodes()
	var amount := CombatRules.blast_damage(damage) if blast else CombatRules.damage_for(item_id, zone, damage, weapon.head_factor if weapon != null else -1.0)
	amount *= CombatRules.resist_factor(weapon, _body.resistance)
	var is_player := _body.character_id == AgentState.PLAYER_ID
	# lame, armi da fuoco ed esplosioni possono uccidere; il giocatore non resta
	# moribondo: muore subito e si risveglia malconcio (ui/condition_overlay.gd)
	var lethal := CombatRules.is_lethal(weapon)
	var outright := lethal and (is_player or _body.dies_at_once or CombatRules.kills_outright(weapon, zone))
	var outcome := cond.take_damage(amount, now, attacker_id, CombatRules.knockout_hours(is_player), lethal, outright)
	if outcome == CombatRules.Outcome.NONE:
		return
	var down := outcome != CombatRules.Outcome.HURT
	var push := Vector3(dir.x, 0.0, dir.z).normalized() * CombatRules.knockback(zone)
	_body.velocity += push
	if _body.model != null and not down:
		_body.model.play_action(&"colpito")
	if item_id == CombatRules.FIST:
		_body.play_sound(&"colpo")  # i colpi con le armi li suona già l'audio delle mani
	if _body.is_inside_tree():
		var gun := weapon != null and (weapon.is_firearm() or weapon.explodes())
		WorldState.report_hit(attacker_id, _body.character_id, outcome, gun, WorldState.place_at(_body.global_position, 6.0))
	_body.got_hit.emit(attacker_id, amount, down)


## A terra (svenuto, moribondo o morto): non si muove (l'animazione la sceglie chi muove il corpo).
func is_knocked_out() -> bool:
	return _body.agent != null and _body.agent.condition.is_knocked_out(_body.game_hour())
