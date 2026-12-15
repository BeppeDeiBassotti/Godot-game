class_name Defense
extends RefCounted
## Le linee di difesa di chi viene interrogato (scheda 26, regola dell'utente del
## 13/12/2026: "il modo per discolparsi è troppo elementare"). Qui non si tirano dadi:
## ogni linea si controlla sui fatti veri della simulazione. Chi ha visto il giocatore e
## dove (Sightings), cosa ha in tasca, chi ha colpito per primo, chi gli vuole bene
## abbastanza da coprirlo. Le usano LawTalk (l'appuntato, tutte) e AlarmTalk (un abitante
## che affronta il giocatore, solo le più semplici).
##
## L'accusa (`charge`) è un Dictionary: {verb, victim, place, hour, seen, source, arrest,
## fatto}: il fatto più grave che l'appuntato sa, se l'ha visto lui (`seen`) o chi
## gliel'ha detto (`source`).

enum Line { ALIBI, WITNESS, SEARCH, BLAME, SELF_DEFENSE, BRIBE, THREATEN }
## HOLDS: la versione regge. FAILS: non regge (nessuno conferma). CAUGHT: contraddice una
## cosa che l'altro sa o vede: colto a mentire.
enum Verdict { HOLDS, FAILS, CAUGHT }

## Ore attorno al fatto in cui un avvistamento conta (un quarto d'ora di gioco).
const WINDOW := 0.25
## Affetto da cui un testimone copre il giocatore anche senza averlo visto.
const COVER_AFFECTION := 40.0
## Sopra questa moralità non mente per nessuno.
const COVER_MORALITY := 65.0
## Ore che l'appuntato ci mette a verificare un alibi o un testimone.
const CHECK_HOURS := 1.0
## Chi è colto a mentire: la pena cresce di tanto.
const LIE_FACTOR := 1.25
## Quanto aiuta farsi perquisire ed essere puliti.
const CLEAN_BONUS := 0.25
## Legittima difesa senza testimoni: da dove si parte, se l'appuntato ha visto il fatto,
## quanto aiuta che la vittima sia nota per menare, e quanto prima del fatto la si mette.
const SELF_DEFENSE_BASE := 0.45
const SELF_DEFENSE_SEEN_BASE := 0.2
const SELF_DEFENSE_RECORD := 0.25
const SELF_DEFENSE_LEAD_HOURS := 0.05
## Dare la colpa a un altro: da qui si parte.
const BLAME_BASE := 0.15
const BLAME_THERE := 0.25    ## l'altro era lì
const BLAME_RECORD := 0.2    ## dell'altro sa già furti o peggio
## Corrompere: da qui si parte (a moralità 50).
const BRIBE_BASE := 0.45
const BRIBE_GRAVE := 0.25    ## per una cosa senza cauzione non si compra nessuno
## Euro: il doppio della multa, o tanto per ogni ora di cella.
const BRIBE_PER_HOUR := 10
const BRIBE_MIN := 20
## Minacciare l'autorità è più difficile che minacciare un altro.
const THREAT_PENALTY := 0.25
## I fatti contro una persona (per la legittima difesa e per cosa cercare in tasca).
const VIOLENT: Array[StringName] = [&"threatened", &"hit", &"knocked_out", &"nearly_killed", &"killed", &"shot_in_village"]
## I luoghi che chiunque può nominare come alibi anche se non c'era.
const COMMON_PLACES: Array[StringName] = [&"osteria", &"piazzetta", &"chiesa", &"negozio"]
const MAX_CHOICES := 5


## L'accusa dal fatto più grave che `cop` sa (Justice.case_for).
static func charge_from(worst: Memory, arrest: bool, fact_text: String, hours: float, fine: int, bail: bool) -> Dictionary:
	return {
		"verb": worst.verb if worst != null else &"", "victim": worst.object if worst != null else &"",
		"place": worst.place if worst != null else &"", "hour": worst.started() if worst != null else 0.0,
		"seen": worst != null and worst.source == Memory.Source.SEEN,
		"source": worst.heard_from if worst != null else &"",
		"arrest": arrest, "fatto": fact_text, "hours": hours, "fine": fine, "bail": bail,
	}


## L'alibi: "ero a `claimed`". Regge se qualcuno ce l'ha visto in quel momento, cade se
## nessuno, e lo inchioda se l'altro l'ha visto fare o qualcuno l'ha visto sul posto.
## Restituisce {verdict, by}: `by` = chi conferma, o chi lo smentisce.
static func alibi(trail: Sightings, charge: Dictionary, claimed: StringName, asker: StringName) -> Dictionary:
	var caught := _placed_there(trail, charge, asker)
	if not caught.is_empty():
		return caught
	if claimed == charge["place"] or claimed == &"":
		return {"verdict": Verdict.CAUGHT, "by": &""}
	var who := trail.seen_at(claimed, float(charge["hour"]), WINDOW) if trail != null else ([] as Array[StringName])
	who.erase(charge["victim"])
	if who.is_empty():
		return {"verdict": Verdict.FAILS, "by": &""}
	return {"verdict": Verdict.HOLDS, "by": who[0]}


## Il testimone: "chieda a `witness`". Se ha visto il fatto lo affonda; se l'ha visto
## altrove a quell'ora lo conferma; se gli vuole bene (e non è troppo onesto) lo copre;
## altrimenti non sa niente. {verdict, by, covered}.
static func witness(trail: Sightings, charge: Dictionary, who: NpcMind, asker: StringName) -> Dictionary:
	var caught := _placed_there(trail, charge, asker)
	if not caught.is_empty():
		return caught
	if who == null or who.is_dead() or who.npc_id == charge["victim"]:
		return {"verdict": Verdict.FAILS, "by": &""}
	if saw_it(who, charge):
		return {"verdict": Verdict.CAUGHT, "by": who.npc_id}
	var where := trail.seen_by(who.npc_id, float(charge["hour"]), WINDOW) if trail != null else &""
	if where != &"":
		return {"verdict": Verdict.HOLDS, "by": who.npc_id}
	if covers(who):
		return {"verdict": Verdict.HOLDS, "by": who.npc_id, "covered": true}
	return {"verdict": Verdict.FAILS, "by": who.npc_id}


## `who` mentirebbe per il giocatore?
static func covers(who: NpcMind) -> bool:
	var morality := who.personality.morality if who.personality != null else 50.0
	return who.affection_for(AgentState.PLAYER_ID) >= COVER_AFFECTION and morality <= COVER_MORALITY


## `mind` ha visto con i suoi occhi il fatto dell'accusa?
static func saw_it(mind: NpcMind, charge: Dictionary) -> bool:
	for m: Memory in mind.memory.about(AgentState.PLAYER_ID):
		if m.verb == charge["verb"] and m.object == charge["victim"] and m.source == Memory.Source.SEEN:
			return true
	return false


## Colto sul posto: chi interroga l'ha visto fare, o qualcuno ha visto il giocatore lì a
## quell'ora. {} se niente lo inchioda.
static func _placed_there(trail: Sightings, charge: Dictionary, asker: StringName) -> Dictionary:
	if bool(charge.get("seen", false)):
		return {"verdict": Verdict.CAUGHT, "by": asker}
	if trail == null or charge["place"] == &"":
		return {}
	var there := trail.seen_at(charge["place"], float(charge["hour"]), WINDOW)
	there.erase(charge["victim"])
	if there.is_empty():
		return {}
	return {"verdict": Verdict.CAUGHT, "by": asker if there.has(asker) else there[0]}


## La perquisizione: cosa ha addosso che lo inchioda, o null. Per un fatto contro una
## persona un'arma vera (lama o da fuoco); per un furto, roba con un altro padrone.
static func incriminating(player: AgentState, charge: Dictionary) -> ItemInstance:
	if player == null or player.inventory == null:
		return null
	var violent := VIOLENT.has(charge["verb"])
	var theft: bool = Offense.GRADES.get(charge["verb"], Offense.Grade.NONE) == Offense.Grade.THEFT
	for item: ItemInstance in player.inventory.items:
		if item == null or item.definition == null:
			continue
		if violent and ArmedRules.threat_of(item.definition) >= ArmedRules.Threat.BLADE:
			return item
		if theft and item.owner_id != &"" and item.owner_id != player.id:
			return item
	return null


## Legittima difesa: vero se qualcuno in paese (anche la vittima) sa che la vittima ha
## attaccato il giocatore poco prima. Restituisce il ricordo che lo prova, o null.
static func attacked_first(minds: Dictionary, charge: Dictionary) -> Memory:
	var victim: StringName = charge["victim"]
	if victim == &"":
		return null
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		for verb: StringName in Justice.ATTACKS:
			var first := mind.memory.find_by_key("%s|%s|%s" % [victim, verb, AgentState.PLAYER_ID])
			if first == null:
				continue
			var gap := float(charge["hour"]) - first.started()
			if gap >= 0.0 and gap <= Justice.SELF_DEFENSE_HOURS:
				return first
	return null


## "Mi sono solo difeso: ha cominciato lui" senza nessuno che lo possa dire
## (richiesta dell'utente del 15/12/2026: discolparsi con il carisma e far incolpare
## l'altro): quanto è credibile (0..1). Meno se l'appuntato ha visto il fatto, di più se
## sa che la vittima è una che mena (Offense) e se si fida del giocatore.
static func self_defense_chance(asker: NpcMind, charge: Dictionary) -> float:
	var victim: StringName = charge.get("victim", &"")
	if victim == &"" or victim == asker.npc_id:
		return 0.0
	var c := SELF_DEFENSE_SEEN_BASE if bool(charge.get("seen", false)) else SELF_DEFENSE_BASE
	c += asker.trust_for(AgentState.PLAYER_ID) / 150.0
	if Offense.grade(asker, victim) >= Offense.Grade.VIOLENCE:
		c += SELF_DEFENSE_RECORD
	return clampf(c, 0.0, 0.9)


## Il ricordo che l'appuntato si fa quando crede alla legittima difesa: la vittima ha
## colpito per prima il giocatore, poco prima del fatto. Sentito dire dal giocatore: da
## solo non basta per la cella (Justice.proves), ma se l'appuntato aveva visto la
## vittima menare il giocatore, quello sì, e allora va a prendere lei.
static func attacked_first_memory(charge: Dictionary, now: float) -> Memory:
	var m := Memory.new()
	m.subject = charge["victim"]
	m.verb = &"hit"
	m.object = AgentState.PLAYER_ID
	m.place = charge["place"]
	m.game_time = float(charge["hour"]) - SELF_DEFENSE_LEAD_HOURS
	m.learned_time = now
	m.source = Memory.Source.HEARD
	m.heard_from = AgentState.PLAYER_ID
	m.origin = AgentState.PLAYER_ID
	m.reliability = 0.6
	m.emotional_weight = -30.0
	return m


## Dare la colpa a `other`: quanto è credibile (0..1). Zero se chi interroga ha visto.
static func blame_chance(asker: NpcMind, charge: Dictionary, other: StringName, other_place: StringName) -> float:
	if bool(charge.get("seen", false)) or other == charge["victim"] or other == asker.npc_id:
		return 0.0
	var c := BLAME_BASE + asker.trust_for(AgentState.PLAYER_ID) / 150.0
	if other_place != &"" and other_place == charge["place"]:
		c += BLAME_THERE
	if Offense.grade(asker, other) >= Offense.Grade.THEFT:
		c += BLAME_RECORD
	return clampf(c, 0.0, 0.9)


## Il ricordo (falso) che resta a chi ci ha creduto: è stato `other`.
static func blamed_memory(charge: Dictionary, other: StringName, now: float) -> Memory:
	var m := Memory.new()
	m.subject = other
	m.verb = charge["verb"]
	m.object = charge["victim"]
	m.place = charge["place"]
	m.game_time = float(charge["hour"])
	m.learned_time = now
	m.source = Memory.Source.HEARD
	m.heard_from = AgentState.PLAYER_ID
	m.origin = AgentState.PLAYER_ID
	m.reliability = 0.6
	m.emotional_weight = -40.0
	m.is_true = false
	return m


## Quanto costa provare a comprarlo (euro).
static func bribe_cost(charge: Dictionary) -> int:
	return maxi(BRIBE_MIN, maxi(int(charge.get("fine", 0)) * 2, int(ceilf(float(charge.get("hours", 0.0)))) * BRIBE_PER_HOUR))


## Quanto è facile comprarlo (0..1): dal carattere, dalla fiducia, dalla gravità.
static func bribe_chance(asker: NpcMind, charge: Dictionary) -> float:
	var morality := asker.personality.morality if asker.personality != null else 50.0
	var c := BRIBE_BASE - (morality - 50.0) / 80.0 + asker.trust_for(AgentState.PLAYER_ID) / 200.0
	if bool(charge.get("arrest", false)) and not bool(charge.get("bail", true)):
		c -= BRIBE_GRAVE
	return clampf(c, 0.0, 0.9)


## I posti tra cui scegliere l'alibi: dove l'hanno visto davvero a quell'ora, più i soliti
## (mai il posto del fatto).
static func alibi_places(trail: Sightings, charge: Dictionary, known: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	if trail != null:
		for place: StringName in trail.places_around(float(charge["hour"]), WINDOW):
			if place != charge["place"] and known.has(place) and not out.has(place):
				out.append(place)
	for place: StringName in COMMON_PLACES:
		if place != charge["place"] and known.has(place) and not out.has(place):
			out.append(place)
	return out.slice(0, MAX_CHOICES)


## Le persone tra cui scegliere (testimone, o a chi dare la colpa): vivi, non chi
## interroga, non la vittima; prima chi vuole più bene al giocatore.
static func people(minds: Dictionary, charge: Dictionary, asker: StringName, ages: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		if id == asker or id == charge["victim"] or mind.is_dead() or Childhood.is_child_age(int(ages.get(id, 30))):
			continue
		out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var fa := (minds[a] as NpcMind).affection_for(AgentState.PLAYER_ID)
		var fb := (minds[b] as NpcMind).affection_for(AgentState.PLAYER_ID)
		return fa > fb if fa != fb else String(a) < String(b))
	return out.slice(0, MAX_CHOICES)
