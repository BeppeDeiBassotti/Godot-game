class_name RoomRules
extends RefCounted
## Chi può stare in quale stanza, e cosa fa il padrone quando vede uno dove non deve
## (regole pure). Una casa non è più un blocco solo: ogni stanza ha il suo livello
## (RoomInfo.Access), e la stessa persona può essere benvenuta in cucina e fuori posto
## in camera.
##
## - "Essere in casa di qualcuno" vuol dire stare tra i muri, in una stanza riservata
##   (is_in_house()). Il cortile e l'orto NON sono casa: lì vale YardRules, che al più
##   fa venire il padrone a chiedere cosa ci fai (decisione dell'utente, 05/12/2026).
## - Niente è vietato e tutto ha conseguenze proporzionate: il padrone prima ti rimanda
##   di là, poi chiede, poi ti mette alla porta, e solo se resti diventa un'intrusione
##   (step()). Fa eccezione la stanza proibita, dove basta farsi vedere.
## - Vale per chiunque, per id: anche un abitante in casa d'un altro.
##
## Lo stato (RoomWatch) vive nella mente di chi guarda. Chi chiama dice solo se in
## questo momento lo vede lì. Vedi docs/schede/20_case_e_stanze.md.

## Come sta `who` in questa stanza agli occhi di chi è di casa.
enum Verdict {
	FREE,           ## all'aperto o in un posto pubblico aperto: non c'è niente da dire
	WELCOME,        ## è di casa, o tanto fidato da poterci stare
	GUEST,          ## è stato fatto entrare, e questa stanza è per gli ospiti
	OUT_OF_BOUNDS,  ## è un ospite, ma si è infilato dove l'invito non arriva
	INTRUDER,       ## è in casa senza che nessuno l'abbia fatto entrare
	FORBIDDEN,      ## è nella stanza dove non entra nessuno
}
## Cosa fa adesso il padrone (step()), una volta per gradino.
enum Event { NONE, REDIRECT, ASK, ORDER_OUT, OFFENSE }
## Cosa gli ha già detto (RoomWatch.stage).
enum Stage { NONE, REDIRECTED, ASKED, ORDERED, OFFENDED }

## Fiducia del padrone da cui uno può stare nelle stanze private senza essere di casa.
const PRIVATE_TRUST := 75.0
## Un ospite con questa fiducia può seguire il padrone anche in una stanza privata.
const PRIVATE_GUEST_TRUST := 45.0
## Fiducia per aprire un mobile nelle stanze degli ospiti (la credenza) e in quelle
## private (il comodino), se nelle stanze ci si può stare.
const OPEN_GUESTS_TRUST := 50.0
const OPEN_PRIVATE_TRUST := 80.0

## Dopo quante ore di gioco passate lì sotto i suoi occhi scatta ogni gradino
## (un secondo vero = 1/150 di ora). -1 = quel gradino si salta.
## Ordine: [rimanda di là, chiede, mette alla porta, intrusione].
const GRACE := {
	Verdict.OUT_OF_BOUNDS: [0.02, 0.10, 0.20, 0.35],
	Verdict.INTRUDER: [-1.0, 0.0, 0.08, 0.20],
	Verdict.FORBIDDEN: [-1.0, -1.0, -1.0, 0.0],
}
## Un intruso di notte, o in una stanza privata: niente domande, subito alla porta.
const GRACE_SERIOUS: Array = [-1.0, -1.0, 0.0, 0.07]
## Pazienza: chi ti stima aspetta di più, con un recidivo si fa in fretta.
const FRIENDLY := 15.0
const FRIENDLY_PATIENCE := 1.5
const REPEAT_PATIENCE := 0.5
## Fuori dalla stanza il conto cala a questa velocità (per ora passata).
const COOL_FACTOR := 2.0
## Dopo queste ore senza vederti fuori posto ricomincia da capo.
const FORGET_HOURS := 3.0
## Sospetto di chi chiede.
const ASK_SUSPICION := 8.0

## Rabbia in più per l'intrusione (si somma a Hostility.anger(), come VisitRules.INTRUSION_ANGER):
## nella stanza degli ospiti di giorno la prima volta è poco, in camera o di notte di più.
const ANGER_GUESTS := -20.0
const ANGER_PRIVATE := 0.0
const ANGER_NIGHT := 15.0
const ANGER_FORBIDDEN := 25.0

## I fatti che ne nascono (ricordi, RumorBus.report()). I gradi
## sono in Offense.GRADES.
const VERB_ENTERED := &"entered_home"
const VERB_SNOOPED := &"snooped_room"
const VERB_FORBIDDEN := &"entered_forbidden"

## Battute di ripiego (situazioni di frasario facoltative, stesso id). `{stanza}` è il
## nome della stanza.
const LINES := {
	&"stanza_di_la_no": "[[Ehi, di là no. <<Resti|Resta>> qui.|No no, lì non c'è niente da vedere. <<Torni|Torna>> di qua.]]",
	&"stanza_chiede": "[[Cosa <<cerca|cerchi>> lì dentro?|Si può sapere cosa ci <<fa|fai>> in {stanza}?]]",
	&"stanza_fuori": "[[Adesso basta. Fuori da casa mia.|<<Esca|Esci>>. Subito.]]",
	&"stanza_proibita": "[[Lì non ci entra nessuno! Fuori!|Chi <<le|ti>> ha detto di entrare lì? Via!]]",
	&"stanza_basta": "[[<<L'ho avvisata|Ti ho avvisato>>. Questa me la ricordo.|Fuori! E non <<si faccia|farti>> più vedere qui dentro!]]",
}


## Il livello che vale adesso. Una stanza pubblica chiusa (fuori orario, o bottega senza
## nessuno al banco: `open_now` false) se ha un padrone diventa privata, se non ne ha
## resta di tutti. Di notte le stanze degli ospiti valgono come private.
static func effective_access(room: RoomInfo, hour: float, open_now := true) -> RoomInfo.Access:
	match room.access:
		RoomInfo.Access.PUBLIC:
			if room.owner_id != &"" and not (open_now and room.is_open(hour)):
				return RoomInfo.Access.PRIVATE
		RoomInfo.Access.GUESTS:
			if VisitRules.is_night(hour):
				return RoomInfo.Access.PRIVATE
	return room.access


## La sola definizione di "sei in casa d'altri": al chiuso, in una stanza con un padrone
## che adesso è riservata. Cortili e orti no, botteghe e uffici aperti no.
static func is_in_house(room: RoomInfo, hour: float, open_now := true) -> bool:
	if room == null or room.outdoor or room.owner_id == &"":
		return false
	return effective_access(room, hour, open_now) >= RoomInfo.Access.GUESTS


## È di casa in questa stanza? Il padrone, chi è scritto tra i `keepers`, e chi abita
## nella stessa casa (`household`); nella stanza proibita chi abita lì non basta.
static func belongs(who: StringName, room: RoomInfo, household: Household = null) -> bool:
	if who == &"":
		return false
	if who == room.owner_id or who in room.keepers:
		return true
	if room.access == RoomInfo.Access.FORBIDDEN:
		return false
	return household != null and household.has_member(who)


## Come sta `who` in `room` agli occhi di `host` (uno di casa). `household` è la casa
## di `host`; `open_now` dice se la bottega o l'ufficio adesso è aperto davvero.
static func verdict(host: NpcMind, who: StringName, room: RoomInfo, now: float, household: Household = null, open_now := true) -> Verdict:
	if room == null:
		return Verdict.FREE
	var access := effective_access(room, now, open_now)
	if access <= RoomInfo.Access.PUBLIC:
		return Verdict.FREE
	if belongs(who, room, household):
		return Verdict.WELCOME
	if access == RoomInfo.Access.FORBIDDEN:
		return Verdict.FORBIDDEN
	var calm := Hostility.rank(host.hostility_toward(who)) < Hostility.rank(Hostility.Level.WARNING)
	if not calm:
		return Verdict.INTRUDER
	var trust := host.trust_for(who)
	var guest := VisitRules.is_guest(host, who, now)
	if access == RoomInfo.Access.GUESTS:
		if guest:
			return Verdict.GUEST
		return Verdict.WELCOME if trust >= VisitRules.WELCOME_TRUST else Verdict.INTRUDER
	# stanza privata (o stanza degli ospiti di notte, o bottega chiusa)
	if trust >= PRIVATE_TRUST:
		return Verdict.WELCOME
	if guest:
		# invitato di sera: nella stanza degli ospiti resta un ospite finché dura l'invito
		if room.access == RoomInfo.Access.GUESTS:
			return Verdict.GUEST
		return Verdict.GUEST if trust >= PRIVATE_GUEST_TRUST else Verdict.OUT_OF_BOUNDS
	return Verdict.INTRUDER


## Un cliente che da una bottega o da un ufficio aperti si infila nel retro non è uno
## entrato in casa di nascosto: è fuori posto, e il padrone comincia col rimandarlo di
## qua. `public_open` = nello stesso edificio c'è adesso un locale aperto a tutti.
static func from_counter(host: NpcMind, who: StringName, v: Verdict, room: RoomInfo, public_open: bool) -> Verdict:
	if v != Verdict.INTRUDER or not public_open or room.storey != 0 or room.access != RoomInfo.Access.PRIVATE:
		return v
	if Hostility.rank(host.hostility_toward(who)) >= Hostility.rank(Hostility.Level.WARNING):
		return v
	return Verdict.OUT_OF_BOUNDS


## Può starci senza che nessuno abbia da ridire?
static func allowed(v: Verdict) -> bool:
	return v == Verdict.FREE or v == Verdict.WELCOME or v == Verdict.GUEST


## Può aprire un mobile di questa stanza senza che sia frugare? Chi è di casa sì; gli
## altri solo se possono stare nella stanza e il padrone si fida abbastanza.
static func may_open(host: NpcMind, who: StringName, room: RoomInfo, now: float, household: Household = null, open_now := true) -> bool:
	if room == null:
		return true
	if belongs(who, room, household):
		return true
	if not allowed(verdict(host, who, room, now, household, open_now)):
		return false
	match effective_access(room, now, open_now):
		RoomInfo.Access.OPEN, RoomInfo.Access.PUBLIC:
			# la roba in bottega o in cortile ha comunque un padrone: decide Ownership
			return room.owner_id == &""
		RoomInfo.Access.GUESTS:
			return host.trust_for(who) >= OPEN_GUESTS_TRUST
		RoomInfo.Access.PRIVATE:
			return host.trust_for(who) >= OPEN_PRIVATE_TRUST
	return false


## È un'intrusione seria (niente domande)? Di notte, o in una stanza privata di suo.
static func is_serious(v: Verdict, room: RoomInfo, hour: float) -> bool:
	if v == Verdict.FORBIDDEN:
		return true
	return v == Verdict.INTRUDER and (VisitRules.is_night(hour) or room.access >= RoomInfo.Access.PRIVATE)


## Rabbia in più da passare a Hostility quando l'intrusione scatta.
static func anger_extra(v: Verdict, room: RoomInfo, hour: float) -> float:
	match v:
		Verdict.FORBIDDEN:
			return ANGER_FORBIDDEN
		Verdict.INTRUDER, Verdict.OUT_OF_BOUNDS:
			var a := ANGER_PRIVATE if room.access >= RoomInfo.Access.PRIVATE else ANGER_GUESTS
			return a + (ANGER_NIGHT if VisitRules.is_night(hour) else 0.0)
	return 0.0


## Il fatto che resta (verbo del ricordo) quando l'intrusione scatta.
static func offense_verb(v: Verdict) -> StringName:
	match v:
		Verdict.FORBIDDEN:
			return VERB_FORBIDDEN
		Verdict.OUT_OF_BOUNDS:
			return VERB_SNOOPED
		Verdict.INTRUDER:
			return VERB_ENTERED
	return &""


## Quanta pazienza ha `host` con `who` (moltiplica i tempi di GRACE): il carattere
## (chi si fida e chi è socievole aspetta di più), la stima, le volte precedenti.
## `alert_patience` viene dall'allerta (Alertness.patience_factor(): in guardia = meno).
static func patience(host: NpcMind, who: StringName, alert_patience := 1.0) -> float:
	var p := host.personality if host.personality != null else Personality.new()
	var f := lerpf(0.6, 1.4, (p.trust * 0.6 + p.sociability * 0.4) / 100.0)
	if host.regard_for(who) >= FRIENDLY:
		f *= FRIENDLY_PATIENCE
	var rel: Relationship = host.relationships.get(who)
	if rel != null and rel.intrusions > 0:
		f *= REPEAT_PATIENCE
	return f * alert_patience


## Le quattro soglie (ore di gioco) per questo caso, già scalate dalla pazienza.
static func thresholds(v: Verdict, room: RoomInfo, hour: float, patience_factor := 1.0) -> Array[float]:
	var base: Array = GRACE_SERIOUS if (v == Verdict.INTRUDER and is_serious(v, room, hour)) else GRACE.get(v, [])
	var out: Array[float] = []
	for t: float in base:
		out.append(t * patience_factor if t > 0.0 else t)
	return out


## Un passo. `v` è il giudizio di adesso (verdict()), `seen` = in questo momento `host`
## lo vede lì. Restituisce cosa fa adesso il padrone, una volta per gradino; gli effetti
## leggeri (sospetto, tenerlo d'occhio) li applica qui, l'intrusione vera (Event.OFFENSE)
## la applica chi chiama passando dalla porta di sempre (WorldState.report_intrusion()).
static func step(host: NpcMind, who: StringName, watch: RoomWatch, v: Verdict, room: RoomInfo, seen: bool, delta_hours: float, now: float, alert_patience := 1.0) -> Event:
	if room == null or allowed(v) or not seen:
		watch.hours = maxf(0.0, watch.hours - delta_hours * COOL_FACTOR)
		if watch.seen_hour >= 0.0 and now - watch.seen_hour > FORGET_HOURS:
			watch.reset()
		return Event.NONE
	watch.room_id = room.id
	watch.seen_hour = now
	watch.hours += delta_hours
	var at := thresholds(v, room, now, patience(host, who, alert_patience))
	if at.size() < 4:
		return Event.NONE
	# il gradino più alto già maturato che non gli ha ancora fatto
	var due := Stage.NONE
	for i in 4:
		if at[i] >= 0.0 and watch.hours >= at[i]:
			due = (i + 1) as Stage
	if due <= watch.stage:
		return Event.NONE
	watch.stage = due
	var rel := host.relationship_with(who)
	match due:
		Stage.REDIRECTED:
			return Event.REDIRECT
		Stage.ASKED:
			rel.add_suspicion(ASK_SUSPICION)
			return Event.ASK
		Stage.ORDERED:
			Hostility.raise(rel, Hostility.Level.SUSPICIOUS)
			return Event.ORDER_OUT
	return Event.OFFENSE


## La situazione di frasario per quello che il padrone fa adesso.
static func situation(event: Event, v: Verdict) -> StringName:
	match event:
		Event.REDIRECT:
			return &"stanza_di_la_no"
		Event.ASK:
			# chi non è stato fatto entrare: la battuta di VisitRules ("Chi ti ha fatto entrare?")
			return &"intruso" if v == Verdict.INTRUDER else &"stanza_chiede"
		Event.ORDER_OUT:
			return &"stanza_proibita" if v == Verdict.FORBIDDEN else &"stanza_fuori"
		Event.OFFENSE:
			return &"stanza_proibita" if v == Verdict.FORBIDDEN else &"stanza_basta"
	return &""


## La battuta di ripiego di una situazione (anche quelle prese in prestito da VisitRules).
static func fallback_line(id: StringName) -> String:
	return LINES.get(id, VisitRules.LINES.get(id, ""))


## Una riga per F3: "cucina di ernesto (per gli ospiti): ospite".
static func describe(room: RoomInfo, v: Verdict, hour: float, open_now := true) -> String:
	if room == null:
		return "all'aperto"
	var whose := " di %s" % room.owner_id if room.owner_id != &"" else ""
	var names := {Verdict.FREE: "libero", Verdict.WELCOME: "di casa", Verdict.GUEST: "ospite",
		Verdict.OUT_OF_BOUNDS: "fuori posto", Verdict.INTRUDER: "intruso", Verdict.FORBIDDEN: "proibito"}
	return "%s%s (%s): %s" % [room.title(), whose, RoomInfo.ACCESS_NAMES[effective_access(room, hour, open_now)], names[v]]
