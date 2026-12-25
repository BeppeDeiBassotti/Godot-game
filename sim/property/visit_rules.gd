class_name VisitRules
extends RefCounted
## Visite in casa d'altri: bussare, essere fatti entrare, entrare senza permesso.
## Regole pure (R1, R11); lo stato vive nella mente del padrone di casa:
## `NpcMind.knocks` (id -> ora dell'ultima bussata) e `NpcMind.guests`
## (id -> fino a che ora è suo ospite). Vedi docs/schede/01_proprieta_allerta_fiducia.md.
##
## - Chi bussa fa venire il padrone alla porta (se è in casa e sveglio) e gli chiede
##   di entrare: decide fiducia, affetto, carattere, ora e cosa sa di te (decide()).
## - Chi entra senza bussare e senza invito, se il padrone lo vede, lo mette in
##   allarme (on_intruder()): meno fiducia, sospetto o avvertimento secondo il
##   carattere, e per un giorno la porta resta chiusa a chiave.

enum Answer { LET_IN, REFUSE }
enum Intrusion { WELCOME, GUEST, ALARMED }
## Come risponde chi sente bussare: nessuno, uno che è dentro viene ad aprire, uno che è
## fuori lì vicino (in giardino, nell'orto) chiama da dov'è e viene incontro.
enum Reply { NOBODY, OPENS, CALLS }
## Dov'è il padrone di casa quando alla porta viene un altro di famiglia.
enum Whereabouts { HERE, OUTSIDE, ASLEEP, AWAY }

## Fin dove, da fuori, uno di casa sente bussare alla sua porta e risponde (metri).
const CALL_METERS := 22.0
## Dopo il sì la porta resta aperta per chi è stato invitato: secondi reali al massimo.
const HOLD_SECONDS := 60.0
## Se l'invitato si allontana più di così, il padrone richiude.
const HOLD_LEAVE_METERS := 12.0
## Passata la soglia di tanto (metri), l'invitato è entrato: la porta si può richiudere.
const ENTERED_METERS := 1.3

## Per quante ore di gioco dura l'invito dopo essere stati fatti entrare.
const GUEST_HOURS := 3.0
## Una bussata vale per "ha bussato" per quest'ore (poi è come non averlo fatto).
const KNOCK_HOURS := 0.5
## Sopra questa fiducia sei di casa: puoi entrare anche senza bussare.
const WELCOME_TRUST := 60.0
## Punteggio minimo per farti entrare (vedi entry_score()).
const LET_IN_AT := 0.0
## Di sera e di notte si apre meno volentieri.
const NIGHT_PENALTY := 40.0
## Chi ha la fama di ladro non entra.
const THIEF_PENALTY := 60.0
## Ogni volta che ti ha trovato in casa senza permesso.
const INTRUSION_PENALTY := 15.0
## Cosa perde chi ti trova in casa senza permesso.
const INTRUDER_AFFECTION := -5.0
const INTRUDER_TRUST := -10.0
## Ancora peggio se avevi bussato e ti aveva detto di no.
const REFUSED_EXTRA_TRUST := -10.0
## Rabbia per l'intrusione (si somma a Hostility.anger()).
const INTRUSION_ANGER := -20.0
## Dopo un'intrusione tiene la porta chiusa a chiave per un giorno.
const CAUTION_HOURS := 24.0

## Battute di ripiego (situazioni di frasario tra parentesi).
const LINES := {
	&"porta_entra": "Prego, entra pure.",
	&"porta_rifiuta": "Non è il momento. Arrivederci.",
	&"porta_ostile": "Vattene, non apro a gente come te!",
	&"porta_chiede": "Sì? Chi è?",
	&"porta_fuori": "Ehi! Sono qua fuori!",
	&"porta_apro": "<<Venga, le|Vieni, ti>> apro io.",
	# apre uno di famiglia al posto del padrone e dice dov'è (DoorTalk)
	&"porta_altro_fuori": "{chi} è qua fuori.",
	&"porta_altro_dorme": "{chi} dorme.",
	&"porta_altro_posto": "{chi} non c'è. Sarà {luogo}.",
	&"porta_altro_via": "{chi} non c'è.",
	&"intruso": "Ehi! Chi <<le|ti>> ha fatto entrare in casa mia?",
	&"intruso_amico": "Oh, sei tu. Entra pure, fai come a casa tua.",
}


static func is_night(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	return h >= 21.0 or h < 7.0


## Ha bussato da poco?
static func knocked_recently(owner: NpcMind, visitor_id: StringName, now: float) -> bool:
	return owner.knocks.has(visitor_id) and now - float(owner.knocks[visitor_id]) <= KNOCK_HOURS


## È suo ospite adesso?
static func is_guest(owner: NpcMind, visitor_id: StringName, now: float) -> bool:
	return owner.guests.has(visitor_id) and now <= float(owner.guests[visitor_id])


## Qualcuno bussa alla porta di `owner`.
static func knock(owner: NpcMind, visitor_id: StringName, now: float) -> void:
	owner.knocks[visitor_id] = now


## Il padrone viene ad aprire? Solo se è in casa, sveglio e non scappa da te.
static func comes_to_door(owner: NpcMind, visitor_id: StringName, at_home: bool) -> bool:
	return at_home and not owner.is_asleep() and owner.hostility_toward(visitor_id) != Hostility.Level.FLEEING


## Chi risponde a una bussata. `people`: quelli di casa, il padrone per primo, ognuno
## {"id", "inside" (tra i muri di casa), "awake", "distance" (metri dalla porta)}.
## Chi è dentro e sveglio viene ad aprire (il padrone, se c'è, prima degli altri); se
## dentro non c'è nessuno sveglio risponde il più vicino tra quelli fuori entro
## CALL_METERS, che non rientra per aprire: chiama da dov'è. Restituisce {"id", "reply"}.
static func who_answers(people: Array[Dictionary]) -> Dictionary:
	for p in people:
		if bool(p.get("awake", false)) and bool(p.get("inside", false)):
			return {"id": p["id"], "reply": Reply.OPENS}
	var best := {"id": &"", "reply": Reply.NOBODY}
	var best_distance := CALL_METERS
	for p in people:
		if bool(p.get("awake", false)) and float(p.get("distance", INF)) <= best_distance:
			best_distance = float(p["distance"])
			best = {"id": p["id"], "reply": Reply.CALLS}
	return best


## Dov'è il padrone per chi apre al posto suo: in casa che dorme, qua fuori, o via.
static func whereabouts(inside: bool, asleep: bool, distance: float) -> Whereabouts:
	if inside:
		return Whereabouts.ASLEEP if asleep else Whereabouts.HERE
	return Whereabouts.OUTSIDE if distance <= CALL_METERS and not asleep else Whereabouts.AWAY


## La porta tenuta aperta per l'invitato si può lasciare andare? Sì quando è entrato
## (`inside_by`: metri oltre la soglia, negativi se è ancora fuori), quando se n'è andato
## o quando è passato troppo tempo.
static func hold_over(inside_by: float, distance: float, seconds_left: float) -> bool:
	return inside_by >= ENTERED_METERS or distance > HOLD_LEAVE_METERS or seconds_left <= 0.0


## Quanto ha voglia di farti entrare: fiducia e affetto verso di te, socievolezza
## e fiducia di carattere, meno la notte, la fama di ladro e le intrusioni passate.
static func entry_score(owner: NpcMind, visitor_id: StringName, hour: float) -> float:
	var p := owner.personality if owner.personality != null else Personality.new()
	var score := owner.trust_for(visitor_id) + owner.regard_for(visitor_id) * 0.5 \
		+ (p.sociability - 50.0) * 0.6 + (p.trust - 50.0) * 0.3
	if is_night(hour):
		score -= NIGHT_PENALTY
	var rel: Relationship = owner.relationships.get(visitor_id)
	if rel != null:
		if rel.has_tag(&"thief") or rel.has_tag(&"suspected_thief"):
			score -= THIEF_PENALTY
		score -= rel.intrusions * INTRUSION_PENALTY
	return score


## Gli chiedi di entrare: ti fa entrare o no.
static func decide(owner: NpcMind, visitor_id: StringName, hour: float) -> Answer:
	var level := owner.hostility_toward(visitor_id)
	if level in [Hostility.Level.WARNING, Hostility.Level.HOSTILE, Hostility.Level.FLEEING, Hostility.Level.ATTACKING]:
		return Answer.REFUSE
	return Answer.LET_IN if entry_score(owner, visitor_id, hour) >= LET_IN_AT else Answer.REFUSE


## Ti fa entrare: per GUEST_HOURS sei suo ospite.
static func invite(owner: NpcMind, visitor_id: StringName, now: float) -> void:
	owner.guests[visitor_id] = now + GUEST_HOURS


## Ti ha detto di no alla porta.
static func refuse(owner: NpcMind, visitor_id: StringName) -> void:
	owner.relationship_with(visitor_id).add_tag(&"refused_at_door")
	owner.guests.erase(visitor_id)


## Battuta per la risposta alla porta.
static func answer_situation(owner: NpcMind, visitor_id: StringName, answer: Answer) -> StringName:
	if answer == Answer.LET_IN:
		return &"porta_entra"
	return &"porta_ostile" if owner.hostility_toward(visitor_id) != Hostility.Level.NONE else &"porta_rifiuta"


## Il padrone ti vede in casa sua per la prima volta in questa visita.
## Ospite o amico: niente. Altrimenti si allarma secondo il carattere. `warned` = l'aveva
## già ripreso (RoomRules.step): non conta più che fosse ospite; `extra_anger` viene dalla stanza.
static func on_intruder(owner: NpcMind, intruder_id: StringName, now: float, extra_anger := 0.0, warned := false) -> Intrusion:
	if not warned and is_guest(owner, intruder_id, now):
		return Intrusion.GUEST
	if not warned and owner.trust_for(intruder_id) >= WELCOME_TRUST and owner.hostility_toward(intruder_id) == Hostility.Level.NONE:
		return Intrusion.WELCOME
	var rel := owner.relationship_with(intruder_id)
	var was_refused := rel.has_tag(&"refused_at_door")
	rel.adjust(INTRUDER_AFFECTION, INTRUDER_TRUST + (REFUSED_EXTRA_TRUST if was_refused else 0.0))
	rel.intrusions += 1
	rel.add_tag(&"intruder")
	# Bussare e poi entrare lo stesso, o farlo di nuovo, è peggio.
	var extra := INTRUSION_ANGER + (20.0 if was_refused else 0.0) + (rel.intrusions - 1) * 15.0 + extra_anger
	# la prima volta al più avverte; da recidivo (o già colto a rubare) diventa ostile
	var level := Hostility.reaction_to_theft(owner.personality, rel.affection, rel.thefts_seen + rel.intrusions - 1, extra)
	if level == Hostility.Level.FLEEING:
		level = Hostility.Level.SUSPICIOUS  # in casa sua non scappa: ti tiene d'occhio
	Hostility.raise(rel, level)
	owner.awareness_of(intruder_id).alert(1.0)
	if owner.household != null:
		owner.household.become_cautious(CAUTION_HOURS)
	return Intrusion.ALARMED
