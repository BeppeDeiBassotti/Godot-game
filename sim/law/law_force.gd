class_name LawForce
extends RefCounted
## L'appuntato e la sua pistola (scheda 17, O3; logica pura). La usa solo se serve:
## - chi ha in mano un'arma da fuoco (senza averla usata) si prende l'avvertimento
##   "Fermo! Getti l'arma!": l'appuntato tira fuori la pistola e la punta, non spara;
## - chi ha appena fatto violenza (ha colpito qualcuno o ha sparato, da meno di
##   RECENT_VIOLENCE_HOURS) e ha ancora un'arma in mano: avvertimento, poi spara;
## - chi posa l'arma, o se ne va lontano, è finita: la pistola torna nella fondina.
## I colpi dell'appuntato in servizio non sono una colpa (`officer_fired`, peso 0): il
## paese li ricorda, ma non gli toglie la stima. Il corpo è in actors/npc/npc_gun.gd,
## la memoria della violenza recente in WorldLaw.

enum Level { NONE, WARN, SHOOT }

## L'arma di servizio (in tasca all'appuntato dalla scheda, tools/build_npcs.gd).
const SERVICE_GUN := &"pistola"
## Dopo l'avvertimento aspetta tanto (secondi reali) prima di sparare.
const WARN_SECONDS := 2.5
## Un colpo ogni tanto (secondi reali), più lento della cadenza dell'arma: mira.
const SHOT_EVERY := 0.9
## Oltre questa distanza (metri) non spara: si avvicina.
const MAX_RANGE := 30.0
## Da lontano sbaglia di più: dispersione (gradi) a 0 metri e a MAX_RANGE.
const SPREAD_NEAR := 1.5
const SPREAD_FAR := 6.0
## Quanto resta "violento" chi ha colpito o sparato (ore di gioco: 0,1 h = 15 s reali).
const RECENT_VIOLENCE_HOURS := 0.1
## Verbo del ricordo di chi vede l'appuntato sparare in servizio.
const VERB_FIRED := &"officer_fired"

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"legge_fermo_o_sparo": "[[Fermo! <<Getti|Getta>> l'arma!|Carabinieri! Giù l'arma, subito!|Fermo lì! L'arma per terra!]]",
	&"legge_arma_giu": "[[Così va meglio.|Bravo. Adesso stia calmo.|Ecco. Niente scherzi.]]",
}


## Cosa fa l'appuntato davanti a chi ha in mano `threat` (ArmedRules.Threat) e ha fatto
## violenza `hours_since_violence` ore fa (INF = mai).
static func level(threat: ArmedRules.Threat, hours_since_violence: float) -> Level:
	if threat < ArmedRules.Threat.BLADE:
		return Level.NONE
	if hours_since_violence <= RECENT_VIOLENCE_HOURS:
		return Level.SHOOT
	return Level.WARN if threat == ArmedRules.Threat.GUN else Level.NONE


## La dispersione del colpo a `distance` metri.
static func spread(distance: float) -> float:
	return lerpf(SPREAD_NEAR, SPREAD_FAR, clampf(distance / MAX_RANGE, 0.0, 1.0))


## Può sparare adesso: livello SHOOT, avvertimento già dato e aspettato, a tiro.
static func may_fire(lvl: Level, warned_for: float, distance: float) -> bool:
	return lvl == Level.SHOOT and warned_for >= WARN_SECONDS and distance <= MAX_RANGE
