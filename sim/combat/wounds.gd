class_name Wounds
extends RefCounted
## Le ferite per zona del corpo (giocatore e NPC, stesse regole): testa, busto, le
## due braccia e le due gambe. Sta in AgentCondition.wounds e si salva con lei.
##
## Ogni parte accumula il danno dei colpi presi lì; dal danno viene il grado
## (graffio, ferita, grave). Le conseguenze:
## - **gambe**: una gamba ferita fa zoppicare (più piano, niente corsa); una gamba
##   grave, o tutte e due ferite, non tengono in piedi: si striscia a terra, vivi;
## - **braccia**: un braccio ferito lascia cadere quello che tiene in quella mano
##   (destra = mano principale) e fa mirare peggio;
## - **testa**: un colpo forte che non uccide stordisce e manda a terra per poco;
## - **busto**: da moribondi si resiste meno (si perde più sangue).
## Le ferite guariscono piano da sole (MEND_PER_HOUR) e il medico le rimette a posto
## (Medicine.treat). Logica pura: il corpo (CharacterCombat) trova la parte colpita
## dal punto d'impatto e chiama hit(); chi muove il corpo legge speed_factor(), can_stand().

## Le parti del corpo (id salvati).
const HEAD := &"testa"
const TORSO := &"busto"
const ARM_L := &"braccio_sx"
const ARM_R := &"braccio_dx"
const LEG_L := &"gamba_sx"
const LEG_R := &"gamba_dx"
const PARTS: Array[StringName] = [HEAD, TORSO, ARM_L, ARM_R, LEG_L, LEG_R]

## I gradi di una ferita.
enum Level { NONE, SCRATCH, WOUND, SEVERE }
## Danno accumulato da cui comincia ogni grado (graffio, ferita, grave).
const SCRATCH_FROM := 6.0
const WOUND_FROM := 16.0
const SEVERE_FROM := 38.0
## Un proiettile che entra in una parte fa almeno una ferita (si zoppica davvero).
const BULLET_AT_LEAST := WOUND_FROM
## Pugni e calci arrivano al massimo a un graffio, bastoni e attrezzi a una ferita:
## le ossa rotte e il sangue vero sono di lame, armi da fuoco ed esplosioni.
const FIST_MAX := WOUND_FROM - 0.01
const BLUNT_MAX := SEVERE_FROM - 0.01

## Lato del corpo oltre il quale (metri dall'asse, a destra o a sinistra) un colpo
## all'altezza del busto prende un braccio.
const ARM_OFFSET := 0.14
## Fattori di velocità: zoppicando, e strisciando (m/s fissi, non un fattore).
const LIMP_SPEED := 0.55
const LIMP_SEVERE_SPEED := 0.4
const CRAWL_SPEED := 0.6
## Un colpo alla testa che non uccide e fa almeno questo danno stordisce (manda a terra).
const STUN_DAMAGE := 25.0
const STUN_HOURS := 0.25
## Il moribondo ferito al busto resiste meno: frazione delle ore (CombatRules.DYING_HOURS).
const TORSO_DYING := {Level.WOUND: 0.8, Level.SEVERE: 0.6}
## Quanto si allarga la mira per ogni grado della ferita al braccio peggiore.
const AIM_PER_LEVEL := 0.45
## Danno che guarisce da solo per ogni ora di gioco, in ogni parte.
const MEND_PER_HOUR := 1.5
## Il medico rimette ogni parte a un graffio al massimo.
const TREATED_MAX := WOUND_FROM - 0.01

const NAMES := {
	HEAD: "testa", TORSO: "busto", ARM_L: "braccio sinistro", ARM_R: "braccio destro",
	LEG_L: "gamba sinistra", LEG_R: "gamba destra",
}
const LEVEL_NAMES := ["niente", "graffio", "ferita", "grave"]

## Primo soccorso (chi non sta in piedi, AgentCondition.rescue): la gamba peggiore
## resta una ferita (zoppica), l'altra torna un graffio; il resto non oltre una ferita.
const FIRST_AID_WORST := WOUND_FROM + 4.0  # zoppica ancora qualche ora
const FIRST_AID_OTHER := WOUND_FROM - 0.01

## Sangue (PR ferite 2): una ferita da lama, sparo o scoppio sanguina finché qualcuno non
## la fascia (bende, primo soccorso, medico) o non si richiude da sola guarendo sotto
## una ferita. Salute persa per ogni ora di gioco, per grado; testa e busto di più.
const BLEED_PER_HOUR := {Level.WOUND: 3.0, Level.SEVERE: 8.0}
const BLEED_CORE := 1.5
## Le ferite che sanguinano.
const BLEEDING_KINDS: Array[StringName] = [&"lama", &"sparo", &"scoppio"]
## La causa di morte di chi si dissangua (AgentCondition.cause_of_death).
const CAUSE_BLED := &"dissanguato"
## Bende: un po' di salute in più a chi si fascia.
const BANDAGE_HEAL := 5.0

## Danno accumulato per parte (solo le parti colpite).
var damage: Dictionary = {}
## Le parti che sanguinano (parte -> true).
var bleeding: Dictionary = {}
## Chi ha fatto l'ultima ferita (&"" = nessuno, o non si sa): chi soccorre ne ha paura.
var by: StringName = &""
## Regole della modalità Survival (SurvivalRules), solo per il giocatore. Non si salva:
## la rimette AgentCondition.harsh.
var harsh := false


## La parte colpita da un punto: `k` = altezza dai piedi in frazione dell'altezza del
## corpo, `lateral` = metri dall'asse del corpo verso la sua destra (negativo = sinistra).
static func part_at(k: float, lateral: float) -> StringName:
	if k >= CombatRules.HEAD_FROM:
		return HEAD
	if k < CombatRules.LEGS_BELOW:
		return LEG_R if lateral >= 0.0 else LEG_L
	if absf(lateral) >= ARM_OFFSET:
		return ARM_R if lateral > 0.0 else ARM_L
	return TORSO


## La zona del danno (CombatRules.Zone) di una parte: braccia e gambe sono arti.
static func zone_of(part: StringName) -> CombatRules.Zone:
	match part:
		HEAD: return CombatRules.Zone.HEAD
		TORSO: return CombatRules.Zone.TORSO
	return CombatRules.Zone.LIMB


static func level_for(amount: float) -> Level:
	if amount >= SEVERE_FROM:
		return Level.SEVERE
	if amount >= WOUND_FROM:
		return Level.WOUND
	if amount >= SCRATCH_FROM:
		return Level.SCRATCH
	return Level.NONE


## Un colpo di `amount` su `part`. `kind`: &"pugno", &"botta" (bastoni, attrezzi),
## &"lama", &"sparo", &"scoppio". Restituisce il grado della parte dopo il colpo.
func hit(part: StringName, amount: float, kind: StringName, attacker_id: StringName = &"") -> Level:
	if not PARTS.has(part) or amount <= 0.0:
		return level(part)
	by = attacker_id
	var before: float = damage.get(part, 0.0)
	var after := before + amount
	match kind:
		&"pugno":
			after = minf(after, maxf(before, FIST_MAX))
		&"botta":
			after = minf(after, maxf(before, BLUNT_MAX))
		&"sparo":
			after = maxf(after, BULLET_AT_LEAST)
		&"lama":
			if harsh and amount >= SCRATCH_FROM:
				after = maxf(after, WOUND_FROM)  # in Survival una lama taglia davvero
	damage[part] = after
	if BLEEDING_KINDS.has(kind) and level(part) >= Level.WOUND:
		bleeding[part] = true
	return level(part)


## Il genere di colpo per hit(), dall'arma (null = pugno).
static func kind_of(weapon: WeaponData) -> StringName:
	if weapon == null:
		return &"pugno"
	if weapon.explodes():
		return &"scoppio"
	if weapon.is_firearm():
		return &"sparo"
	if weapon.edged:
		return &"lama"
	return &"botta"


func level(part: StringName) -> Level:
	return level_for(float(damage.get(part, 0.0)))


func is_empty() -> bool:
	return damage.is_empty()


## Sta in piedi? No con una gamba grave o con tutte e due ferite: si striscia.
func can_stand() -> bool:
	var l := level(LEG_L)
	var r := level(LEG_R)
	if harsh:
		return l < Level.WOUND or r < Level.WOUND  # su una gamba sola si va, pianissimo
	return l < Level.SEVERE and r < Level.SEVERE and not (l >= Level.WOUND and r >= Level.WOUND)


## Zoppica (una gamba ferita, ma sta in piedi).
func limps() -> bool:
	return can_stand() and maxi(level(LEG_L), level(LEG_R)) >= Level.WOUND


## Quanto va veloce rispetto a sano (1 = sano). Chi non sta in piedi lo dice
## can_stand(): la sua velocità è CRAWL_SPEED, non un fattore.
func speed_factor() -> float:
	if not can_stand():
		return 0.0
	if limps():
		var severe := maxi(level(LEG_L), level(LEG_R)) >= Level.SEVERE
		if harsh:
			return SurvivalRules.LIMP_SEVERE_SPEED if severe else SurvivalRules.LIMP_SPEED
		return LIMP_SEVERE_SPEED if severe else LIMP_SPEED
	return 1.0


## Metri al secondo di chi striscia.
func crawl_speed() -> float:
	return SurvivalRules.CRAWL_SPEED if harsh else CRAWL_SPEED


## Può saltare? In Survival non con una gamba ferita.
func may_jump() -> bool:
	return not harsh or not limps()


## Il braccio è fuori uso? Solo in Survival, da una ferita in su.
func arm_out(part: StringName) -> bool:
	return harsh and level(part) >= Level.WOUND


## Le braccia che si possono usare (0..2).
func working_arms() -> int:
	return int(not arm_out(ARM_L)) + int(not arm_out(ARM_R))


## Perde sangue e non ha una mano per fasciarsi bene: ha bisogno di qualcuno.
func helpless() -> bool:
	return is_bleeding() and working_arms() == 0


## Può correre? Non zoppicando né strisciando.
func may_run() -> bool:
	return can_stand() and not limps()


## La gamba su cui zoppica (&"" = nessuna): l'animazione piega quella.
func bad_leg() -> StringName:
	var l := level(LEG_L)
	var r := level(LEG_R)
	if l < Level.WOUND and r < Level.WOUND:
		return &""
	return LEG_L if l > r else LEG_R


## Moltiplicatore della dispersione della mira (1 = mano ferma).
func aim_factor() -> float:
	return 1.0 + AIM_PER_LEVEL * float(maxi(level(ARM_L), level(ARM_R)))


## La mano che lascia cadere quello che tiene dopo un colpo a `part` (AgentState.SLOT_MAIN
## per il braccio destro, SLOT_OFF per il sinistro, &"" = niente).
func drops_from(part: StringName) -> StringName:
	if (part != ARM_R and part != ARM_L) or level(part) < Level.WOUND:
		return &""
	return AgentState.SLOT_MAIN if part == ARM_R else AgentState.SLOT_OFF


## Un colpo di `amount` alla testa che non uccide lo stordisce?
static func stuns(part: StringName, amount: float) -> bool:
	return part == HEAD and amount >= STUN_DAMAGE


## Frazione delle ore da moribondo che regge (1 = tutte).
func dying_factor() -> float:
	return float(TORSO_DYING.get(level(TORSO), 1.0))


## Sanguina da qualche parte?
func is_bleeding() -> bool:
	return not bleeding.is_empty()


## Salute persa per ogni ora di gioco dal sangue (0 = niente).
func bleed_rate() -> float:
	var rate := 0.0
	for part: StringName in bleeding:
		var table := SurvivalRules.BLEED_PER_HOUR if harsh else BLEED_PER_HOUR
		var per := float(table.get(level(part), 0.0))
		rate += per * (BLEED_CORE if part == HEAD or part == TORSO else 1.0)
	return rate


## Le bende: fermano il sangue di ogni parte. Vero se c'era sangue da fermare.
func bandage() -> bool:
	var had := is_bleeding()
	bleeding.clear()
	return had


## La stecca: rimette in piedi chi non si regge (la gamba peggiore resta una ferita,
## l'altra un graffio, come il primo soccorso ma solo alle gambe), o se le gambe
## reggono tiene fermo il braccio peggiore (da grave a ferita). Vero se è servita.
func splint() -> bool:
	if not can_stand():
		var worse := LEG_L if float(damage.get(LEG_L, 0.0)) >= float(damage.get(LEG_R, 0.0)) else LEG_R
		var other := LEG_R if worse == LEG_L else LEG_L
		damage[worse] = minf(float(damage.get(worse, 0.0)), FIRST_AID_WORST)
		if damage.has(other):
			damage[other] = minf(float(damage[other]), FIRST_AID_OTHER)
		return true
	var arm := ARM_L if float(damage.get(ARM_L, 0.0)) >= float(damage.get(ARM_R, 0.0)) else ARM_R
	if level(arm) >= Level.SEVERE:
		damage[arm] = FIRST_AID_WORST
		return true
	return false


## Fa passare `hours` ore di gioco: ogni parte guarisce un po'.
func mend(hours: float) -> void:
	if hours <= 0.0 or damage.is_empty():
		return
	for part: StringName in damage.keys():
		var left := float(damage[part]) - (SurvivalRules.MEND_PER_HOUR if harsh else MEND_PER_HOUR) * hours
		if left < SCRATCH_FROM:
			damage.erase(part)
		else:
			damage[part] = left
		if level(part) < Level.WOUND:
			bleeding.erase(part)  # guarendo sotto una ferita si richiude da sola


## Il primo soccorso di chi aiuta uno che non sta in piedi: lo rimette in piedi
## zoppicante (FIRST_AID_WORST sulla gamba peggiore). Vero se ha cambiato qualcosa.
func first_aid() -> bool:
	var had := bandage()
	var worse := LEG_L if float(damage.get(LEG_L, 0.0)) >= float(damage.get(LEG_R, 0.0)) else LEG_R
	for part: StringName in damage.keys():
		var top := FIRST_AID_WORST
		if part == LEG_L or part == LEG_R:
			top = FIRST_AID_WORST if part == worse else FIRST_AID_OTHER
		if float(damage[part]) > top:
			damage[part] = top
			had = true
	return had


## Le cure del medico: ogni parte torna al massimo un graffio. Vero se c'era da curare.
func treat() -> bool:
	var had := bandage()
	for part: StringName in damage.keys():
		if float(damage[part]) > TREATED_MAX:
			damage[part] = TREATED_MAX
			had = true
	return had


## Le ferite a parole, per il debug (F3) e il taccuino: "gamba destra grave, ...".
func describe() -> String:
	var out: PackedStringArray = []
	for part in PARTS:
		var l := level(part)
		if l > Level.NONE:
			out.append("%s %s%s" % [NAMES[part], LEVEL_NAMES[l], " che sanguina" if bleeding.has(part) else ""])
	return ", ".join(out)


func to_dict() -> Dictionary:
	var parts := {}
	for part: StringName in damage:
		parts[String(part)] = float(damage[part])
	var blood: Array[String] = []
	for part: StringName in bleeding:
		blood.append(String(part))
	return {"parti": parts, "by": String(by), "sangue": blood}


static func from_dict(d: Dictionary) -> Wounds:
	var w := Wounds.new()
	var parts: Dictionary = d.get("parti", {})
	for k: Variant in parts:
		w.damage[StringName(k)] = float(parts[k])
	w.by = StringName(d.get("by", ""))
	for part: Variant in d.get("sangue", []):
		w.bleeding[StringName(part)] = true
	return w
