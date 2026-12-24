class_name CharacterCombat
extends RefCounted
## I colpi dati e presi da un Character (giocatore e NPC, stesse regole). Tolto da
## character.gd per tenerlo leggibile: il corpo espone punch() e take_hit().
## Qui c'è solo la geometria (raggi, punto d'impatto, spinta, animazioni); i numeri
## stanno in CombatRules, la salute in AgentCondition e le conseguenze sociali
## passano da WorldState.report_hit() (R6).

## Entro questi metri chi è lì si volta quando uno finisce a terra (Reflex, stimolo `a_terra`).
const FALL_SEEN_METERS := 12.0
## Un fendente è "caricato" (tenuto premuto, BlockRules.charged_damage) da questo
## multiplo del danno base: alla testa fa svenire, un colpo normale stordisce soltanto.
const CHARGED_FROM := 1.4
## Ore di gioco a terra svenuti dopo un colpo caricato alla testa (1 ora = 150 s reali).
const HEAD_KNOCKOUT_HOURS := 0.4
## Secondi da stordito (scoperto, barcolla) dopo un colpo normale alla testa.
const HEAD_DAZE_SECONDS := 0.9
## Spinta (m/s) data al pezzo colpito quando il morto diventa fantoccio.
const DEATH_KICK_HEAD := 3.5
const DEATH_KICK_BODY := 1.2
const DEATH_KICK_BLAST := 6.0
## Un'esplosione ferisce il busto e le gambe: quota del danno su ognuna.
const BLAST_TORSO := 0.5
const BLAST_LEGS := 0.3

var _body: Character
var _left := 0.0  # secondi prima del prossimo pugno
## Guardia alzata (BlockRules): il giocatore col tasto destro, un NPC che vede arrivare il colpo.
var blocking := false
## Secondi al colpo che sta caricando (−1 = niente): lo guarda chi deve parare.
var swing_coming := -1.0
var _clock := 0.0      # secondi reali, per la parata a tempo
var _raised_at := 0.0
var _staggered := 0.0  # secondi scoperto dopo una parata a tempo dell'altro
var _winded := false


func _init(body: Character) -> void:
	_body = body


func tick(delta: float) -> void:
	_clock += delta
	_left = maxf(0.0, _left - delta)
	_staggered = maxf(0.0, _staggered - delta)
	swing_coming = maxf(-1.0, swing_coming - delta) if swing_coming >= 0.0 else -1.0
	if blocking and is_knocked_out():
		blocking = false


func can_punch() -> bool:
	return _left <= 0.0 and _staggered <= 0.0 and not is_knocked_out() and not _body.seated and _has_arm()


## Ha almeno un braccio che funziona (Survival, Wounds.arm_out)?
func _has_arm() -> bool:
	return _body.agent == null or _body.agent.condition.wounds.working_arms() > 0


# --- guardia e fiato ---------------------------------------------------------------------------
## Alza o abbassa la guardia. La parata a tempo conta da quando si alza.
func set_blocking(on: bool) -> void:
	if on and (is_knocked_out() or _body.seated or _staggered > 0.0 or not _has_arm()):
		on = false
	if on and not blocking:
		_raised_at = _clock
	blocking = on


## Resta scoperto per `seconds`: niente colpi e niente guardia (parata a tempo subita).
func stagger(seconds: float) -> void:
	_staggered = maxf(_staggered, seconds)
	blocking = false
	swing_coming = -1.0
	if _body.model != null:
		_body.model.play_action(&"colpito")


func is_staggered() -> bool:
	return _staggered > 0.0


## Dice che sta caricando un colpo che arriva tra `seconds` (chi guarda può parare).
func announce_swing(seconds: float) -> void:
	swing_coming = maxf(seconds, 0.0)


## Spende il fiato di un fendente con `weapon` (null = pugno), caricato di `charge`
## (0..1): false = era già senza fiato (il colpo parte più piano, BlockRules.TIRED_WINDUP).
func spend_swing(weapon: WeaponData, charge := 0.0) -> bool:
	return _spend(BlockRules.charged_cost(weapon, charge))


func stamina() -> float:
	return BlockRules.STAMINA_MAX if _body.agent == null or _body.tireless else _body.agent.condition.stamina


## Può correre? Senza fiato no, finché non riprende un po' (BlockRules.winded_after).
func may_sprint() -> bool:
	return not blocking and not _winded


## Il fiato di questo passo: correndo cala, fermo o camminando torna.
func breathe(delta: float, sprinting: bool) -> void:
	if _body.agent == null or _body.tireless:
		return
	var cond := _body.agent.condition
	cond.breathe(delta, sprinting)
	_winded = BlockRules.winded_after(cond.stamina, _winded)


func _spend(amount: float) -> bool:
	if _body.agent == null or _body.tireless:
		return true
	var enough := _body.agent.condition.spend_stamina(amount)
	_winded = BlockRules.winded_after(_body.agent.condition.stamina, _winded)
	return enough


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
	swing_coming = -1.0
	_spend(BlockRules.swing_cost(weapon if armed else null))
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
	var weapon := WeaponData.for_item(item_id) if item_id != CombatRules.FIST else null
	# la parte colpita (Wounds): altezza dai piedi e quanto è di lato rispetto all'asse
	var local := _body.global_basis.inverse() * (point - _body.global_position)
	var height := (point.y - feet) / maxf(_body.stand_height, 0.1)
	var part := Wounds.part_at(height, local.x)
	var zone := Wounds.zone_of(part)
	# un'esplosione (razzo, granata) prende tutto il corpo: niente zone
	var blast := weapon != null and weapon.explodes()
	var charged := weapon != null and not weapon.is_firearm() and not blast and damage >= weapon.damage * CHARGED_FROM
	var amount := CombatRules.blast_damage(damage) if blast else CombatRules.damage_for(item_id, zone, damage, weapon.head_factor if weapon != null else -1.0)
	if cond.harsh:
		amount = SurvivalRules.damage_for(weapon, part, amount, SurvivalRules.is_vital(height, local.x))
	elif _body.character_id == AgentState.PLAYER_ID and weapon != null and weapon.is_firearm() and not blast:
		amount *= SurvivalRules.HIGHLANDER_GUN_FACTOR
	amount *= CombatRules.resist_factor(weapon, _body.resistance)
	var guard := _guard(weapon, dir, amount, attacker_id)
	if guard <= 0.0:
		return  # parato a tempo: niente danno, e chi colpiva resta scoperto
	amount *= guard
	var was_down := cond.is_knocked_out(now)  # già a terra: niente reazione, niente caduta
	var is_player := _body.character_id == AgentState.PLAYER_ID
	# lame, armi da fuoco ed esplosioni possono uccidere; il giocatore non resta
	# moribondo: muore subito e si risveglia malconcio (ui/condition_overlay.gd)
	var lethal := CombatRules.is_lethal(weapon)
	var outright := lethal and (is_player or _body.dies_at_once or CombatRules.kills_outright(weapon, zone))
	var outcome := CombatRules.Outcome.HURT
	if not _body.unharmable:
		outcome = cond.take_damage(amount, now, attacker_id, CombatRules.knockout_hours(is_player), lethal, outright)
	if outcome == CombatRules.Outcome.NONE:
		return
	if not _body.unharmable:
		outcome = _wound(part, amount, weapon, blast, charged, outcome, now, attacker_id)
	var down := outcome != CombatRules.Outcome.HURT
	var push := Vector3(dir.x, 0.0, dir.z).normalized() * CombatRules.knockback(zone)
	_body.velocity += push
	if not was_down:
		_react(outcome, &"busto" if blast else part, dir, blast)
	if item_id == CombatRules.FIST:
		_body.play_sound(&"colpo")  # i colpi con le armi li suona già l'audio delle mani
	if _body.is_inside_tree():
		var gun := weapon != null and (weapon.is_firearm() or weapon.explodes())
		WorldState.report_hit(attacker_id, _body.character_id, outcome, gun, WorldState.place_at(_body.global_position, 6.0))
	_body.last_hit_dir = dir
	if down and _body.is_inside_tree():
		WorldState.noise_made.emit(_body.global_position, FALL_SEEN_METERS, &"a_terra")  # chi è lì si volta (Reflex)
	_body.got_hit.emit(attacker_id, amount, down)


## Il corpo reagisce dove è stato colpito: la parte scatta (colpito_<parte>), chi va a
## terra crolla (crollare), chi muore fa un attimo di morte (morte_testa, morte_busto,
## morte_gamba_<lato>) e poi diventa un fantoccio con la spinta nel punto colpito.
func _react(outcome: CombatRules.Outcome, part: StringName, dir: Vector3, blast: bool) -> void:
	if _body.model == null:
		return
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	match outcome:
		CombatRules.Outcome.HURT:
			var anim := StringName("colpito_" + String(part))
			_body.model.play_action(anim if _body.model.anim.has_animation(anim) else &"colpito")
		CombatRules.Outcome.DEAD:
			if blast:
				_body.begin_death(&"", &"Spine", flat * DEATH_KICK_BLAST + Vector3.UP * 2.0)
			elif part == Wounds.HEAD:
				_body.begin_death(&"morte_testa", &"Head", flat * DEATH_KICK_HEAD + Vector3.UP * 0.5)
			elif part == Wounds.LEG_L or part == Wounds.LEG_R:
				_body.begin_death(StringName("morte_" + String(part)), &"Hips", flat * DEATH_KICK_BODY)
			else:
				_body.begin_death(&"morte_busto", &"Spine", flat * DEATH_KICK_BODY)
		_:
			_body.model.play_action(&"crollare")  # moribondo o svenuto: le ginocchia cedono


## Le ferite del colpo (Wounds) e cosa fanno subito: la testa stordisce o fa svenire
## (solo un colpo caricato), un braccio ferito molla la presa. Restituisce l'esito,
## che diventa KNOCKED_OUT se il colpo alla testa l'ha mandato a terra.
func _wound(part: StringName, amount: float, weapon: WeaponData, blast: bool, charged: bool,
		outcome: CombatRules.Outcome, now: float, attacker_id: StringName) -> CombatRules.Outcome:
	var cond := _body.agent.condition
	var kind := Wounds.kind_of(weapon)
	if blast:
		cond.wounds.hit(Wounds.TORSO, amount * BLAST_TORSO, kind, attacker_id)
		cond.wounds.hit(Wounds.LEG_L, amount * BLAST_LEGS, kind, attacker_id)
		cond.wounds.hit(Wounds.LEG_R, amount * BLAST_LEGS, kind, attacker_id)
		return outcome
	var arm_was_out := cond.wounds.arm_out(part)
	cond.wounds.hit(part, amount, kind, attacker_id)
	if outcome != CombatRules.Outcome.HURT:
		return outcome
	if part == Wounds.HEAD and weapon != null and not weapon.is_firearm():
		if charged and cond.knock_out(now, HEAD_KNOCKOUT_HOURS if _body.character_id != AgentState.PLAYER_ID else CombatRules.PLAYER_KNOCKOUT_HOURS, attacker_id):
			return CombatRules.Outcome.KNOCKED_OUT
		stagger(HEAD_DAZE_SECONDS)
	var hand := cond.wounds.drops_from(part)
	if cond.harsh:
		if hand != &"" and not arm_was_out and _body.is_inside_tree():
			_body.lose_grip.call_deferred(hand)  # quel braccio non si usa più
		return outcome
	if hand != &"" and _body.is_inside_tree():
		var held: ItemInstance = _body.agent.equipped_in(hand)
		if held != null:
			_body.call_deferred(&"drop", held)  # il braccio non tiene più: cade a terra
	return outcome


## La guardia davanti a un colpo: quanto danno passa (0..1). Misura l'angolo tra dove
## guarda e da dove arriva il colpo; il resto lo decide BlockRules.result().
func _guard(weapon: WeaponData, dir: Vector3, amount: float, attacker_id: StringName) -> float:
	if not blocking or not BlockRules.blockable(weapon):
		return 1.0
	var forward := -_body.global_basis.z
	var from := -dir
	forward.y = 0.0
	from.y = 0.0
	if forward.length() < 0.01 or from.length() < 0.01:
		return 1.0
	var angle := rad_to_deg(forward.normalized().angle_to(from.normalized()))
	var r := BlockRules.result(held_melee(), weapon, angle, _clock - _raised_at, stamina(), amount)
	var factor: float = r["factor"]
	if factor >= 1.0:
		return 1.0
	_spend(float(r["cost"]))
	var perfect: bool = r["perfect"]
	if bool(r["broken"]):
		blocking = false  # senza fiato la guardia salta
	_body.play_sound(&"parata_perfetta" if perfect else &"parata")
	if _body.is_inside_tree():
		var chest := _body.global_position + Vector3.UP * _body.stand_height * 0.7 + forward.normalized() * 0.45
		PixelFx.burst(_body.get_tree().current_scene, chest, forward.normalized() + Vector3.UP * 0.3, &"scintille")
		if perfect:
			var attacker := _find(attacker_id)
			if attacker != null:
				attacker.stagger(BlockRules.STAGGER_SECONDS)
	_body.blocked.emit(perfect, attacker_id)
	return factor


## L'arma da corpo a corpo in mano (para secondo WeaponData.block), o null.
func held_melee() -> WeaponData:
	var item := _body.equipped
	var w := WeaponData.for_item(item.item_id) if item != null else null
	return w if w != null and not w.is_firearm() and not w.is_thrown() else null


func _find(id: StringName) -> Character:
	if id == &"":
		return null
	for n in _body.get_tree().get_nodes_in_group(&"character"):
		if n is Character and (n as Character).character_id == id:
			return n
	return null


## A terra (svenuto, moribondo o morto): non si muove (l'animazione la sceglie chi muove il corpo).
func is_knocked_out() -> bool:
	return _body.agent != null and _body.agent.condition.is_knocked_out(_body.game_hour())
