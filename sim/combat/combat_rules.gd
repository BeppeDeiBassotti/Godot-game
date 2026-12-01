class_name CombatRules
extends RefCounted
## Regole pure dei colpi (scheda 2, primo passo): dove arriva un colpo, quanto fa
## male e quando si finisce a terra. Il corpo (Character.take_hit) fa solo la
## geometria e passa qui i numeri; lo stato (salute, a terra) sta in AgentCondition.
##
## A salute zero pugni, bastoni e attrezzi lasciano a terra svenuti: ci si rialza
## dopo un po' con poca salute, ricordando chi è stato. Lame, armi da fuoco ed
## esplosioni lasciano **moribondi**: senza soccorso entro DYING_HOURS si muore per
## sempre; un'arma da fuoco alla testa uccide subito, e chi è a terra si può finire
## (morte permanente con soccorso, decisa dall'utente: scheda 2, C4).

enum Zone { HEAD, TORSO, LIMB }
## Com'è finito un colpo (AgentCondition.take_damage).
enum Outcome { NONE, HURT, KNOCKED_OUT, DYING, DEAD }

## Id dell'"arma" mani nude (item_id dei colpi a pugni).
const FIST := &"pugno"
## Danno di un pugno per zona.
const FIST_DAMAGE := {Zone.HEAD: 14.0, Zone.TORSO: 9.0, Zone.LIMB: 6.0}
## Moltiplicatore del danno delle armi per zona.
const ZONE_FACTOR := {Zone.HEAD: 2.0, Zone.TORSO: 1.0, Zone.LIMB: 0.6}
## Sopra questa frazione dell'altezza è testa, sotto questa è gambe.
const HEAD_FROM := 0.82
const LEGS_BELOW := 0.45
## Portata di un pugno (m) e secondi tra due pugni.
const PUNCH_REACH := 1.7
const PUNCH_INTERVAL := 0.55
## Preparazione del pugno di un NPC (secondi): si vede arrivare.
const PUNCH_WINDUP := 0.35
## Spinta data a chi viene colpito (m/s) e in più se è un colpo alla testa.
const KNOCKBACK := 2.5
const HEAD_KNOCKBACK := 1.5
## Ore di gioco a terra dopo aver perso i sensi (NPC) e per il giocatore, che
## non deve guardare lo schermo nero per minuti (1 ora = 150 s reali).
const KNOCKOUT_HOURS := 1.0
const PLAYER_KNOCKOUT_HOURS := 0.08
## Salute con cui ci si rialza.
const WAKE_HEALTH := 15.0
## Ore di gioco che un moribondo resiste senza soccorso (3 ore = 7 minuti e mezzo reali).
const DYING_HOURS := 3.0
## Ore a terra dopo il soccorso, prima di rialzarsi.
const RESCUED_REST_HOURS := 2.0
## Secondi reali per soccorrere qualcuno (tamponare, girarlo, farlo respirare).
const RESCUE_SECONDS := 4.0
## Cause di morte dei colpi (AgentCondition.cause_of_death).
const CAUSE_KILLED := &"ucciso"
const CAUSE_WOUNDS := &"ferite"


## La zona colpita dall'altezza del punto d'impatto sopra i piedi.
static func zone_at(height_above_feet: float, body_height: float) -> Zone:
	var k := height_above_feet / maxf(body_height, 0.1)
	if k >= HEAD_FROM:
		return Zone.HEAD
	if k < LEGS_BELOW:
		return Zone.LIMB
	return Zone.TORSO


## Il danno di un colpo: un pugno (`item_id` = FIST) dalla tabella, il resto (armi,
## cariche degli animali) il suo danno base per la zona. `head_factor` è quello
## dell'arma (WeaponData.head_factor): un cecchino alla testa fa più di un bastone.
static func damage_for(item_id: StringName, zone: Zone, base_damage: float, head_factor := -1.0) -> float:
	if item_id == FIST:
		return FIST_DAMAGE[zone]
	if zone == Zone.HEAD and head_factor > 0.0:
		return base_damage * head_factor
	return base_damage * float(ZONE_FACTOR[zone])


## Un colpo di quest'arma può uccidere (lama, arma da fuoco, esplosione): a salute
## zero lascia moribondi invece che svenuti. Pugni, bastoni e attrezzi no.
static func is_lethal(weapon: WeaponData) -> bool:
	return weapon != null and (weapon.is_firearm() or weapon.explodes() or weapon.edged)


## Sotto questo danno un attrezzo non si tira fuori per una rissa (rastrello, secchio).
const FIGHT_TOOL_DAMAGE := 15.0
## Chi ha un'arma addosso ha più fegato in una rissa (Assault.courage).
const ARMED_COURAGE := 15.0


## La miglior arma da corpo a corpo che `inventory` ha addosso (la più dannosa), o
## null. Un attrezzo conta solo se fa abbastanza male (forcone sì, secchio no).
static func fighting_weapon(inventory: Inventory) -> ItemInstance:
	var best: ItemInstance = null
	var best_damage := 0.0
	if inventory == null:
		return null
	for item: ItemInstance in inventory.items:
		var w := WeaponData.for_item(item.item_id)
		if w == null or w.is_firearm() or w.is_thrown() or item.definition == null:
			continue
		if ArmedRules.threat_of(item.definition) == ArmedRules.Threat.TOOL and w.damage < FIGHT_TOOL_DAMAGE:
			continue
		if w.damage > best_damage:
			best_damage = w.damage
			best = item
	return best


## Un'arma da fuoco alla testa uccide sul colpo (se toglie tutta la salute).
static func kills_outright(weapon: WeaponData, zone: Zone) -> bool:
	return weapon != null and weapon.is_firearm() and not weapon.explodes() and zone == Zone.HEAD


## Quanto del danno passa a chi è più duro della gente (gli zombie, ZombieData):
## dipende dal tipo d'arma. `weapon` null = pugno. Senza dati (`resist` null) passa tutto.
static func resist_factor(weapon: WeaponData, resist: ZombieData) -> float:
	if resist == null:
		return 1.0
	if weapon == null:
		return resist.fist_factor
	if weapon.explodes():
		return resist.explosion_factor
	if weapon.is_firearm():
		return resist.firearm_factor
	return resist.melee_factor


## Il danno di un'esplosione non guarda la zona: prende tutto il corpo.
static func blast_damage(base_damage: float) -> float:
	return base_damage


## Quanto viene spinto indietro chi incassa.
static func knockback(zone: Zone) -> float:
	return KNOCKBACK + (HEAD_KNOCKBACK if zone == Zone.HEAD else 0.0)


static func knockout_hours(is_player: bool) -> float:
	return PLAYER_KNOCKOUT_HOURS if is_player else KNOCKOUT_HOURS


static func zone_name(zone: Zone) -> String:
	match zone:
		Zone.HEAD: return "testa"
		Zone.TORSO: return "busto"
	return "braccia o gambe"
