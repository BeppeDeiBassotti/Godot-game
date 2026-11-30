class_name SocialIntentions
extends RefCounted
## Quando a un NPC viene in mente di volere qualcosa da qualcuno, quanto ci tiene e
## quando gli passa (logica pura, aiutante di NpcMind come MindMemory). Parte da tre
## cose che ci sono già: la stima (MindMemory), il carattere e come sta lui.
## Vedi docs/schede/08_intenzioni_sociali.md.
##
## Un'intenzione non comanda il corpo. Si realizza con un obiettivo che la nomina
## (GoalDefinition.intention, guardato da GoalTriggers) o pesando una scelta; chi la
## realizza chiama done().

## Sotto questa forza non gli viene in mente, e una che ci scende si spegne.
const MIN_STRENGTH := 30.0
## Quante ne tiene in testa insieme (le più forti).
const MAX_HELD := 3
## Dopo questi giorni senza averla realizzata lascia perdere...
const GIVE_UP_DAYS := 4
## ...e per questi giorni non gli torna in mente; dopo averla realizzata, per questi.
const REST_AFTER_GIVING_UP := 3
const REST_AFTER_DONE := 5

## Un bene ricevuto che fa venire voglia di ricambiare (true = solo se fatto a lui).
const THANK_VERBS := {&"comforted": true, &"gave": false}
## Quanto deve pesare ancora quel ricordo sulla stima, e punti di forza per punto.
const THANK_MIN := 4.0
const THANK_PER_POINT := 2.0
## Rancore (stima sotto zero) da cui gli viene voglia di fare qualcosa, e da cui si
## limita a starne alla larga.
const ACTIVE_GRUDGE := 25.0
const STRENGTH_PER_GRUDGE := 1.5
## Chi ha un rancore lo sfoga secondo il carattere: sopra questa impulsività va a dirlo
## in faccia; chi è socievole e poco retto ne parla male in giro; gli altri se ne
## stanno alla larga. Chi è retto e posato, con uno a cui teneva (affetto di base),
## vuole invece ricucire.
const HOT_IMPULSIVITY := 55.0
const FAIR_MORALITY := 60.0
const USED_TO_LIKE := 10.0
const TALKER_SOCIABILITY := 50.0
## Stima da cui gli viene voglia di stare con qualcuno, se ha bisogno di compagnia.
const FOND := 25.0
const LONELY_BELOW := 50.0


## Da chiamare ogni mezz'ora di gioco (lo fa GoalTriggers.spawn prima di guardare gli
## inneschi): spegne le intenzioni passate e fa nascere quelle nuove.
static func update(mind: NpcMind, ctx: WorldContext) -> void:
	var book := mind.intentions
	var kept: Array[Intention] = []
	for i in book.held:
		var now := _want(mind, i.toward)
		if now.is_empty() or now["kind"] != i.kind:
			continue  # la causa è passata (o ha cambiato idea): si spegne senza strascichi
		if ctx.day - i.born_day >= GIVE_UP_DAYS:
			book.rest(i.kind, i.toward, ctx.day + REST_AFTER_GIVING_UP)
			continue
		i.strength = now["strength"]
		i.reason = now["reason"]
		kept.append(i)
	book.held = kept
	for person in _known_people(mind):
		if book.toward(person) != null:
			continue
		var want := _want(mind, person)
		if want.is_empty() or book.is_resting(want["kind"], person, ctx.day):
			continue
		var i := Intention.new()
		i.kind = want["kind"]
		i.toward = person
		i.strength = want["strength"]
		i.reason = want["reason"]
		i.born_day = ctx.day
		book.held.append(i)
	book.held.sort_custom(func(a: Intention, b: Intention) -> bool: return a.strength > b.strength)
	if book.held.size() > MAX_HELD:
		book.held.resize(MAX_HELD)


## L'ha fatto (la visita, la sfuriata): l'intenzione si chiude e per un po' non torna.
static func done(mind: NpcMind, kind: StringName, person: StringName, day: int) -> void:
	var book := mind.intentions
	book.held = book.held.filter(func(i: Intention) -> bool: return not (i.kind == kind and i.toward == person))
	book.rest(kind, person, day + REST_AFTER_DONE)


## Verso chi ha l'intenzione `kind` più forte, tra `people`. &"" = verso nessuno.
static func target(mind: NpcMind, kind: StringName, people: Array) -> StringName:
	for i in mind.intentions.of_kind(kind):
		if people.has(i.toward):
			return i.toward
	return &""


## Per F3: "fare pace con Rosa (Rosa ha insultato Ernesto), forza 62".
static func lines(mind: NpcMind, names: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for i in mind.intentions.held:
		var m := mind.memory.find_by_key(i.reason) if i.reason != "" else null
		var why := "" if m == null else " (%s)" % MemoryText.describe(m, names)
		out.append("%s%s, forza %.0f" % [i.label(names), why, i.strength])
	return out


## Cosa vorrebbe adesso da `person`: {"kind", "strength", "reason"}, o {} se niente.
## Un rancore viene prima di un grazie: finché ce l'ha con lui non pensa a ricambiare.
static func _want(mind: NpcMind, person: StringName) -> Dictionary:
	var p := mind.personality if mind.personality != null else Personality.new()
	var regard := mind.regard_for(person)
	var best := {}
	var hurt := _hurt_by_friend(mind, p, person)
	if hurt >= ACTIVE_GRUDGE:
		best = _made(Intention.MAKE_PEACE, hurt * STRENGTH_PER_GRUDGE, _worst_memory(mind, person))
	elif -regard >= -MindMemory.GRUDGE:
		best = _made(_grudge_kind(p, -regard), -regard * STRENGTH_PER_GRUDGE, _worst_memory(mind, person))
	else:
		var good := _good_turn(mind, person)
		if good != null:
			var c := MindMemory.contribution(mind, good)
			best = _made(Intention.THANK, (MIN_STRENGTH + c * THANK_PER_POINT) * lerpf(0.8, 1.2, p.morality / 100.0), good)
		elif regard >= FOND:
			var lonely := _loneliness(mind)
			if lonely > 0.0:
				best = _made(Intention.BE_WITH, regard * lonely * lerpf(0.6, 1.6, p.sociability / 100.0), null)
	if best.is_empty() or best["strength"] < MIN_STRENGTH:
		return {}
	return best


static func _made(kind: StringName, strength: float, why: Memory) -> Dictionary:
	return {"kind": kind, "strength": clampf(strength, 0.0, 100.0), "reason": "" if why == null else why.key()}


## Quanto gli brucia quello che gli ha fatto uno a cui teneva (il giudizio fresco in
## negativo), se è il tipo che vuole ricucire: retto e non impulsivo. Conta anche se la
## stima non è crollata: è un amico arrabbiato, non un nemico. 0 = non è il caso.
static func _hurt_by_friend(mind: NpcMind, p: Personality, person: StringName) -> float:
	var rel: Relationship = mind.relationships.get(person)
	if rel == null or rel.baseline_affection < USED_TO_LIKE:
		return 0.0
	if p.morality < FAIR_MORALITY or p.impulsivity >= HOT_IMPULSIVITY:
		return 0.0
	return -MindMemory.fresh(mind, person)


## Come sfoga un rancore di questa misura, secondo il carattere.
static func _grudge_kind(p: Personality, grudge: float) -> StringName:
	if grudge < ACTIVE_GRUDGE:
		return Intention.AVOID
	if p.impulsivity >= HOT_IMPULSIVITY:
		return Intention.TELL_OFF
	if p.sociability >= TALKER_SOCIABILITY and p.morality < FAIR_MORALITY:
		return Intention.BADMOUTH
	return Intention.AVOID


## Il bene più fresco che `person` gli ha fatto e che pesa ancora, o null.
static func _good_turn(mind: NpcMind, person: StringName) -> Memory:
	var best: Memory = null
	var most := THANK_MIN
	for m in mind.memory.about(person):
		if not THANK_VERBS.has(m.verb) or m.source != Memory.Source.SEEN:
			continue
		if THANK_VERBS[m.verb] and m.object != mind.npc_id:
			continue
		var c := MindMemory.contribution(mind, m)
		if c >= most:
			most = c
			best = m
	return best


static func _worst_memory(mind: NpcMind, person: StringName) -> Memory:
	var worst: Memory = null
	var lowest := 0.0
	for m in mind.memory.about(person):
		var c := MindMemory.contribution(mind, m)
		if c < lowest:
			lowest = c
			worst = m
	return worst


## 0..1: quanto gli manca la compagnia (0 sopra LONELY_BELOW).
static func _loneliness(mind: NpcMind) -> float:
	var social: Need = mind.needs.get(&"socialita")
	if social == null or social.value >= LONELY_BELOW:
		return 0.0
	return 1.0 - social.value / LONELY_BELOW


## Le persone su cui ha qualcosa da pensare: quelle con cui ha un rapporto o di cui
## ricorda qualcosa.
static func _known_people(mind: NpcMind) -> Array[StringName]:
	var people: Array[StringName] = []
	people.assign(mind.relationships.keys())
	for m in mind.memory.memories:
		if not people.has(m.subject):
			people.append(m.subject)
	people.erase(mind.npc_id)
	people.erase(LockRules.SOMEONE)
	return people
