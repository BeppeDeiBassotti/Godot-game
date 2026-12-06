class_name PlayerKnowledge
extends RefCounted
## Quello che il giocatore sa: fatti imparati parlando (sblocchi degli
## argomenti, DialogueTopic.requires_knowledge), oggetti trovati e voci
## sentite, che può raccontare ad altri. È la base del futuro taccuino.
## Sta in WorldState.player_knowledge; logica pura, salvabile (R8).

## id del fatto -> {"from": chi l'ha detto, "hour": ore di gioco totali}
var facts: Dictionary = {}
## Voci sentite dagli NPC, da poter raccontare (vedi DialogueSession).
var rumors := MemoryStore.new()
## Voci confermate: chiave del fatto (Memory.key()) -> {id dell'abitante: l'ha visto lui}.
var confirmed: Dictionary = {}
## Quanto diventa affidabile una voce confermata da chi l'ha vista o solo sentita.
const CONFIRMED_SEEN := 0.95
const CONFIRMED_HEARD := 0.8
## Le persone che il giocatore conosce: id -> {"met": si è presentato, "from": chi
## gliene ha parlato per primo (&"" se l'ha conosciuto da sé), "hour"}. Le regole
## stanno in Acquaintance.
var people: Dictionary = {}
## Vero = conosce già tutti (i test, e i salvataggi di prima). La partita vera
## comincia con false: WorldState.
var knows_everyone: bool = true
## Il nome che il giocatore ha detto a ognuno presentandosi: id dell'abitante -> nome
## (PlayerNames, NameTalk). Serve al taccuino e alle righe "Mi chiamo…" già usate.
var aliases: Dictionary = {}

## La verità sulla vita del giocatore (PlayerStory): domanda -> risposta. La riempie la
## prima risposta che dà a qualcuno; la casa della zia è fissa (PlayerStory.FIXED_TRUTH).
var story: Dictionary = {}

## Le cose che ha guardato da vicino (una postazione, un banco di lavoro): id -> ora.
## Non sono indizi del taccuino: servono a non fargli chiedere di cose mai viste.
var looked_at: Dictionary = {}
## Da quanti metri una postazione conta come vista da vicino.
const SEEN_RADIUS := 3.0


## Gli indizi dei segreti che ha trovato (scheda 18): id dell'indizio -> {"hour", "how"}.
## Cosa ne viene fuori (sospetto, lo so, prova) lo dice SecretRules.level().
var clues: Dictionary = {}
## Gli indizi appena trovati, per l'avviso a schermo: chi li mostra svuota l'elenco.
## Non si salva.
var fresh_clues: Array[StringName] = []
## Il catalogo con cui confrontare quello che succede (null = quello del gioco).
var catalog: SecretCatalog


func secrets_catalog() -> SecretCatalog:
	return catalog if catalog != null else SecretCatalog.shared()


## Ha trovato un indizio. Restituisce true se è nuovo.
func find_clue(clue_id: StringName, hour: float, how: String = "") -> bool:
	if clues.has(clue_id):
		return false
	clues[clue_id] = {"hour": hour, "how": how}
	fresh_clues.append(clue_id)
	return true


func has_clue(clue_id: StringName) -> bool:
	return clues.has(clue_id)


## L'id di una postazione vista: "intagliare@casa_ernesto".
static func thing_id(kind: StringName, place: StringName) -> StringName:
	return StringName("%s@%s" % [kind, place])


## Ha guardato da vicino una cosa. Restituisce true se è la prima volta.
func see(thing: StringName, hour: float) -> bool:
	# un indizio può valere solo a certe ore: si guarda ogni volta, non solo la prima
	ClueBook.seen(secrets_catalog(), self, thing, hour)
	if looked_at.has(thing):
		return false
	looked_at[thing] = hour
	return true


func has_seen_any(things: Array[StringName]) -> bool:
	for t in things:
		if looked_at.has(t):
			return true
	return false


func knows(fact_id: StringName) -> bool:
	return facts.has(fact_id)


func knows_all(ids: Array[StringName]) -> bool:
	for id in ids:
		if not facts.has(id):
			return false
	return true


func knows_any(ids: Array[StringName]) -> bool:
	for id in ids:
		if facts.has(id):
			return true
	return false


## Impara un fatto. Restituisce true se è nuovo.
func learn(fact_id: StringName, from: StringName, hour: float) -> bool:
	if facts.has(fact_id):
		return false
	facts[fact_id] = {"from": from, "hour": hour}
	return true


## Il giocatore trova o raccoglie un oggetto: impara "oggetto_<id>".
func found_item(item_id: StringName, hour: float) -> bool:
	ClueBook.item(secrets_catalog(), self, item_id, hour)
	return learn(StringName("oggetto_%s" % item_id), AgentState.PLAYER_ID, hour)


## `hour`: quando l'ha sentita (ore di gioco totali); senza, vale l'ora del fatto.
func hear(m: Memory, hour: float = -1.0) -> void:
	rumors.add(m)
	ClueBook.heard(secrets_catalog(), self, m, hour if hour >= 0.0 else m.game_time)
	# una voce fa anche i nomi: di chi parla, adesso il giocatore ha sentito parlare
	for id: StringName in [m.subject, m.object]:
		if id == m.object and PlayerNames.NAME_VERBS.has(m.verb):
			continue  # l'oggetto è un nome detto dal giocatore, non un abitante
		if id != &"" and id != AgentState.PLAYER_ID and id != m.heard_from:
			hear_of(id, m.heard_from, m.game_time)


## L'ha conosciuto o ne ha sentito parlare.
func knows_person(id: StringName) -> bool:
	return knows_everyone or people.has(id)


## Si è presentato di persona.
func has_met(id: StringName) -> bool:
	return knows_everyone or bool((people.get(id, {}) as Dictionary).get("met", false))


## Qualcuno ne ha fatto il nome. Restituisce true se è una persona nuova.
func hear_of(id: StringName, from: StringName, hour: float) -> bool:
	if people.has(id):
		return false
	people[id] = {"met": false, "from": String(from), "hour": hour}
	return true


## Si è presentato. Restituisce true se è la prima volta.
func meet(id: StringName, hour: float) -> bool:
	if has_met(id):
		return false
	var row: Dictionary = people.get(id, {"from": "", "hour": hour})
	row["met"] = true
	people[id] = row
	return true


## I nomi che il giocatore ha usato presentandosi, senza doppioni, nell'ordine.
func names_used() -> Array[String]:
	var out: Array[String] = []
	for id: StringName in aliases:
		var name := String(aliases[id])
		if name != "" and not out.has(name):
			out.append(name)
	return out


## Un abitante ha confermato la voce `key` ("è vero che…?", AskAbout): resta scritto
## chi l'ha confermata e se l'ha vista con i suoi occhi, e la voce diventa più
## credibile quando il giocatore la racconta.
func confirm(key: String, by: StringName, seen: bool) -> void:
	if not confirmed.has(key):
		confirmed[key] = {}
	(confirmed[key] as Dictionary)[String(by)] = seen
	var m := rumors.find_by_key(key)
	if m != null:
		m.reliability = maxf(m.reliability, CONFIRMED_SEEN if seen else CONFIRMED_HEARD)


## Chi ha confermato la voce `key` (id degli abitanti).
func confirmed_by(key: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: String in confirmed.get(key, {}):
		out.append(StringName(id))
	return out


func to_dict() -> Dictionary:
	var out := {}
	for k: StringName in facts:
		out[String(k)] = facts[k].duplicate()
	var heard: Array[Dictionary] = []
	for m in rumors.memories:
		heard.append(m.to_dict())
	var known := {}
	for id: StringName in people:
		known[String(id)] = (people[id] as Dictionary).duplicate()
	var found := {}
	for id: StringName in clues:
		found[String(id)] = (clues[id] as Dictionary).duplicate()
	return {"clues": found, "facts": out, "confirmed": confirmed.duplicate(true), "rumors": heard, "people": known, "knows_everyone": knows_everyone, "aliases": SaveCodec.plain(aliases), "seen": SaveCodec.plain(looked_at), "story": SaveCodec.plain(story)}


static func from_dict(data: Dictionary) -> PlayerKnowledge:
	var pk := PlayerKnowledge.new()
	var f: Dictionary = data.get("facts", {})
	for k: Variant in f:
		pk.facts[StringName(k)] = (f[k] as Dictionary).duplicate()
	pk.confirmed = (data.get("confirmed", {}) as Dictionary).duplicate(true)
	for d: Dictionary in data.get("rumors", []):
		pk.rumors.add(Memory.from_dict(d))
	var known: Dictionary = data.get("people", {})
	for k: Variant in known:
		pk.people[StringName(k)] = (known[k] as Dictionary).duplicate()
	pk.knows_everyone = bool(data.get("knows_everyone", true))
	var given: Dictionary = data.get("aliases", {})
	for k: Variant in given:
		pk.aliases[StringName(k)] = String(given[k])
	var found: Dictionary = data.get("clues", {})
	for k: Variant in found:
		pk.clues[StringName(k)] = {"hour": float((found[k] as Dictionary).get("hour", 0.0)), "how": String((found[k] as Dictionary).get("how", ""))}
	var told: Dictionary = data.get("story", {})
	for k: Variant in told:
		pk.story[StringName(k)] = String(told[k])
	var looked: Dictionary = data.get("seen", {})
	for k: Variant in looked:
		pk.looked_at[StringName(k)] = float(looked[k])
	return pk
