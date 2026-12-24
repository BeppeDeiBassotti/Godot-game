class_name SurvivalRules
extends RefCounted
## La modalità Survival (Esc, Gameplay): i colpi presi dal giocatore contano davvero.
## Qui i numeri e le regole pure; la modalità sta in WorldState.survival e arriva alle
## ferite come Wounds.harsh (solo quelle del giocatore). L'altra modalità, Highlander, è
## quella permissiva: gli spari fanno meno male (HIGHLANDER_GUN_FACTOR), i bisogni non
## uccidono e dopo la morte ci si risveglia.
##
## - **testa**: un proiettile uccide sul colpo;
## - **busto**: dipende dall'arma e da dove arriva (il cuore, VITAL_FACTOR);
## - **braccio** ferito: non si usa più (una mano sola, niente cose a due mani);
## - **gamba** ferita: si va pianissimo; tutte e due: quasi non ci si muove;
## - **sangue**: uccide in pochi minuti se non lo si ferma;
## - **fame e sete** a zero uccidono in qualche giorno, e da basse rallentano;
## - la morte è vera: non ci si risveglia, si carica una partita o si ricomincia.

## Danno di un proiettile alla testa: più di qualsiasi salute.
const HEADSHOT_DAMAGE := 1000.0
## Quanto pesa un colpo di lama o di arma da fuoco al busto, e se prende il cuore.
const TORSO_FACTOR := 1.5
const VITAL_FACTOR := 3.0
## Il cuore: altezza (frazione del corpo) e metri dall'asse, un po' verso sinistra.
const VITAL_LOW := 0.64
const VITAL_HIGH := 0.78
const VITAL_CENTER := -0.03
const VITAL_HALF_WIDTH := 0.06

## Velocità con una gamba ferita, con una grave, e strisciando (m/s).
const LIMP_SPEED := 0.35
const LIMP_SEVERE_SPEED := 0.25
const CRAWL_SPEED := 0.15
## Salute persa per ora di gioco (150 secondi veri) da ogni ferita che sanguina: da sano,
## circa 4 minuti con una ferita al braccio e 80 secondi con una grave al busto.
const BLEED_PER_HOUR := {Wounds.Level.WOUND: 60.0, Wounds.Level.SEVERE: 120.0}
## Le ferite guariscono da sole più piano: per tornare a usare un braccio serve il medico, o ore.
const MEND_PER_HOUR := 0.5

## Giorni di gioco da sano alla morte con la sete a zero, e con la fame a zero.
const THIRST_DAYS := 2.0
const HUNGER_DAYS := 4.0
## Sotto questo valore fame, sete e sonno rallentano, fino a SLOWEST quando sono a zero.
const SLOW_BELOW := 20.0
const SLOWEST := 0.55
const SLOWING_NEEDS: Array[StringName] = [&"fame", &"sete", &"energia"]

## Highlander: quanto del danno di un'arma da fuoco arriva al giocatore.
const HIGHLANDER_GUN_FACTOR := 0.6


## Il colpo prende il cuore? `k` e `lateral` come in Wounds.part_at().
static func is_vital(k: float, lateral: float) -> bool:
	return k >= VITAL_LOW and k <= VITAL_HIGH and absf(lateral - VITAL_CENTER) <= VITAL_HALF_WIDTH


## Il danno vero di un colpo su `part`. `amount` è quello normale (CombatRules.damage_for);
## `vital` = is_vital(). Pugni, bastoni e bestie (`weapon` null) restano com'erano; il morso
## di uno zombie strappa ma non arriva al cuore.
static func damage_for(weapon: WeaponData, part: StringName, amount: float, vital: bool) -> float:
	if weapon == null or weapon.explodes() or not CombatRules.is_lethal(weapon):
		return amount
	if part == Wounds.HEAD and weapon.is_firearm():
		return maxf(amount, HEADSHOT_DAMAGE)
	if part == Wounds.TORSO:
		return amount * (VITAL_FACTOR if vital and weapon.item_id != &"morso_zombie" else TORSO_FACTOR)
	return amount


## Salute tolta da `thirst` ore con la sete a zero e `hunger` ore con la fame a zero.
## Comprende quella che nel frattempo tornerebbe da sola (AgentCondition.REGEN_PER_HOUR).
static func starving_damage(thirst: float, hunger: float) -> float:
	var regen := AgentCondition.REGEN_PER_HOUR * maxf(thirst, hunger)
	return regen + 100.0 * (thirst / (THIRST_DAYS * 24.0) + hunger / (HUNGER_DAYS * 24.0))


## Il passo con i bisogni di adesso (1 = normale): conta il più basso.
static func needs_speed(needs: Dictionary) -> float:
	var lowest := SLOW_BELOW
	for id: StringName in SLOWING_NEEDS:
		var need: Need = needs.get(id)
		if need != null:
			lowest = minf(lowest, need.value)
	return lerpf(SLOWEST, 1.0, clampf(lowest / SLOW_BELOW, 0.0, 1.0))
