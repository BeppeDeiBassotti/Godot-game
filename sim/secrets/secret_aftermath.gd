class_name SecretAftermath
extends RefCounted
## Quando un segreto esce (scheda 18, sezione 7, passo S6). Due cose:
## - il padrone viene a sapere che il giocatore aveva promesso di tacere e ha parlato;
## - quando lo sanno tutti (SecretRules.PUBLIC) scattano, una volta sola, le voci
##   dell'elenco `Secret.aftermath`. Ogni voce è una funzione piccola che usa una porta
##   che c'è già (umore, agenda, impegni nascosti, legami). Le voci non ancora fatte
##   non si segnano: scatteranno quando ci saranno, anche su una partita vecchia.

## Le voci che questo file sa eseguire.
const RELIEF := &"sollievo"
const SHAME := &"vergogna"
const STOPS := &"smette"
const BREAKUP := &"rompe_coppia"
const JUSTICE := &"giustizia"
const JEALOUSY := &"gelosia"
const DENIES := &"nega_per_sempre"
const REMEDY := &"rimedia"
const SCENE := &"scena"
## Deciso dall'utente il 06/12: chi ha un posto (appuntato, parroco, medico, maestra) lo
## tiene, ma il paese lo stima molto meno e gli dà meno retta.
const DISCREDIT := &"perde_posto"
const DONE: Array[StringName] = [RELIEF, SHAME, STOPS, BREAKUP, JUSTICE, JEALOUSY, DENIES, REMEDY, SCENE, DISCREDIT]

## Voce di SecretBook.fired: il padrone ha saputo della promessa rotta.
const BETRAYED := &"tradito"
## Da quanta esposizione il padrone capisce che la cosa gira.
const NOTICED_AT := SecretRules.BURIED

## Il pensiero: sa che il giocatore sa, gli ha promesso di tacere, lo ricatta.
const WORRY_KNOWN := 0.5
const WORRY_PROMISED := 0.2
const WORRY_BLACKMAIL := 0.9
## Punti di umore tolti a ogni ora a chi è in pensiero al massimo (l'umore svanisce di
## AgentState.MOOD_FADE all'ora: così si assesta, non precipita).
const WORRY_MOOD := 3.0
## Da quanto pensiero sospende l'attività nascosta.
const SUSPEND_AT := 0.3
## Da quanto pensiero fa sparire le prove non ancora trovate; le voci in SecretBook.fired.
const HIDE_AT := 0.3
const HIDDEN := &"prove_nascoste"
const GONE_PREFIX := "sparito:"
## Umore: il peso che se ne va, e la vergogna.
const RELIEF_MOOD := 10.0
const SHAME_MOOD := -12.0
## La gelosia del marito o della moglie: stima, fiducia, umore.
const JEALOUS_AFFECTION := -20.0
const JEALOUS_TRUST := -30.0
const JEALOUS_MOOD := -10.0
## Lo screditato: quanto perde presso ogni abitante (stima, fiducia), e il suo umore.
const DISCREDIT_AFFECTION := -15.0
const DISCREDIT_TRUST := -35.0
const DISCREDIT_MOOD := -10.0
## Giorni chiuso in casa.
const SHAME_DAYS := 3
## Chiave in NpcMind.covert (si salva con le attività nascoste).
const SHAME_KEY := "vergogna"
## "Per sempre", in giorni di gioco.
const FOREVER := 1000000


## Quanto il padrone è in pensiero per questo segreto, 0..1: quanto è uscito in paese,
## e cosa sa che il giocatore sa (`admitted`: gliel'ha ammesso o c'è un patto). Una
## promessa mantenuta tranquillizza, un ricatto no. Quando ormai lo sanno tutti e le
## conseguenze sono scattate non c'è più niente da temere.
static func worry(book: SecretBook, secret: Secret, owner_id: StringName, exposure: float, admitted: bool) -> float:
	if exposure >= SecretRules.PUBLIC:
		return 0.0
	var risk := exposure / SecretRules.PUBLIC
	var pact: Dictionary = book.pacts.get(SecretTalk.pact_key(secret, owner_id), {})
	var kind := String(pact.get("kind", ""))
	if kind == SecretTalk.PACT_BLACKMAIL or pact.has("broken"):
		risk = maxf(risk, WORRY_BLACKMAIL)
	elif kind == SecretTalk.PACT_SILENCE:
		risk = maxf(risk, WORRY_PROMISED)
	elif admitted:
		risk = maxf(risk, WORRY_KNOWN)
	return clampf(risk, 0.0, 1.0) * clampf(secret.stake / 100.0, 0.0, 1.0)


## A ogni ora: il pensiero pesa sull'umore, e chi è molto in pensiero sospende la sua
## attività nascosta finché dura (CovertRules.is_wary). Restituisce il pensiero.
static func fret(book: SecretBook, secret: Secret, minds: Dictionary, exposure: float, admitted: bool, day: int) -> float:
	var top := 0.0
	for id: StringName in secret.holders():
		var m: NpcMind = minds.get(id)
		if m == null or m.is_dead():
			continue
		var w := worry(book, secret, id, exposure, admitted and id == secret.owner_id)
		top = maxf(top, w)
		if w <= 0.0:
			continue
		m.agent.add_mood(-WORRY_MOOD * w)
		if w >= SUSPEND_AT:
			var row: Dictionary = m.covert.get(String(secret.id), {"scares": 0, "wary_until": 0})
			row["wary_until"] = maxi(int(row["wary_until"]), day + 1)
			m.covert[String(secret.id)] = row
	return top


## Chi è in pensiero fa sparire le prove che il giocatore non ha ancora trovato (le cose
## da guardare, Clue PLACE con `proof`): una volta sola per segreto. Chi gliel'ha messo
## davanti troppo presto, la prova non la trova più. Restituisce le cose sparite.
static func hide_evidence(book: SecretBook, secret: Secret, knowledge: PlayerKnowledge, fretting: float) -> Array[StringName]:
	var gone: Array[StringName] = []
	if fretting < HIDE_AT or book.has_fired(secret.id, HIDDEN):
		return gone
	book.fire(secret.id, HIDDEN)
	for c in secret.clues:
		if c.kind == Clue.Kind.PLACE and c.proof and not knowledge.has_clue(c.id):
			book.fire(secret.id, StringName(GONE_PREFIX + String(c.ref)))
			gone.append(c.ref)
	return gone


## Questa cosa da guardare non c'è più: il padrone l'ha fatta sparire.
static func is_gone(book: SecretBook, thing: StringName) -> bool:
	var entry := StringName(GONE_PREFIX + String(thing))
	for id: StringName in book.fired:
		if (book.fired[id] as Array).has(entry):
			return true
	return false


## Il padrone scopre che il giocatore ha rotto la promessa del silenzio: restituisce il
## fatto da riferire a lui (RumorBus.report), una volta sola; null se non c'è niente.
static func betrayal(book: SecretBook, secret: Secret, owner: NpcMind, exposure: float, now: float) -> Memory:
	if owner == null or exposure < NOTICED_AT:
		return null
	var pact: Dictionary = book.pacts.get(SecretTalk.pact_key(secret, owner.npc_id), {})
	if not pact.has("broken") or not book.fire(secret.id, BETRAYED):
		return null
	var m := Memory.new()
	m.subject = AgentState.PLAYER_ID
	m.verb = SecretTalk.VERB_BETRAYED
	m.object = owner.npc_id
	m.emotional_weight = SecretTalk.WEIGHT_BETRAYED
	m.origin = owner.npc_id
	m.game_time = now
	return m


## Le conseguenze di un segreto di dominio pubblico. Restituisce le voci scattate ora.
static func check(book: SecretBook, secret: Secret, minds: Dictionary, exposure: float, now: float, day: int) -> Array[StringName]:
	var fired: Array[StringName] = []
	var owner: NpcMind = minds.get(secret.owner_id)
	if owner == null or exposure < SecretRules.PUBLIC:
		return fired
	for entry in secret.aftermath:
		if not DONE.has(entry) or not book.fire(secret.id, entry):
			continue
		fired.append(entry)
		match entry:
			RELIEF:
				owner.agent.add_mood(RELIEF_MOOD)
			SHAME:
				owner.agent.add_mood(SHAME_MOOD)
				owner.covert[SHAME_KEY] = {"scares": 0, "wary_until": day + SHAME_DAYS}
			STOPS:
				for id: StringName in secret.holders():
					var m: NpcMind = minds.get(id)
					if m != null:
						m.covert[String(secret.id)] = {"scares": 0, "wary_until": FOREVER}
			BREAKUP:
				_break_up(owner, minds, now)
			JEALOUSY:
				_jealous(owner, minds, now)
			REMEDY:
				_make_amends(secret, minds)
			DISCREDIT:
				_discredit(owner, secret, minds)
	return fired


## È chiuso in casa per la vergogna.
static func is_ashamed(mind: NpcMind, day: int) -> bool:
	return day <= int((mind.covert.get(SHAME_KEY, {}) as Dictionary).get("wary_until", 0))


## Dopo aver fatto l'agenda del giorno: chi si vergogna lascia perdere gli impegni
## fuori casa che non sono il suo lavoro.
static func after_plan(mind: NpcMind, day: int) -> void:
	if not is_ashamed(mind, day):
		return
	for e in mind.agenda.entries:
		if e["outcome"] != "PENDING" or int(e["day"]) != day:
			continue
		var place := _place_of(mind, e)
		if place != &"" and place != mind.home_place and not mind.workplaces.has(place):
			e["outcome"] = CovertRules.GIVEN_UP


static func _place_of(mind: NpcMind, entry: Dictionary) -> StringName:
	var ids: Array = entry.get("actions", [])
	if ids.is_empty():
		return &""
	for a in mind.actions:
		if a != null and String(a.id) == String(ids[0]):
			return a.target_place
	return &""


## Il marito o la moglie lo viene a sapere e se ne va (Bonds.left da tutte e due le parti).
static func _break_up(owner: NpcMind, minds: Dictionary, now: float) -> void:
	var partner_id := Bonds.partner_of(owner)
	var partner: NpcMind = minds.get(partner_id)
	if partner == null:
		return
	Bonds.left(owner, partner_id, now)
	Bonds.left(partner, owner.npc_id, now)


## Il marito o la moglie lo viene a sapere e gliela fa pagare: muso lungo, fiducia giù,
## secondo quanto è geloso di carattere (CharacterTraits.jealousy). Resta insieme.
static func _jealous(owner: NpcMind, minds: Dictionary, now: float) -> void:
	var partner: NpcMind = minds.get(Bonds.partner_of(owner))
	if partner == null or partner.is_dead():
		return
	var f := maxf(CharacterTraits.jealousy(partner.personality), 0.5)
	partner.relationship_with(owner.npc_id).adjust_lasting(JEALOUS_AFFECTION * f, JEALOUS_TRUST * f)
	partner.agent.add_mood(JEALOUS_MOOD * f)
	ReactionRules.react(partner, Reaction.Kind.ANGER, owner.npc_id, now)


## Va a chiedere scusa a tutti quelli che lo sanno: ognuno accetta le scuse secondo il
## suo carattere e la gravità (MindMemory.accept_apology, la porta delle scuse).
## Restituisce quanti l'hanno ascoltato. La voce `scena` invece non fa niente qui: chi
## chiama `check` la legge tra le voci scattate e avvisa il regista (DirectorLogic.notable).
static func _make_amends(secret: Secret, minds: Dictionary) -> int:
	var heard := 0
	for id in SecretRules.believers(secret, minds):
		var m: NpcMind = minds[id]
		if not m.is_dead() and MindMemory.accept_apology(m, m.memory.find_by_key(secret.fact_key())):
			heard += 1
	return heard


## Resta al suo posto, ma screditato: tutti gli abitanti fuori dal segreto lo stimano
## meno e soprattutto si fidano meno (alla sua parola credono di meno, da lui vanno
## meno volentieri: lo decide la stima, come per tutto il resto).
static func _discredit(owner: NpcMind, secret: Secret, minds: Dictionary) -> void:
	var inside := secret.holders()
	for id: StringName in minds:
		var m: NpcMind = minds[id]
		if id == owner.npc_id or inside.has(id) or m.is_dead():
			continue
		m.relationship_with(owner.npc_id).adjust_lasting(DISCREDIT_AFFECTION, DISCREDIT_TRUST)
	owner.agent.add_mood(DISCREDIT_MOOD)


## Ormai lo sanno tutti, e lui continua a dire che non è vero: non lo ammetterà mai.
static func denies_forever(book: SecretBook, secret: Secret) -> bool:
	return book.has_fired(secret.id, DENIES)


## Per F3.
static func describe(book: SecretBook, secret: Secret) -> String:
	var rows: Array = book.fired.get(secret.id, [])
	return "" if rows.is_empty() else "conseguenze: %s" % ", ".join(rows.map(func(r: Variant) -> String: return String(r)))
