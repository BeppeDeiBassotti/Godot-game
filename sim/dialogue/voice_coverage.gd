class_name VoiceCoverage
extends RefCounted
## La copertura delle voci (regole pure, scheda 19): date le frasi di un abitante e
## l'elenco delle situazioni che il gioco gli può chiedere, dice dove non ha parole sue,
## dove ne ha una sola (e la ripeterà), e dove due frasi sono la stessa.
## Non legge file: i frasari e il catalogo delle situazioni glieli passa chi la chiama
## (tests/soak/copertura_voci.gd sulla cartella vera, i test con frasi scritte a mano).
##
## Una "casella" è quello che un abitante deve saper dire in un caso preciso:
## "saluto", "lamentela:fame", "opinione@su=rosa" (stesse chiavi di tools/voci/<abitante>.gd).
## Di ogni casella si conta il FONDO: quante frasi sue restano nello stato peggiore tra
## quelli che capitano davvero (umore, stima per il giocatore, ora, ruolo). Tre saluti che
## valgono solo da amici lasciano il fondo a zero: con un forestiero parla la frase comune.
## Una frase con le varianti [[a|b|c]] conta per tre: LineGrammar ne sceglie una fresca
## ogni volta, quindi all'orecchio sono tre battute.

## Sotto questo fondo una casella è "sottile": si sente la ripetizione.
const MIN_LINES := 2
## Fondo richiesto per le caselle che si sentono molte volte al giorno.
const MIN_FREQUENT := 4
## Le caselle frequenti: id esatti o inizi di id (finiscono con "_").
const FREQUENT: Array[String] = [
	"saluto", "chiacchiera", "congedo", "come_va", "cosa_fai", "occupato", "niente_voci", "voce",
	"ripetuto", "passa_", "tra_saluto", "tra_congedo", "tra_due_parole", "tra_voce", "tra_tempo_", "attivita_",
]
## Gli stati che si provano. L'umore: giù, normale, su (@bassa sotto 35, @alta da 70).
const MOODS: Array[float] = [20.0, 50.0, 85.0]
## La stima per il giocatore: nemico, forestiero, amico (@nemico sotto -15, @amico da 30).
const AFFECTIONS: Array[float] = [-40.0, 0.0, 50.0]
## Le ore: notte fonda, mattina, primo pomeriggio, sera, sera tardi.
const HOURS: Array[float] = [3.0, 8.0, 14.0, 19.0, 22.0]
## La stima per la persona di cui si parla (@su=x- fino a 0, @su=x+ da 15).
const ABOUT_AFFECTIONS: Array[float] = [-30.0, 40.0]
## Due frasi della stessa casella con questa parte di parole in comune sono "quasi uguali".
const NEAR := 0.75
## Parole più corte di così non contano nel confronto (articoli, preposizioni).
const WORD_MIN := 4
## Frasi con meno parole di così non si contano tra i doppioni ("Mh.", "Non lo so.").
const SHORT := 4

const _MOOD_NAMES: Array[String] = ["di cattivo umore", "", "di buon umore"]
const _AFFECTION_NAMES: Array[String] = ["da nemico", "", "da amico"]
const _HOUR_NAMES: Array[String] = ["di notte", "di mattina", "", "di sera", "la sera tardi"]
const _ABOUT_NAMES: Array[String] = ["se non gli va a genio", "se gli vuole bene"]


## La chiave della casella di una frase: "situazione[:bisogno][@su=persona]".
static func key_of(line: DialogueLine) -> String:
	var key := String(line.situation)
	if line.need_id != &"":
		key += ":%s" % line.need_id
	if line.about_id != &"":
		key += "@su=%s" % line.about_id
	return key


## La situazione di una chiave ("lamentela:fame" -> "lamentela").
static func situation_of(key: String) -> String:
	return key.split("@")[0].split(":")[0]


## Quante frasi deve avere almeno, nello stato peggiore, la casella `key`.
static func wanted(key: String) -> int:
	var situation := situation_of(key)
	for f in FREQUENT:
		if situation == f or (f.ends_with("_") and situation.begins_with(f)):
			return MIN_FREQUENT
	return MIN_LINES


## Le frasi proprie di `npc_id` raccolte per casella. Una frase senza bisogno o senza
## persona vale anche per le caselle più precise della stessa situazione.
static func boxes(npc_id: StringName, lines: Array[DialogueLine]) -> Dictionary:
	var out := {}
	for l in lines:
		if l.npc_id != npc_id:
			continue
		var key := key_of(l)
		if not out.has(key):
			out[key] = [] as Array[DialogueLine]
		out[key].append(l)
	return out


## Le frasi che contano per la casella `key`: le sue e quelle più generiche della
## stessa situazione ("lamentela" senza bisogno vale per "lamentela:fame").
static func lines_for(key: String, by_box: Dictionary) -> Array[DialogueLine]:
	var out: Array[DialogueLine] = []
	out.append_array(by_box.get(key, []))
	var situation := situation_of(key)
	if key != situation and not key.contains("@su="):
		out.append_array(by_box.get(situation, []))
	return out


## Una frase vale solo in casi che gli stati di prova non contano: mentre fa un'azione
## precisa o dopo un torto preciso. Sono un di più, non reggono la casella.
static func is_bonus(line: DialogueLine) -> bool:
	return line.action_id != &"" or line.remembers_verb != &"" or line.mood_state != &""


## Ha una condizione tra quelle che gli stati di prova fanno variare.
static func is_conditional(line: DialogueLine) -> bool:
	return line.min_affection > -100.0 or line.max_affection < 100.0 \
		or line.min_satisfaction > 0.0 or line.max_satisfaction < 100.0 \
		or line.from_hour > 0.0 or line.to_hour < 24.0 or line.role != &"" \
		or line.min_about_affection > -100.0 or line.max_about_affection < 100.0


## Il fondo di una casella: {count, state}. `count` è il numero di battute (frasi per le
## loro varianti) nello stato
## peggiore, `state` dice a parole qual è ("da nemico, di notte, a casa"; "" = sempre).
## `roles` sono i ruoli in cui l'abitante si può trovare (RoleRules).
static func floor_of(lines: Array[DialogueLine], roles: Array[StringName]) -> Dictionary:
	var solid: Array[DialogueLine] = []
	var always := 0
	for l in lines:
		if is_bonus(l):
			continue
		solid.append(l)
		if not is_conditional(l):
			always += 1
	if always == solid.size():
		var total := 0
		for l in solid:
			total += forms(l.text)
		return {"count": total, "state": ""}
	var about := false
	for l in solid:
		if l.min_about_affection > -100.0 or l.max_about_affection < 100.0:
			about = true
	var about_count := ABOUT_AFFECTIONS.size() if about else 1
	var worst := -1
	var worst_state := ""
	for mi in MOODS.size():
		for ai in AFFECTIONS.size():
			for hi in HOURS.size():
				for role in roles:
					for bi in about_count:
						var n := 0
						var dark := 0
						for l in solid:
							if _fits(l, MOODS[mi], AFFECTIONS[ai], HOURS[hi], role, ABOUT_AFFECTIONS[bi], about):
								n += forms(l.text)
								if l.is_dark():
									dark += forms(l.text)
						# giù di morale o da nemico si dicono solo le frasi scure (PhraseBook.narrow())
						if dark > 0:
							n = dark
						if worst < 0 or n < worst:
							worst = n
							worst_state = _state_name(mi, ai, hi, role, bi if about else -1)
	return {"count": maxi(worst, 0), "state": worst_state}


static func _fits(l: DialogueLine, mood: float, affection: float, hour: float, role: StringName, about_affection: float, about: bool) -> bool:
	if mood < l.min_satisfaction or mood > l.max_satisfaction:
		return false
	if affection < l.min_affection or affection > l.max_affection:
		return false
	if l.role != &"" and l.role != role:
		return false
	if l.from_hour <= l.to_hour:
		if hour < l.from_hour or hour >= l.to_hour:
			return false
	elif hour < l.from_hour and hour >= l.to_hour:
		return false
	if about and (about_affection < l.min_about_affection or about_affection > l.max_about_affection):
		return false
	return true


static func _state_name(mi: int, ai: int, hi: int, role: StringName, bi: int) -> String:
	var parts: Array[String] = []
	for word: String in [_AFFECTION_NAMES[ai], _MOOD_NAMES[mi], _HOUR_NAMES[hi]]:
		if word != "":
			parts.append(word)
	match role:
		&"lavoro": parts.append("al lavoro")
		&"casa": parts.append("a casa")
		&"ospite": parts.append("da ospite")
		&"fuori": parts.append("in giro")
	if bi >= 0:
		parts.append(_ABOUT_NAMES[bi])
	return ", ".join(parts)


## Il testo ridotto all'osso per i confronti: minuscole, niente punteggiatura, niente
## segnaposto, le varianti [[a|b]] e <<Lei|tu>> lasciate come parole.
static func normalize(text: String) -> String:
	var out := ""
	var depth := 0
	for c in text.to_lower():
		if c == "{":
			depth += 1
		elif c == "}":
			depth = maxi(depth - 1, 0)
		elif depth == 0:
			if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") or c in "àèéìòù":
				out += c
			elif not out.ends_with(" "):
				out += " "
	return out.strip_edges()


## In quante forme può uscire una frase: il prodotto delle varianti [[a|b|c]].
static func forms(text: String) -> int:
	var n := 1
	var from := 0
	while true:
		var open := text.find("[[", from)
		if open < 0:
			break
		var close := text.find("]]", open)
		if close < 0:
			break
		n *= text.substr(open + 2, close - open - 2).split("|").size()
		from = close + 2
	return n


## Quanto si somigliano due frasi, 0..1: parole lunghe in comune sul totale.
static func likeness(a: String, b: String) -> float:
	var wa := _words(a)
	var wb := _words(b)
	if wa.is_empty() or wb.is_empty():
		return 0.0
	var common := 0
	for w: String in wa:
		if wb.has(w):
			common += 1
	return float(common) / float(wa.size() + wb.size() - common)


static func _words(text: String) -> Dictionary:
	var out := {}
	for w in normalize(text).split(" ", false):
		if w.length() >= WORD_MIN:
			out[w] = true
	return out


## I doppioni dentro una voce: [{a, b, text, other, same}] dove `same` dice se le due
## frasi sono identiche (in qualunque casella) o solo quasi uguali (stessa casella).
## Le frasi di una parola o due non contano: "Mh." in bocca a un musone è voluto.
static func repeats(by_box: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}  # testo ridotto -> chiave della prima casella
	for key: String in by_box:
		var lines: Array[DialogueLine] = by_box[key]
		for i in lines.size():
			var norm := normalize(lines[i].text)
			if norm.split(" ", false).size() < SHORT:
				continue
			if seen.has(norm):
				# la stessa frase con due condizioni che non si toccano (ruoli diversi) è voluta
				if seen[norm] != key or not is_conditional(lines[i]):
					out.append({"a": seen[norm], "b": key, "text": lines[i].text, "other": lines[i].text, "same": true})
				continue
			seen[norm] = key
			for j in i:
				if normalize(lines[j].text) != norm and likeness(lines[i].text, lines[j].text) >= NEAR:
					out.append({"a": key, "b": key, "text": lines[j].text, "other": lines[i].text, "same": false})
	return out


## Le frasi identiche in bocca a due abitanti diversi: [{text, who: [id, ...], key}].
## `voices` = id abitante -> caselle (boxes()). Le frasi di una parola o due non contano.
static func shared(voices: Dictionary) -> Array[Dictionary]:
	var first := {}  # testo ridotto -> {text, who, key}
	for npc_id: StringName in voices:
		var by_box: Dictionary = voices[npc_id]
		for key: String in by_box:
			for l: DialogueLine in by_box[key]:
				var norm := normalize(l.text)
				if norm.split(" ", false).size() < SHORT:
					continue
				if not first.has(norm):
					first[norm] = {"text": l.text, "who": [npc_id] as Array[StringName], "key": key}
				elif not first[norm]["who"].has(npc_id):
					first[norm]["who"].append(npc_id)
	var out: Array[Dictionary] = []
	for norm: String in first:
		if first[norm]["who"].size() > 1:
			out.append(first[norm])
	return out


## Il rapporto di un abitante. `required` = le chiavi delle caselle che il gioco gli
## può chiedere; `roles` = i ruoli in cui si può trovare.
## Torna {missing: [chiave], holes: [{key, state, lines}], thin: [{key, count, wanted, state}],
## full: int, required: int, lines: int, boxes: int, repeats: [...]}.
## - missing: nessuna frase sua (parla la frase comune o il ripiego);
## - holes: ha frasi, ma in uno stato che capita non ne resta nessuna;
## - thin: nello stato peggiore ne restano meno di quante ne servono (una sola = la ripete).
static func report(npc_id: StringName, lines: Array[DialogueLine], required: Array[String], roles: Array[StringName]) -> Dictionary:
	var by_box := boxes(npc_id, lines)
	var missing: Array[String] = []
	var holes: Array[Dictionary] = []
	var thin: Array[Dictionary] = []
	var full := 0
	for key in required:
		var mine := lines_for(key, by_box)
		if mine.is_empty():
			missing.append(key)
			continue
		var bottom := floor_of(mine, roles)
		var count: int = bottom["count"]
		if count == 0:
			holes.append({"key": key, "state": bottom["state"], "lines": mine.size()})
		elif count < wanted(key):
			thin.append({"key": key, "count": count, "wanted": wanted(key), "state": bottom["state"]})
		else:
			full += 1
	var own := 0
	for key: String in by_box:
		own += by_box[key].size()
	return {
		"missing": missing, "holes": holes, "thin": thin, "full": full,
		"required": required.size(), "lines": own, "boxes": by_box.size(),
		"repeats": repeats(by_box),
	}


## Quante caselle piene su cento (0..100).
static func percent(r: Dictionary) -> float:
	return 100.0 * float(r["full"]) / maxf(float(r["required"]), 1.0)
