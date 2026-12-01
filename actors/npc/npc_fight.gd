class_name NpcFight
extends RefCounted
## Come mena un NPC che ti aggredisce (Hostility.Level.ATTACKING, deciso da Assault
## in sim/): tira fuori l'arma da corpo a corpo che ha addosso, se ne ha una e se
## Assault.draws_weapon() dice di sì (tu sei armato, o lui è una testa calda), ti
## viene addosso, prepara il colpo (si vede arrivare: è il momento di spostarsi) e
## colpisce se sei ancora a tiro. Finita la rissa la rimette via. Tolto da npc.gd come
## NpcApproach. Il colpo è lo stesso del giocatore (Character.strike, numeri in
## WeaponData); qui non si decide niente.
## TODO(milestone 4): armi da fuoco in mano agli NPC (oggi nessuno ne ha).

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
## L'arma tirata fuori per la rissa (da rimettere via dopo), o null.
var _drawn: ItemInstance
## Cosa aveva in mano prima di tirarla fuori.
var _was_holding: ItemInstance


func _init(npc: Npc) -> void:
	_npc = npc


## Una passata: true se se ne sta occupando (inseguire o menare).
func update(delta: float, target: Character, dist: float) -> bool:
	if target == null or dist > ENGAGE_DISTANCE or target.is_knocked_out():
		_windup = -1.0
		_put_away()
		return false
	_draw(target)
	var weapon := held_weapon()
	_npc.face(target.global_position, delta)
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			_strike(target, weapon)
		return true
	var reach := weapon.reach - REACH_MARGIN if weapon != null else STRIKE_DISTANCE
	if dist > reach:
		_npc.move_input = _npc.steer_to(target.global_position)
		_npc.wants_sprint = dist > RUN_FROM
		return true
	if _npc.can_punch():
		_windup = CombatRules.PUNCH_WINDUP + (weapon.windup if weapon != null else 0.0)
		if _npc.model != null:
			_npc.model.play_action(&"pugno")
	return true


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


func _put_away() -> void:
	if _drawn == null:
		return
	if _npc.equipped == _drawn:
		_npc.equip(_was_holding if _was_holding != null and _npc.agent.inventory.items.has(_was_holding) else null, AgentState.SLOT_MAIN)
	_drawn = null
	_was_holding = null


func _strike(target: Character, weapon: WeaponData) -> void:
	var origin := _npc.head_position() - Vector3(0.0, 0.25, 0.0)
	var aim := target.global_position + Vector3(0.0, target.stand_height * 0.75, 0.0)
	_npc.strike(origin, aim - origin, weapon, target)
