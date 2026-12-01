class_name CombatRules
extends RefCounted
## Regole pure dei colpi (scheda 2, primo passo): dove arriva un colpo, quanto fa
## male e quando si finisce a terra. Il corpo (Character.take_hit) fa solo la
## geometria e passa qui i numeri; lo stato (salute, a terra) sta in AgentCondition.
##
## Per ora nessun colpo uccide: a salute zero si finisce a terra, storditi, e ci si
## rialza dopo un po' con poca salute, ricordando chi è stato.
## TODO(milestone 4): lame e armi da fuoco lasciano moribondi, testa e cuore uccidono
## (morte permanente con soccorso, decisa dall'utente: scheda 2, PR C4).

enum Zone { HEAD, TORSO, LIMB }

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
