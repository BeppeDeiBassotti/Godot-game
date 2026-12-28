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
## Contro una lama spara solo da così vicino (metri): se gli viene addosso.
const BLADE_FIRE_DISTANCE := 2.5
## Quanto resta "violento" chi ha colpito o sparato (ore di gioco: 0,1 h = 15 s reali).
const RECENT_VIOLENCE_HOURS := 0.1
## Verbo del ricordo di chi vede l'appuntato sparare in servizio.
const VERB_FIRED := &"officer_fired"

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"legge_fermo_o_sparo": "[[Fermo! <<Getti|Getta>> l'arma!|Carabinieri! Giù l'arma, subito!|Fermo lì! L'arma per terra!]]",
	&"legge_arma_giu": "[[Così va meglio.|Bravo. Adesso stia calmo.|Ecco. Niente scherzi.]]",
}


## I fatti che per l'appuntato sono violenza appena fatta.
const VIOLENT: Array[StringName] = [Assault.VERB_HIT, Assault.VERB_KNOCKED_OUT, Mortality.VERB_NEARLY_KILLED, Mortality.VERB_KILLED, Gunfire.VERB_VILLAGE, Gunfire.VERB_BLAST]


## Da quante ore `who` ha fatto violenza **per quello che sa `officer`** (INF = non ne sa
## niente): l'ha visto colpire o sparare in paese, gliel'hanno detto in modo credibile, o
## gliel'hanno gridato in un'emergenza (`alarms`, scheda 26). Niente registro che sa tutto:
## vive nella sua memoria, e si salva con lei.
static func hours_since_violence(officer: NpcMind, who: StringName, now: float, alarms: AlarmBook = null) -> float:
	var best := INF
	if officer == null or who == &"":
		return best
	for m: Memory in officer.memory.about(who):
		if m.subject == who and m.verb in VIOLENT and Justice.credible(m):
			best = minf(best, now - m.game_time)
	if alarms != null:
		for alarm: Alarm in alarms.alarms:
			var note := alarm.note_of(officer.npc_id)
			if note != null and note.culprit == who:
				best = minf(best, now - alarm.hour)
	return maxf(best, 0.0)


## Cosa fa l'appuntato davanti a chi ha in mano `threat` (ArmedRules.Threat) e ha fatto
## violenza `violence_hours` ore fa (INF = mai, vedi hours_since_violence).
static func level(threat: ArmedRules.Threat, violence_hours: float) -> Level:
	if threat < ArmedRules.Threat.BLADE:
		return Level.NONE
	if violence_hours <= RECENT_VIOLENCE_HOURS:
		return Level.SHOOT
	return Level.WARN if threat == ArmedRules.Threat.GUN else Level.NONE


## La dispersione del colpo a `distance` metri.
static func spread(distance: float) -> float:
	return lerpf(SPREAD_NEAR, SPREAD_FAR, clampf(distance / MAX_RANGE, 0.0, 1.0))


## Può sparare adesso: livello SHOOT, avvertimento già dato e aspettato, a tiro. In
## proporzione (scheda 26, G3): a chi ha un'arma da fuoco fino a MAX_RANGE; a chi ha una
## lama solo se gli arriva addosso (BLADE_FIRE_DISTANCE), se no la pistola resta puntata
## e lo prende con le manette (NpcLaw).
static func may_fire(lvl: Level, warned_for: float, distance: float, threat: ArmedRules.Threat = ArmedRules.Threat.GUN) -> bool:
	var reach := MAX_RANGE if threat >= ArmedRules.Threat.GUN else BLADE_FIRE_DISTANCE
	return lvl == Level.SHOOT and warned_for >= WARN_SECONDS and distance <= reach
