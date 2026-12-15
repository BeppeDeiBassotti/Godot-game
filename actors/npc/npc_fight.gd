class_name NpcFight
extends RefCounted
## Come mena un NPC che ti aggredisce (Hostility.Level.ATTACKING, deciso da Assault
## in sim/): tira fuori l'arma da corpo a corpo che ha addosso, se ne ha una e se
## Assault.draws_weapon() dice di sì (tu sei armato, o lui è una testa calda), ti
## viene addosso, prepara il colpo (si vede arrivare: è il momento di spostarsi) e
## colpisce se sei ancora a tiro. Finita la rissa la rimette via. Tolto da npc.gd come
## NpcApproach. Il colpo è lo stesso del giocatore (Character.strike, numeri in
## WeaponData); qui non si decide niente. Se vede arrivare il colpo dell'altro
## (Character.swing_coming) può alzare la guardia, con un attimo di ritardo e secondo
## il carattere e il fiato (BlockRules.npc_block_chance); senza fiato carica più piano.
## Le armi da fuoco in mano agli abitanti sono solo dell'appuntato (NpcGun); per gli altri
## TODO(dopo la 1.0): armi da fuoco in mano agli abitanti.
## Chi è venuto ad affrontarti per una cosa fatta a un altro (allarme di paese, scheda 26)
## mena a mani nude: mette via quello che ha in mano (AlarmRules.bare_handed).
## Nessuno mena chi è in cella, né chi l'appuntato sta interrogando (Justice.holds_back).

## Oltre questa distanza lascia perdere e torna alle sue cose (il grado scende col tempo).
const ENGAGE_DISTANCE := 20.0
## A mani nude da qui in poi è a tiro: si ferma e prepara il pugno.
const STRIKE_DISTANCE := 1.35
## Con un'arma si ferma un po' prima della sua portata.
const REACH_MARGIN := 0.35
## Sotto questa distanza corre.
const RUN_FROM := 3.0

var _npc: Npc
var _windup := -1.0  # secondi al colpo (−1 = non sta caricando)
var _raise_in := -1.0  # secondi prima di alzare la guardia (−1 = non la alza)
var _guard_left := 0.0
var _saw_swing := false  # ha già deciso per il colpo che sta arrivando
var _rng := RandomNumberGenerator.new()
## L'arma tirata fuori per la rissa (da rimettere via dopo), o null.
var _drawn: ItemInstance
## Cosa aveva in mano prima di tirarla fuori.
var _was_holding: ItemInstance


func _init(npc: Npc) -> void:
	_npc = npc
	_rng.randomize()


## Una passata: true se se ne sta occupando (inseguire o menare).
func update(delta: float, target: Character, dist: float) -> bool:
	if target == null or dist > ENGAGE_DISTANCE or target.is_knocked_out():
		_windup = -1.0
		_lower_guard()
		_put_away()
		return false
	if target.agent != null and Justice.holds_back(_npc.mind.npc_id, target.agent.id, WorldState.law, WorldState.policing.officer()):
		return _hold_back(delta, target)
	if target.agent != null and WorldState.alarm_watch.bare_handed(_npc.mind.npc_id, target.agent.id):
		_stow()
	else:
		_draw(target)
	var weapon := held_weapon()
	_npc.face(target.global_position, delta)
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			_strike(target, weapon)
		return true
	if _guard(delta, target, dist):
		return true
	var reach := weapon.reach - REACH_MARGIN if weapon != null else STRIKE_DISTANCE
	if dist > reach:
		_npc.move_input = _npc.steer_to(target.global_position)
		_npc.wants_sprint = dist > RUN_FROM
		return true
	if _npc.can_punch():
		_windup = CombatRules.PUNCH_WINDUP + (weapon.windup if weapon != null else 0.0)
		if _npc.stamina() < BlockRules.swing_cost(weapon):
			_windup *= BlockRules.TIRED_WINDUP
		_npc.announce_swing(_windup)
		if _npc.model != null:
			_npc.model.play_action(&"pugno")
	return true


## Si trattiene (Justice.holds_back): con l'appuntato che gli parla aspetta lì e lo
## guarda storto (true: se ne sta occupando); con l'altro in cella lascia perdere e torna
## alle sue cose (false). In tutti e due i casi glielo dice, una volta.
func _hold_back(delta: float, target: Character) -> bool:
	_windup = -1.0
	_lower_guard()
	if _npc.voice.can_speak():
		_npc.say_line(_npc.line_for(&"rissa_trattenuta", Justice.LINES[&"rissa_trattenuta"]))
		_npc.voice.hush(6.0)
	if WorldState.law.is_jailed(target.agent.id):
		_put_away()
		return false
	_npc.move_input = Vector3.ZERO
	_npc.face(target.global_position, delta)
	return true


## La guardia: se vede arrivare un colpo decide una volta se pararlo; la alza dopo un
## attimo e la tiene un po'. Mentre la tiene sta fermo e guarda l'altro (true).
func _guard(delta: float, target: Character, dist: float) -> bool:
	var coming := target.swing_coming()
	if coming < 0.0:
		_saw_swing = false
	elif not _saw_swing and dist <= _threat_reach(target):
		_saw_swing = true
		if _rng.randf() < BlockRules.npc_block_chance(_npc.mind.personality if _npc.mind != null else null, _npc.stamina()):
			var wait := _rng.randf_range(BlockRules.NPC_REACTION_MIN, BlockRules.NPC_REACTION_MAX)
			_raise_in = wait if wait < coming + 0.1 else -1.0
	if _raise_in >= 0.0:
		_raise_in -= delta
		if _raise_in < 0.0:
			_npc.set_blocking(true)
			_guard_left = BlockRules.NPC_GUARD_HOLD
			if _npc.is_blocking() and _npc.model != null:
				_npc.model.play_action(&"parare")
	if _npc.is_blocking():
		_guard_left -= delta
		if _guard_left <= 0.0:
			_lower_guard()
			return false
		_npc.move_input = Vector3.ZERO
		return true
	return false


func _lower_guard() -> void:
	_raise_in = -1.0
	if _npc.is_blocking():
		_npc.set_blocking(false)
	if _npc.model != null and _npc.model.is_playing_action() and _npc.model.anim.current_animation == &"parare":
		_npc.model.stop_action()


## Fin dove arriva il colpo dell'altro (con un po' di margine).
static func _threat_reach(target: Character) -> float:
	var item := target.equipped
	var w := WeaponData.for_item(item.item_id) if item != null else null
	return (w.reach if w != null and not w.is_firearm() else CombatRules.PUNCH_REACH) + 1.0


## L'arma da corpo a corpo che ha in mano adesso, o null (mani nude).
func held_weapon() -> WeaponData:
	var item := _npc.equipped
	if item == null:
		return null
	var w := WeaponData.for_item(item.item_id)
	return w if w != null and not w.is_firearm() and not w.is_thrown() else null


func _draw(target: Character) -> void:
	if _drawn != null or held_weapon() != null or _npc.agent == null:
		return
	if not Assault.draws_weapon(_npc.mind.personality, target.agent):
		return
	var item := CombatRules.fighting_weapon(_npc.agent.inventory)
	if item == null:
		return
	_was_holding = _npc.equipped
	if _npc.equip(item, AgentState.SLOT_MAIN):
		_drawn = item


## Mani libere per una scazzottata: quello che ha in mano lo rimette via (e lo riprende
## finita la rissa, come un'arma tirata fuori).
func _stow() -> void:
	if held_weapon() == null:
		return
	if _drawn == null:
		_was_holding = _npc.equipped
	_drawn = null
	_npc.equip(null, AgentState.SLOT_MAIN)


func _put_away() -> void:
	if _drawn == null and _was_holding == null:
		return
	if _npc.equipped == _drawn:
		_npc.equip(_was_holding if _was_holding != null and _npc.agent.inventory.items.has(_was_holding) else null, AgentState.SLOT_MAIN)
	_drawn = null
	_was_holding = null


func _strike(target: Character, weapon: WeaponData) -> void:
	var origin := _npc.head_position() - Vector3(0.0, 0.25, 0.0)
	var aim := target.global_position + Vector3(0.0, target.stand_height * 0.75, 0.0)
	_npc.strike(origin, aim - origin, weapon, target)
