class_name YardRules
extends RefCounted
## Attorno a casa d'altri: il cortile, l'orto, la legnaia (regole pure). Passarci
## accanto non è niente. Solo chi ci si ferma a lungo sotto gli occhi del padrone lo
## fa muovere, e a gradi: se ti stima viene a salutarti e basta; altrimenti prima
## chiede cosa ci fai lì, poi ti manda via, e solo se resti ancora ti avverte sul serio.
## Lo stato vive nell'Awareness del padrone (loiter_hours, loiter_stage); il corpo
## (actors/npc/perception.gd) dice solo se in questo momento ti vede nel suo cortile.
## Vedi docs/sistemi/percezione_e_proprieta.md, "Attorno a casa".

## Cosa fa adesso il padrone (step()).
enum Event { NONE, GREET, ASK, SEND_AWAY, WARN }
## A che punto è con te (Awareness.loiter_stage).
enum Stage { NONE, ASKED, SENT_AWAY, WARNED, GREETED }

## Ore di gioco, viste di fila nel cortile, dopo cui chiede (circa un minuto vero),
## manda via e avverte.
const ASK_AFTER := 0.4
const SEND_AWAY_AFTER := 0.8
const WARN_AFTER := 1.3
## Di notte ci mette la metà.
const NIGHT_FACTOR := 2.0
## Da questa stima in su non sospetta: saluta.
## Fuori dal cortile il conto cala a questa velocità (per ora passata).
const COOL_FACTOR := 3.0
const FRIENDLY := 15.0
## Dopo queste ore senza vederti lì ricomincia da capo.
const FORGET_HOURS := 1.5
## Sospetto di chi chiede.
const ASK_SUSPICION := 6.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"cortile_saluto": "[[Ehi, ciao! Come va?|Oh, <<è lei|sei tu>>. Tutto bene?|Ehilà! Serve qualcosa?]]",
	&"cortile_chiede": "[[Ehi! Cosa ci <<fa|fai>> lì?|<<Cerca|Cerchi>> qualcosa, lì?|Oh! <<Ha|Hai>> perso qualcosa nel mio cortile?]]",
	&"cortile_via": "[[Su, via di lì. Quella è casa mia, non la piazza.|Adesso basta: <<si tolga|togliti>> da lì.]]",
	&"cortile_basta": "[[<<Le|Ti>> ho detto di andare via! Fuori dalla mia proprietà!|Ancora lì? Fuori, o chiamo gente!]]",
}
const SITUATIONS := {Event.GREET: &"cortile_saluto", Event.ASK: &"cortile_chiede", Event.SEND_AWAY: &"cortile_via", Event.WARN: &"cortile_basta"}


## Un passo: `in_yard` = in questo momento `aw.target_id` è nel cortile di `owner`
## (non in casa: quello è un'intrusione, VisitRules) e lui lo vede. Restituisce cosa fa
## adesso il padrone, una volta per gradino.
static func step(owner: NpcMind, aw: Awareness, in_yard: bool, delta_hours: float, now: float) -> Event:
	if not in_yard or not aw.detected or VisitRules.knocked_recently(owner, aw.target_id, now):
		# fuori dal cortile il conto cala: passarci davanti più volte non si somma, e chi
		# ha appena bussato sta aspettando alla porta
		aw.loiter_hours = maxf(minf(aw.loiter_hours, 0.0), aw.loiter_hours - delta_hours * COOL_FACTOR)
		if aw.loiter_seen_hour >= 0.0 and now - aw.loiter_seen_hour > FORGET_HOURS:
			aw.loiter_hours = 0.0
			aw.loiter_stage = Stage.NONE
			aw.loiter_seen_hour = -1.0
		return Event.NONE
	var who := aw.target_id
	aw.loiter_seen_hour = now
	# un ospite, o uno di casa, può stare dove vuole
	if VisitRules.is_guest(owner, who, now) or (owner.trust_for(who) >= VisitRules.WELCOME_TRUST and owner.hostility_toward(who) == Hostility.Level.NONE):
		return Event.NONE
	aw.loiter_hours += delta_hours * (NIGHT_FACTOR if VisitRules.is_night(now) else 1.0)
	var calm := owner.hostility_toward(who) == Hostility.Level.NONE
	if calm and owner.regard_for(who) >= FRIENDLY:
		if aw.loiter_stage == Stage.NONE and aw.loiter_hours >= ASK_AFTER:
			aw.loiter_stage = Stage.GREETED
			return Event.GREET
		return Event.NONE
	var rel := owner.relationship_with(who)
	match aw.loiter_stage:
		Stage.NONE, Stage.GREETED:
			if aw.loiter_hours >= ASK_AFTER:
				aw.loiter_stage = Stage.ASKED
				rel.add_suspicion(ASK_SUSPICION)
				return Event.ASK
		Stage.ASKED:
			if aw.loiter_hours >= SEND_AWAY_AFTER:
				aw.loiter_stage = Stage.SENT_AWAY
				Hostility.raise(rel, Hostility.Level.SUSPICIOUS)
				return Event.SEND_AWAY
		Stage.SENT_AWAY:
			if aw.loiter_hours >= WARN_AFTER:
				aw.loiter_stage = Stage.WARNED
				Hostility.raise(rel, Hostility.Level.WARNING)
				return Event.WARN
	return Event.NONE
