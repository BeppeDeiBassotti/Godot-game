class_name BlockRules
extends RefCounted
## Regole pure della parata e del fiato (scheda 2, C2). Il corpo (CharacterCombat)
## misura l'angolo e da quanto è alzata la guardia e passa qui i numeri; il fiato sta in
## AgentCondition. Tempo in secondi reali passati come argomento (R11).
##
## - Si para solo il corpo a corpo (lame, attrezzi, pugni, morsi) e solo davanti.
## - Quanto si para dipende da cosa si ha in mano (WeaponData.block); a mani nude
##   contro una lama ci si taglia lo stesso un po'.
## - Guardia alzata all'ultimo (PERFECT_WINDOW): niente danno e chi colpiva resta
##   scoperto (STAGGER_SECONDS).
## - Parare costa fiato, di più se il colpo è forte; senza fiato la guardia si rompe.

## Gradi davanti a sé entro cui si para (metà dell'arco).
const FRONT_DEG := 60.0
## Secondi: guardia alzata così da poco = parata a tempo.
const PERFECT_WINDOW := 0.2
## Chi viene parato a tempo non può colpire per tanto.
const STAGGER_SECONDS := 0.9
## Quanto para chi è a mani nude, e contro una lama.
const FIST_BLOCK := 0.5
const BARE_VS_BLADE := 0.3
## Fiato: massimo, ripresa al secondo, attesa prima di riprendere, consumo correndo.
const STAMINA_MAX := 100.0
const REGEN_PER_SECOND := 24.0
const REGEN_DELAY := 0.8
const SPRINT_PER_SECOND := 9.0
## Fiato per parare: base + parte del danno del colpo.
const BLOCK_COST := 8.0
const BLOCK_COST_PER_DAMAGE := 0.5
## Fiato per un fendente o un pugno: base + parte del danno dell'arma.
const SWING_COST := 6.0
const SWING_COST_PER_DAMAGE := 0.25
## Senza fiato la guardia rotta para solo così, e il fendente si carica più piano.
const BROKEN_BLOCK := 0.25
const TIRED_WINDUP := 1.6
## Sotto questo fiato non si comincia a correre (si riprende un po' prima).
const SPRINT_FROM := 15.0
## Con la guardia alzata si cammina più piano e non si corre.
const GUARD_MOVE := 0.55
## Attacco caricato (armi bianche, tenendo premuto): sotto CHARGE_MIN secondi è un colpo
## normale; la carica piena arriva dopo CHARGE_SECONDS più due volte il `windup` dell'arma
## (le armi pesanti caricano più piano). A carica piena il danno vale 1 + CHARGE_DAMAGE
## volte e il fiato 1 + CHARGE_COST volte; senza fiato la carica non sale oltre quello che c'è.
const CHARGE_MIN := 0.18
const CHARGE_SECONDS := 0.7
const CHARGE_DAMAGE := 1.0
const CHARGE_COST := 1.2
## A carica piena anche la spinta e la portata crescono un po'.
const CHARGE_IMPULSE := 1.5
const CHARGE_REACH := 0.25
## Un abitante che vede arrivare un colpo alza la guardia dopo tanto (secondi, da..a)
## e la tiene per tanto: non è un riflesso perfetto.
const NPC_REACTION_MIN := 0.12
const NPC_REACTION_MAX := 0.32
const NPC_GUARD_HOLD := 0.7


## Si può parare un colpo di quest'arma? (null = pugno). Le armi da fuoco e le
## esplosioni no.
static func blockable(attacker: WeaponData) -> bool:
	return attacker == null or not (attacker.is_firearm() or attacker.explodes() or attacker.is_thrown())


## Quanto para `defender` (null = mani nude) contro `attacker` (null = pugno), 0..1.
static func block_of(defender: WeaponData, attacker: WeaponData) -> float:
	if defender == null or defender.is_firearm() or defender.is_thrown():
		return BARE_VS_BLADE if attacker != null and attacker.edged else FIST_BLOCK
	return defender.block


## Com'è andata la parata: {factor (quanto danno passa, 0..1), perfect, broken, cost}.
## `angle_deg` = angolo tra dove guarda chi para e da dove arriva il colpo;
## `raised_for` = secondi da quando ha alzato la guardia; `damage` = danno del colpo.
static func result(defender: WeaponData, attacker: WeaponData, angle_deg: float, raised_for: float, stamina: float, damage: float) -> Dictionary:
	var out := {"factor": 1.0, "perfect": false, "broken": false, "cost": 0.0}
	if not blockable(attacker) or absf(angle_deg) > FRONT_DEG:
		return out
	var cost := BLOCK_COST + maxf(damage, 0.0) * BLOCK_COST_PER_DAMAGE
	if raised_for <= PERFECT_WINDOW:
		out["perfect"] = true
		out["factor"] = 0.0
		out["cost"] = cost * 0.5
		return out
	out["cost"] = cost
	if stamina < cost:
		out["broken"] = true
		out["factor"] = 1.0 - BROKEN_BLOCK
		return out
	out["factor"] = 1.0 - block_of(defender, attacker)
	return out


## Il fiatone: chi resta senza fiato non corre finché non torna a SPRINT_FROM.
static func winded_after(stamina: float, was_winded: bool) -> bool:
	if stamina <= 0.0:
		return true
	if stamina >= SPRINT_FROM:
		return false
	return was_winded


## Fiato per un fendente (null = pugno).
static func swing_cost(weapon: WeaponData) -> float:
	var dmg := weapon.damage if weapon != null else CombatRules.FIST_DAMAGE[CombatRules.Zone.TORSO]
	return SWING_COST + dmg * SWING_COST_PER_DAMAGE


## Secondi per caricare del tutto un colpo con `weapon`.
static func charge_time(weapon: WeaponData) -> float:
	return CHARGE_SECONDS + (weapon.windup if weapon != null else 0.1) * 2.0


## La carica (0..1) dopo aver tenuto premuto `held` secondi, con `stamina` di fiato.
static func charge_of(weapon: WeaponData, held: float, stamina: float) -> float:
	var c := clampf((held - CHARGE_MIN) / charge_time(weapon), 0.0, 1.0)
	return minf(c, charge_limit(weapon, stamina))


## Fin dove si può caricare con il fiato che c'è (un colpo normale si fa sempre).
static func charge_limit(weapon: WeaponData, stamina: float) -> float:
	var cost := swing_cost(weapon)
	return clampf((stamina / maxf(cost, 0.01) - 1.0) / CHARGE_COST, 0.0, 1.0)


## Danno di un colpo con la carica `charge` (0 = colpo normale).
static func charged_damage(base: float, charge: float) -> float:
	return base * (1.0 + CHARGE_DAMAGE * clampf(charge, 0.0, 1.0))


## Fiato di un fendente con la carica `charge`.
static func charged_cost(weapon: WeaponData, charge: float) -> float:
	return swing_cost(weapon) * (1.0 + CHARGE_COST * clampf(charge, 0.0, 1.0))


## Probabilità che un abitante pari un colpo che vede arrivare: chi è posato e
## diffidente para di più, chi è impulsivo pensa a colpire; senza fiato poco.
static func npc_block_chance(p: Personality, stamina: float) -> float:
	var pp := p if p != null else Personality.new()
	var c := 0.35 + (100.0 - pp.impulsivity) * 0.003 + (100.0 - pp.trust) * 0.002
	if stamina < BLOCK_COST * 2.0:
		c *= 0.3
	return clampf(c, 0.05, 0.85)
