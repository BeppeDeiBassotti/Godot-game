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
## Ha rivisto chi ha fatto la cosa grave (ha sparato in paese, ha ammazzato), o l'ha
## sentito gridare da un vicino (scheda 24: il paese si ricorda di te).
const CAUSE_RETURN := &"rivede"
const CAUSE_NAMES := {&"spari": "ha sentito sparare", &"morti": "ha visto dei morti", &"zombie": "ha visto uno zombie", &"rivede": "ha rivisto chi ha sparato o ammazzato"}
## Ore di terrore quando ricompare il colpevole (secondo il carattere, come le altre).
const RETURN_HOURS := 2.5
## Metri entro cui chi lo vede grida e mette in allarme gli altri che sanno.
const SHOUT_RADIUS := 25.0
## Ogni quanto (ore di gioco) chi lo vede di nuovo grida ancora.
const SHOUT_EVERY_HOURS := 0.5
## La battuta gridata quando lo rivede (situazione del frasario, ripiego qui).
const LINES := {&"rivede_colpevole": "È lui! È tornato! Tutti dentro!"}

## Spari: quanti colpi sentiti in poco tempo bastano, e in quante ore si dimenticano.
const SHOTS_TO_PANIC := 2
## Coraggio (Personality.courage) da cui si regge un colpo in più, e fino a cui basta il primo.
const BRAVE := 75.0
const TIMID := 25.0
const SHOTS_WINDOW_HOURS := 0.5
## Chi ha visto chi sparava conta ogni colpo doppio.
const SAW_FACTOR := 2
## Entro questa parte del raggio dello sparo il colpo conta intero; oltre conta FAR_SHARE.
const NEAR_PART := 0.4
const FAR_SHARE := 0.5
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
	if mind == null or mind.is_knocked_out() or on_duty(mind):
		return false
	var fresh := not is_terrified(mind, now)
	var lasts := hours * nerve(mind) * Fears.terror_factor(mind, cause) * CharacterTraits.dread_factor(mind.personality, cause) * Panic.hours_factor(mind)
	MoodRules.set_for(mind, MoodRules.TERRIFIED, now + lasts, cause)
	if mind.household != null:
		mind.household.become_cautious(CAUTIOUS_HOURS)
	if fresh:
		Panic.begin(mind, cause, now)
		mind.agent.add_mood(MOOD * nerve(mind))
		ReactionRules.fright(mind, &"", now)
	return fresh


## Chi fa rispettare la legge (lavora in caserma) non si rintana: spari e morti sono il
## suo mestiere. Si spaventa come tutti (ReactionRules.fright), ma non va nel terrore:
## resta in piedi a fare la sua parte (scheda 26).
static func on_duty(mind: NpcMind) -> bool:
	return mind.workplaces.has(Justice.OFFICER_PLACE) or mind.workplaces.has(String(Justice.OFFICER_PLACE))


static func is_terrified(mind: NpcMind, now: float) -> bool:
	return MoodRules.has(mind, MoodRules.TERRIFIED, now)


static func cause_of(mind: NpcMind) -> StringName:
	return MoodRules.cause_of(mind, MoodRules.TERRIFIED)


## Quanto conta un colpo per chi lo sente a `distance` metri, se si sente fino a `radius`:
## pieno da vicino, metà da lontano. Fuori dal paese (a caccia, agli zombie nel bosco) chi
## sente soltanto non si spaventa: si gira e se lo ricorda; chi vede sparare conta metà.
static func shot_share(distance: float, radius: float, in_village: bool, saw: bool) -> float:
	if not in_village:
		return FAR_SHARE if saw else 0.0
	if saw or radius <= 0.0 or distance <= radius * NEAR_PART:
		return 1.0
	return FAR_SHARE


## Un colpo sentito (`saw` = vedeva chi sparava; `share` = quanto conta, shot_share).
## Al secondo colpo ravvicinato: terrore.
static func on_shot(mind: NpcMind, saw: bool, now: float, share := 1.0) -> bool:
	if mind == null or mind.is_knocked_out():
		return false
	if share <= 0.0:
		return false
	var count := float(mind.reaction_watch.get("shots_heard", 0.0))
	if now - float(mind.reaction_watch.get("shots_heard_at", -INF)) > SHOTS_WINDOW_HOURS:
		count = 0.0
	count += (float(SAW_FACTOR) if saw else 1.0) * share
	mind.reaction_watch["shots_heard"] = count
	mind.reaction_watch["shots_heard_at"] = now
	if count < shots_to_panic(mind):
		return false
	return terrify(mind, SHOTS_HOURS, CAUSE_SHOTS, now)


## Quanti colpi ravvicinati servono per il panico (la soglia del terrore): chi ha
## coraggio da BRAVE in su ne regge uno in più, chi ne ha fino a TIMID, o ha paura proprio
## delle armi, va nel panico al primo.
static func shots_to_panic(mind: NpcMind) -> int:
	var c := mind.personality.courage if mind.personality != null else 50.0
	if c >= BRAVE:
		return SHOTS_TO_PANIC + 1
	if c <= TIMID or Fears.has(mind, &"armi"):
		return 1
	return SHOTS_TO_PANIC


## Ha appena trovato un morto; `known_dead` = quanti morti ha visto in tutto.
static func on_corpse(mind: NpcMind, known_dead: int, now: float) -> bool:
	var hours := minf(CORPSE_HOURS + EXTRA_CORPSE_HOURS * float(maxi(known_dead - 1, 0)), MAX_HOURS)
	return terrify(mind, hours, CAUSE_CORPSE, now)


## `mind` vede `culprit` (lo sa colpevole di un fatto grave, Offense.shuns). Chi ha
## fegato non si spaventa: lo affronta (NpcDread, Offense.stance AGGRESSIVE). Gli altri
## tornano terrorizzati. True se adesso deve gridarlo agli altri (una volta ogni tanto).
static func on_culprit_seen(mind: NpcMind, culprit: StringName, now: float) -> bool:
	if mind == null or mind.is_knocked_out() or mind.is_asleep() or not Offense.shuns(mind, culprit):
		return false
	if Offense.stance(mind, culprit) == Offense.Stance.AGGRESSIVE:
		return false
	terrify(mind, RETURN_HOURS, CAUSE_RETURN, now)
	if now - float(mind.reaction_watch.get("shouted_culprit_at", -INF)) < SHOUT_EVERY_HOURS:
		return false
	mind.reaction_watch["shouted_culprit_at"] = now
	return true


## Ha sentito gridare che `culprit` è tornato: chi sa chi è si spaventa anche senza vederlo.
static func on_culprit_shouted(mind: NpcMind, culprit: StringName, now: float) -> bool:
	if mind == null or mind.is_knocked_out() or not Offense.shuns(mind, culprit):
		return false
	if Offense.stance(mind, culprit) == Offense.Stance.AGGRESSIVE:
		return false
	return terrify(mind, RETURN_HOURS, CAUSE_RETURN, now)


## Quanto dura il suo terrore rispetto agli altri (0.6..1.5): soprattutto il coraggio
## (chi ne ha se la fa passare prima), poi l'impulsività (la testa calda si riprende).
## A 50 e 50 vale 1.
static func nerve(mind: NpcMind) -> float:
	if mind.personality == null:
		return 1.0
	var p := mind.personality
	return clampf(1.45 - p.courage * 0.006 - p.impulsivity * 0.003, 0.6, 1.5)
