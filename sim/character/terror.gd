class_name Terror
extends RefCounted
## Lo stato "terrorizzato" di un abitante: uno stato suo, che non dipende dal giocatore
## e che può avere tante cause (spari sentiti, morti visti, uno zombie in paese, in
## futuro altro). Finché dura corre a casa, si chiude dentro a chiave e trema; se ha
## un morto da denunciare, prima va ad avvertire l'autorità (il corpo: NpcZombieFlight,
## che non si mette in mezzo finché mind.reporting non è vuoto).
## È uno degli stati di MoodRules (MoodRules.TERRIFIED). Una causa nuova chiama
## terrify() con la sua durata, niente altro.

const CAUSE_SHOTS := &"spari"
const CAUSE_CORPSE := &"morti"
const CAUSE_ZOMBIE := &"zombie"
const CAUSE_NAMES := {&"spari": "ha sentito sparare", &"morti": "ha visto dei morti", &"zombie": "ha visto uno zombie"}

## Spari: quanti colpi sentiti in poco tempo bastano, e in quante ore si dimenticano.
const SHOTS_TO_PANIC := 2
const SHOTS_WINDOW_HOURS := 0.5
## Chi ha visto chi sparava conta ogni colpo doppio.
const SAW_FACTOR := 2
## Ore di terrore per carattere medio.
const SHOTS_HOURS := 3.0
const CORPSE_HOURS := 5.0
## Ogni morto in più visto aggiunge tanto, fino a MAX_HOURS.
const EXTRA_CORPSE_HOURS := 3.0
const MAX_HOURS := 14.0
## Porta chiusa a chiave per tanto (Household.become_cautious).
const CAUTIOUS_HOURS := 36.0
const MOOD := -15.0


## Mette `mind` nel terrore per `hours` (secondo il carattere) per `cause`. True se è nuovo.
static func terrify(mind: NpcMind, hours: float, cause: StringName, now: float) -> bool:
	if mind == null or mind.is_knocked_out():
		return false
	var fresh := not is_terrified(mind, now)
	MoodRules.set_for(mind, MoodRules.TERRIFIED, now + hours * nerve(mind), cause)
	if mind.household != null:
		mind.household.become_cautious(CAUTIOUS_HOURS)
	if fresh:
		mind.agent.add_mood(MOOD * nerve(mind))
		ReactionRules.react(mind, Reaction.Kind.ALARM, &"", now)
	return fresh


static func is_terrified(mind: NpcMind, now: float) -> bool:
	return MoodRules.has(mind, MoodRules.TERRIFIED, now)


static func cause_of(mind: NpcMind) -> StringName:
	return MoodRules.cause_of(mind, MoodRules.TERRIFIED)


## Un colpo sentito (`saw` = vedeva chi sparava). Al secondo colpo ravvicinato: terrore.
static func on_shot(mind: NpcMind, saw: bool, now: float) -> bool:
	if mind == null or mind.is_knocked_out():
		return false
	var count := int(mind.reaction_watch.get("shots_heard", 0))
	if now - float(mind.reaction_watch.get("shots_heard_at", -INF)) > SHOTS_WINDOW_HOURS:
		count = 0
	count += SAW_FACTOR if saw else 1
	mind.reaction_watch["shots_heard"] = count
	mind.reaction_watch["shots_heard_at"] = now
	if count < SHOTS_TO_PANIC:
		return false
	return terrify(mind, SHOTS_HOURS, CAUSE_SHOTS, now)


## Ha appena trovato un morto; `known_dead` = quanti morti ha visto in tutto.
static func on_corpse(mind: NpcMind, known_dead: int, now: float) -> bool:
	var hours := minf(CORPSE_HOURS + EXTRA_CORPSE_HOURS * float(maxi(known_dead - 1, 0)), MAX_HOURS)
	return terrify(mind, hours, CAUSE_CORPSE, now)


## Chi è impulsivo (testa calda) se la fa passare prima, chi è posato dopo: da 0.7 a 1.3.
static func nerve(mind: NpcMind) -> float:
	if mind.personality == null:
		return 1.0
	return clampf(1.3 - float(mind.personality.impulsivity) / 100.0 * 0.6, 0.7, 1.3)
