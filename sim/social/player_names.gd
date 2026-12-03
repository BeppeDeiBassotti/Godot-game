class_name PlayerNames
extends RefCounted
## Il nome del giocatore in paese (regole pure). Quando si presenta, il giocatore dice
## a ogni abitante il nome che vuole: quell'abitante lo chiama così (PlayerAlias, in
## NpcMind.player_alias). Il nome detto è un fatto come gli altri ("il forestiero dice
## di chiamarsi Marco", VERB_GIVEN): il forestiero è la novità del paese e il suo nome
## passa di bocca in bocca (gossip), e chi si ritrova con due nomi diversi per la stessa
## persona se ne accorge (notice): sospetto, meno fiducia e una voce nuova, "il
## forestiero gira con due nomi" (VERB_TWO), che pesa sulla stima di chi la sente.
## Chi ha scoperto l'inganno, la volta dopo, gliene chiede conto (NameTalk).
## Vedi docs/sistemi/dialoghi.md, "Il nome del giocatore".

## "Il forestiero dice di chiamarsi {nome}": object = il nome detto (non un id).
const VERB_GIVEN := &"introduced_as"
## "Il forestiero gira con due nomi: Marco e Luigi": object = i nomi, già in fila.
const VERB_TWO := &"two_names"
## "Il forestiero ha dato un nome falso a Rosa": ammesso da lui (NameTalk).
const VERB_FALSE := &"gave_false_name"
## I verbi il cui object è un nome detto, non un abitante.
const NAME_VERBS: Array[StringName] = [VERB_GIVEN, VERB_TWO]
## Peso del fatto "si è presentato" (poco, ma abbastanza da essere raccontato).
const GIVEN_WEIGHT := 8.0
## Peso del fatto "gira con due nomi" (per la stima e per la voglia di raccontarlo).
const TWO_NAMES_WEIGHT := -18.0
## Peso del fatto "mi ha dato un nome falso".
const FALSE_WEIGHT := -12.0
## Chi scopre che il giocatore usa due nomi: sospetto in più, fiducia in meno.
const NOTICE_SUSPICION := 12.0
const NOTICE_TRUST := -6.0
## Chi sente dire che gira con due nomi: un po' di sospetto (per l'affidabilità della voce).
const HEARD_SUSPICION := 4.0
## Sotto questa affidabilità un nome sentito non conta (una voce di quinta mano).
const MIN_RELIABILITY := 0.3
## Probabilità di base che due abitanti, chiacchierando, si dicano come si chiama il
## forestiero (per socievolezza e gusto del pettegolezzo, CharacterTraits).
const GOSSIP_CHANCE := 0.45
## Lunghezza massima di un nome (lettere e spazi).
const MAX_LENGTH := 24
## Parole che in un nome non ci sono mai: se la risposta comincia così è una frase.
const NOT_A_NAME: Array[String] = ["me", "mi", "ti", "te", "ci", "vi", "lo", "la", "le", "li", "gli", "ne", "si", "sì",
	"no", "non", "ho", "hai", "ha", "è", "sei", "sono", "siamo", "do", "dai", "dà", "dato", "fatto", "detto", "trovato",
	"mio", "mia", "tuo", "tua", "suo", "sua", "che", "chi", "cosa", "come", "dove", "quando", "perché", "con", "un", "una",
	"uno", "il", "i", "gli", "troppo", "molto", "poco", "euro", "volentieri", "subito", "affare", "rendo", "voglio",
	"vuoi", "posso", "puoi", "fai", "fa", "va", "vai", "vado", "questo", "questa", "quello", "quella", "niente", "qualcosa"]
## Come si legge un nome scritto: quello che viene dopo una di queste parole...
const PREFIXES: Array[String] = [" il mio nome e ", " il mio nome è ", " mi chiamo ", " mi chiamano ", " chiamami ",
	" chiamatemi ", " mi faccio chiamare ", " io sono ", " sono "]
## ...senza le parole di contorno davanti...
const FILLERS: Array[String] = ["io", "eh", "beh", "be", "allora", "ciao", "salve", "buongiorno", "buonasera", "ok",
	"si", "sì", "certo", "piacere", "mah", "ehm", "uhm", "il", "lo", "la", "signor", "signora", "dottor"]
## ...e fino a una di queste (il nome è finito).
const STOPS: Array[String] = ["e", "ed", "ma", "tu", "lei", "voi", "piacere", "grazie", "ciao", "per", "di", "da",
	"che", "a", "se", "come", "mi", "ti", "sono", "chiamo", "comunque", "però", "pero"]


## I nomi del giocatore che `mind` conosce: quello che gli ha detto lui, poi quelli
## sentiti in giro (abbastanza credibili), senza doppioni.
static func known_names(mind: NpcMind) -> Array[String]:
	var out: Array[String] = []
	if mind.player_alias.name != "":
		out.append(mind.player_alias.name)
	for name in heard_names(mind):
		if not out.has(name):
			out.append(name)
	return out


## I nomi che `mind` ha sentito dire da altri (non quello che il giocatore gli ha detto).
static func heard_names(mind: NpcMind) -> Array[String]:
	var out: Array[String] = []
	for m in mind.memory.about(AgentState.PLAYER_ID):
		if m.verb != VERB_GIVEN or m.reliability < MIN_RELIABILITY:
			continue
		var name := String(m.object)
		if name != "" and name != mind.player_alias.name and not out.has(name):
			out.append(name)
	return out


## Fa i conti con i nomi che conosce: se sono più di uno e ce n'è uno nuovo dall'ultima
## volta, se ne accorge (sospetto, fiducia in meno, il fatto "gira con due nomi" tra i
## ricordi, e un dubbio da chiarire col giocatore). Restituisce true se se n'è accorto ora.
## Il fatto nuovo va dritto nella memoria, come fa RumorExchange con le voci sentite.
static func notice(mind: NpcMind, now: float) -> bool:
	var names := known_names(mind)
	var alias := mind.player_alias
	if names.size() <= alias.counted:
		return false
	alias.counted = names.size()
	if names.size() < 2:
		return false
	alias.doubt = PlayerAlias.Doubt.NOTICED
	var r := mind.relationship_with(AgentState.PLAYER_ID)
	r.add_suspicion(NOTICE_SUSPICION)
	r.adjust(0.0, NOTICE_TRUST)
	var m := Memory.new()
	m.id = StringName("%s_%s_%s_%d" % [AgentState.PLAYER_ID, VERB_TWO, mind.npc_id, names.size()])
	m.subject = AgentState.PLAYER_ID
	m.verb = VERB_TWO
	m.object = StringName(in_a_row(names))
	m.game_time = now
	m.source = Memory.Source.DEDUCED
	m.origin = mind.npc_id
	m.emotional_weight = TWO_NAMES_WEIGHT
	mind.memory.add(m)
	return true


## `listener` ha appena sentito `heard` (una voce): se parla del nome del giocatore,
## fa i conti. Restituisce true se si è accorto adesso che i nomi non tornano.
static func on_heard(listener: NpcMind, heard: Memory, now: float) -> bool:
	if heard.subject != AgentState.PLAYER_ID:
		return false
	if heard.verb == VERB_TWO:
		listener.relationship_with(AgentState.PLAYER_ID).add_suspicion(HEARD_SUSPICION * heard.reliability)
		return false
	return heard.verb == VERB_GIVEN and notice(listener, now)


## Il forestiero è la novità del paese: chiacchierando, uno dice all'altro come si
## chiama (il nome che sa lui, se l'altro non l'ha ancora sentito). Restituisce le voci
## passate, come le ha sentite chi ascolta (vanno nel copione della chiacchierata).
static func gossip(a: NpcMind, b: NpcMind, rng: RandomNumberGenerator, now: float) -> Array[Memory]:
	var told: Array[Memory] = []
	for pair: Array in [[a, b], [b, a]]:
		var m := _tell_name(pair[0], pair[1], rng, now)
		if m != null:
			told.append(m)
	return told


static func _tell_name(speaker: NpcMind, listener: NpcMind, rng: RandomNumberGenerator, now: float) -> Memory:
	var source := _name_memory(speaker, now)
	if source == null or listener.memory.knows(source.key()):
		return null
	var chance := GOSSIP_CHANCE * (0.5 + speaker.personality.sociability / 100.0) * CharacterTraits.gossip_factor(speaker.personality)
	if rng.randf() > chance:
		return null
	var heard := source.retold(speaker.npc_id, 0.0, rng)
	heard.reliability *= remap(listener.trust_for(speaker.npc_id), -100.0, 100.0, 0.5, 1.0)
	listener.memory.add(heard)
	on_heard(listener, heard, now)
	return heard


## Il fatto "si chiama così" che `speaker` può raccontare: il nome che il giocatore ha
## detto a lui (se il ricordo non c'è ancora lo mette ora: l'ha sentito con le sue
## orecchie), altrimenti quello sentito da altri che gli sembra più credibile.
static func _name_memory(speaker: NpcMind, now: float) -> Memory:
	var own := speaker.player_alias.name
	if own != "":
		var key := "%s|%s|%s" % [AgentState.PLAYER_ID, VERB_GIVEN, own]
		var m := speaker.memory.find_by_key(key)
		if m == null:
			m = given(speaker.npc_id, own, now)
			speaker.memory.add(m)
		return m
	var best: Memory = null
	for m in speaker.memory.about(AgentState.PLAYER_ID):
		if m.verb == VERB_GIVEN and m.reliability >= MIN_RELIABILITY and (best == null or m.reliability > best.reliability):
			best = m
	return best


## Il fatto "il forestiero dice di chiamarsi `name`", sentito da `listener_id`.
static func given(listener_id: StringName, name: String, now: float) -> Memory:
	var m := Memory.new()
	m.id = StringName("%s_%s_%s" % [AgentState.PLAYER_ID, VERB_GIVEN, listener_id])
	m.subject = AgentState.PLAYER_ID
	m.verb = VERB_GIVEN
	m.object = StringName(name)
	m.game_time = now
	m.origin = listener_id
	m.emotional_weight = GIVEN_WEIGHT
	return m


## Come `mind` parla del giocatore con gli altri: col nome, se gliel'ha detto e ci
## crede; "quel Marco" se l'ha solo sentito; "quello che si fa chiamare Marco" se sa
## che usa più nomi; "il forestiero" se non sa niente.
static func third_person(mind: NpcMind) -> String:
	var names := known_names(mind)
	if names.is_empty():
		return "il forestiero"
	var alias := mind.player_alias
	var doubtful := names.size() > 1 and alias.doubt != PlayerAlias.Doubt.CLEARED
	if alias.name == "":
		return "quello che si fa chiamare %s" % names[0] if names.size() > 1 else "quel %s" % names[0]
	if doubtful or alias.doubt == PlayerAlias.Doubt.LIAR or _knows_two_names(mind):
		return "quello che si fa chiamare %s" % alias.name
	return alias.name


## I nomi da usare quando `mind` racconta il ricordo `m` (MemoryText): gli abitanti
## come sempre, il giocatore come lo chiama lui. Nei fatti sul nome il giocatore resta
## "il forestiero" ("Marco dice di chiamarsi Marco" non si dice).
static func names_for(mind: NpcMind, names: Dictionary, m: Memory = null) -> Dictionary:
	if mind == null or (m != null and NAME_VERBS.has(m.verb)):
		return names
	return names.merged({AgentState.PLAYER_ID: third_person(mind)}, true)


static func _knows_two_names(mind: NpcMind) -> bool:
	for m in mind.memory.about(AgentState.PLAYER_ID):
		if m.verb == VERB_TWO and m.reliability >= MIN_RELIABILITY:
			return true
	return false


## Per F3: come chiama il giocatore e cosa ne pensa ("Marco · ha sentito anche Luigi: dubbio").
static func describe(mind: NpcMind) -> String:
	var alias := mind.player_alias
	var heard := heard_names(mind)
	var out := alias.name if alias.name != "" else ("non gliel'hai detto" if alias.refused else "non sa come ti chiami")
	if not heard.is_empty():
		out += " · ha sentito anche %s" % in_a_row(heard)
	if alias.doubt != PlayerAlias.Doubt.NONE:
		out += ": " + ["", "vuole chiederti conto dei nomi", "gli hai spiegato i nomi e ci crede", "per lui dai nomi falsi"][alias.doubt]
	return out


## "Marco", "Marco e Luigi", "Marco, Luigi e Pino".
static func in_a_row(names: Array[String]) -> String:
	if names.size() <= 1:
		return "" if names.is_empty() else names[0]
	var first := PackedStringArray(names.slice(0, names.size() - 1))
	return "%s e %s" % [", ".join(first), names[-1]]


## Il nome dentro una frase scritta: "mi chiamo marco" -> "Marco", "Sono Anna Maria,
## piacere" -> "Anna Maria", "Pino." -> "Pino". "" se non c'è un nome.
static func read_name(text: String) -> String:
	var clean := ""
	for ch in text.to_lower():
		if ch.to_lower() != ch.to_upper() or ch == "'":
			clean += ch
		else:
			clean += " " if ch == " " else " , "  # la punteggiatura chiude il nome
	clean = " %s " % " ".join(clean.split(" ", false))
	for p in PREFIXES:
		var at := clean.find(p)
		if at >= 0:
			clean = clean.substr(at + p.length())
			break
	var words: Array[String] = []
	for w: String in clean.split(" ", false):
		if words.is_empty() and (FILLERS.has(w) or w == ","):
			continue
		if w == "," or STOPS.has(w) or words.size() >= 2:
			break
		words.append(w)
	# una frase non è un nome: "me l'ha dato Rosa", "sei bellissima", "ti do 3 euro"
	for w in words:
		if NOT_A_NAME.has(w) or w.contains("'") and not w.begins_with("d'"):
			return ""
	var capitalised := PackedStringArray()
	for w in words:
		capitalised.append(w[0].to_upper() + w.substr(1))
	var out := " ".join(capitalised)
	if out.length() < 2 or out.length() > MAX_LENGTH:
		return ""
	return out


## Il nome è già di un abitante (nome di battesimo o intero, senza badare alle maiuscole)?
static func is_taken(name: String, names: Dictionary) -> bool:
	var n := name.to_lower()
	for id: Variant in names:
		if id == AgentState.PLAYER_ID:
			continue
		var full := String(names[id]).to_lower()
		if n == full or n == full.get_slice(" ", 0) or n.get_slice(" ", 0) == full.get_slice(" ", 0) and full.get_slice(" ", 0) != "don":
			return true
	return false
