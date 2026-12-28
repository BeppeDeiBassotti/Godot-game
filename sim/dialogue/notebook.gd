class_name Notebook
extends RefCounted
## Il taccuino del giocatore (regole pure): mette in pagine quello che sa, senza
## inventare niente. Legge PlayerKnowledge (fatti, voci, conferme), le menti (promesse,
## favori, inviti) e gli argomenti scritti (per le contraddizioni). La finestra (J)
## mostra solo quello che queste funzioni restituiscono: righe come Dictionary, con
## i testi già pronti. Vedi docs/schede/11_dialoghi.md, sezione 4.

## Prefissi dei fatti che il taccuino sa intitolare da solo.
const ITEM := "oggetto_"
const SHOWN := "mostrato_"
const PROOF := "prova_"
const OPINION := "opinione_"


# --- Voci ----------------------------------------------------------------------

## Le voci che il giocatore conosce, le più interessanti prima. Ogni riga:
## {key, text, about, from, hour, yours, confirmed_by: Array[String], seen, solid,
## others: Array[String]}. `others` = chi altro, secondo altre voci, avrebbe fatto la
## stessa cosa (versioni che non vanno d'accordo: RumorDistortion).
## `yours` = l'ha inventata lui; `seen` = almeno uno l'ha vista con i suoi occhi;
## `solid` = quanto regge quando la racconta (0..1).
static func rumors(knowledge: PlayerKnowledge, names: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in knowledge.rumors.most_interesting(knowledge.rumors.memories.size()):
		var by: Array[String] = []
		var seen := false
		var who: Dictionary = knowledge.confirmed.get(m.key(), {})
		for id: String in who:
			by.append(MemoryText.name_of(StringName(id), names))
			seen = seen or bool(who[id])
		var others: Array[String] = []
		for v in RumorDistortion.other_versions(knowledge.rumors, m):
			others.append(MemoryText.name_of(v.subject, names))
		out.append({
			"others": others,
			"key": m.key(),
			"text": _capital(MemoryText.describe(m, names)) + ".",
			"about": m.subject,
			"from": MemoryText.name_of(m.heard_from, names) if m.heard_from != &"" else "",
			"hour": m.game_time,
			"yours": m.origin == AgentState.PLAYER_ID,
			"confirmed_by": by,
			"seen": seen,
			"solid": m.reliability,
		})
	return out


# --- Persone -------------------------------------------------------------------

## Una riga per abitante: {id, name, rumors: Array[String] (le voci su di lui),
## told: Array[String] (i titoli delle cose che ha detto lui), opinions: Array[String]
## (di chi gli hai sentito dire cosa pensa)}.
static func people(knowledge: PlayerKnowledge, names: Dictionary, titles: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: StringName in names:
		if not knowledge.knows_person(id):
			continue
		var about: Array[String] = []
		for m in knowledge.rumors.about(id):
			about.append(_capital(MemoryText.describe(m, names)) + ".")
		var told: Array[String] = []
		var opinions: Array[String] = []
		for fact: StringName in knowledge.facts:
			if StringName((knowledge.facts[fact] as Dictionary).get("from", &"")) != id:
				continue
			var prefix := "%s%s_" % [OPINION, id]
			if String(fact).begins_with(prefix):
				opinions.append(MemoryText.name_of(StringName(String(fact).trim_prefix(prefix)), names))
			else:
				told.append(title(fact, names, titles))
		out.append({"id": id, "name": String(names[id]), "rumors": about, "told": told, "opinions": opinions, "met": knowledge.has_met(id),
			"alias": String(knowledge.aliases.get(id, ""))})
	return out


# --- Momenti -------------------------------------------------------------------

## Le scene scritte a mano già vissute, dalla più recente: {title, who, day, left}.
## `left` = il giocatore se n'è andato a metà.
static func moments(book: SceneBook, scenes: Array[TalkScene], names: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in scenes:
		if s != null and book.has_played(s.id):
			out.append({"title": s.title, "who": MemoryText.name_of(s.npc_id, names), "day": int(book.played[s.id]["day"]),
				"left": book.ending_of(s.id) == SceneBook.LEFT_HALFWAY})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["day"] > b["day"] if a["day"] != b["day"] else a["title"] < b["title"])
	return out


# --- Indizi --------------------------------------------------------------------

## I fatti imparati (non le opinioni), dal più recente:
## {id, title, from (nome, "" se l'ha trovato da sé), hour}.
static func clues(knowledge: PlayerKnowledge, names: Dictionary, titles: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fact: StringName in knowledge.facts:
		if String(fact).begins_with(OPINION):
			continue
		var info: Dictionary = knowledge.facts[fact]
		var from := StringName(info.get("from", &""))
		out.append({
			"id": fact,
			"title": title(fact, names, titles),
			"from": "" if from == AgentState.PLAYER_ID or from == &"" else MemoryText.name_of(from, names),
			"hour": float(info.get("hour", 0.0)),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["hour"] > b["hour"])
	return out


## La pagina "Segreti" (scheda 18): ogni segreto almeno sospettato, con il titolo (vago
## finché è un sospetto), il grado a parole e gli indizi con la loro riga, dal più
## recente. `carried`: gli oggetti che il giocatore ha addosso (una prova vale finché c'è).
static func secrets(knowledge: PlayerKnowledge, catalog: SecretCatalog, names: Dictionary, carried: Array[StringName] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in catalog.all():
		var level := SecretRules.level(knowledge, s, carried)
		if level == SecretRules.Level.NONE:
			continue
		var rows: Array[Dictionary] = []
		var last := 0.0
		for c in s.clues:
			if not knowledge.has_clue(c.id):
				continue
			var info: Dictionary = knowledge.clues[c.id]
			var note := c.note if c.note != "" else _clue_note(c, names)
			if not SecretRules.speaks(knowledge, c):
				note += " (non sai ancora cosa vuol dire)"
			rows.append({"note": note, "kind": Clue.KIND_NAMES[c.kind], "hour": float(info["hour"]), "proof": c.proof})
			last = maxf(last, float(info["hour"]))
		for extra: Array in [[Clue.confessed_id(s.id), "Te l'ha detto %s." % MemoryText.name_of(s.owner_id, names)],
				[Clue.hinted_id(s.id), "%s te l'ha fatto capire a mezze parole." % MemoryText.name_of(s.owner_id, names)],
				[Clue.heard_id(s.id), "L'hai sentito dire in giro."],
				[Clue.seen_id(s.id), "L'hai visto con i tuoi occhi."]]:
			if knowledge.has_clue(extra[0]):
				var hour := float((knowledge.clues[extra[0]] as Dictionary)["hour"])
				rows.append({"note": extra[1], "kind": "a parole", "hour": hour, "proof": false})
				last = maxf(last, hour)
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["hour"] > b["hour"])
		out.append({
			"id": s.id,
			"title": s.shown_title(level >= SecretRules.Level.KNOWS),
			"owner": MemoryText.name_of(s.owner_id, names),
			"level": level,
			"level_name": SecretRules.LEVEL_NAMES[level],
			"clues": rows,
			"hour": last,
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["hour"] > b["hour"])
	return out


## La riga di un indizio che non ne ha una scritta.
static func _clue_note(c: Clue, names: Dictionary) -> String:
	match c.kind:
		Clue.Kind.ITEM:
			return "%s." % _capital(_item_name(String(c.ref)))
		Clue.Kind.TESTIMONY:
			return "Te ne ha parlato %s." % MemoryText.name_of(c.ref, names)
		Clue.Kind.TOLD:
			return "Te ne ha parlato lui."
	return "Una cosa che hai visto."


## Il titolo leggibile di un fatto: quello scritto nei dati (`titles`: id -> titolo),
## altrimenti uno ricavato dall'id per i fatti che nascono dal gioco.
static func title(fact: StringName, names: Dictionary, titles: Dictionary = {}) -> String:
	if titles.has(fact):
		return String(titles[fact])
	if titles.has(String(fact)):
		return String(titles[String(fact)])
	var id := String(fact)
	if id.begins_with(ITEM):
		return "Hai trovato: %s" % _item_name(id.trim_prefix(ITEM))
	if id.begins_with(SHOWN):
		var rest := id.trim_prefix(SHOWN)
		for npc: StringName in names:
			if rest.ends_with("_%s" % npc):
				return "Hai mostrato %s a %s" % [_item_name(rest.trim_suffix("_%s" % npc)), names[npc]]
	var taste := InterestTalk.notebook_title(id, names)
	if taste != "":
		return taste
	var told := WishTalk.notebook_title(id, names)
	if told != "":
		return told
	if id.begins_with(PROOF):
		return "Davanti alla prova ha ceduto (%s)" % MemoryText.pretty(StringName(id.trim_prefix(PROOF)))
	return _capital(MemoryText.pretty(fact))


# --- Promesse e favori -------------------------------------------------------------

## Quello che è in sospeso tra il giocatore e gli abitanti:
## {who, kind (&"promessa" | &"invito" | &"favore"), text, due_day (0 = senza scadenza), late}.
static func pending(minds: Array, day: int, now: float, names: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mind: NpcMind in minds:
		var who := MemoryText.name_of(mind.npc_id, names)
		for item: StringName in mind.intentions.promises:
			var due := int(mind.intentions.promises[item])
			out.append({"who": who, "kind": &"promessa", "due_day": due, "late": day > due,
				"text": "Hai promesso a %s: %s" % [who, _item_name(String(item))]})
		for e in mind.agenda.entries:
			if e.get("with", "") == String(AgentState.PLAYER_ID) and Agenda.is_open(e) and Agenda.deadline(e) > now:
				out.append({"who": who, "kind": &"invito", "due_day": int(e["day"]), "late": false,
					"text": "%s ti aspetta alle %s: %s" % [who, Agenda.clock(float(e["start"])), String(e["label"]).to_lower()]})
		for g in mind.goals.goals:
			if g.about == AgentState.PLAYER_ID and not g.delivered:
				var doing := "ci sta lavorando" if g.is_open() else "è pronto, passa a ritirarlo"
				out.append({"who": who, "kind": &"favore", "due_day": 0, "late": false,
					"text": "Favore chiesto a %s (%s): %s" % [who, MemoryText.pretty(g.goal_id), doing]})
	return out


# --- Contraddizioni ------------------------------------------------------------

## Le bugie che il giocatore può smascherare: sa una cosa che un abitante gli ha detto
## mentendo (un fatto in `lie_teaches` di un suo argomento) e adesso sa anche quello
## che serve per chiedergliene conto (un argomento che la richiede, con tutto il resto
## già noto). `books`: id dell'abitante -> TopicBook.
## Ogni riga: {liar, liar_id, lie (titolo), question (la domanda di confronto), with (da chi andare), with_id}.
static func contradictions(knowledge: PlayerKnowledge, books: Dictionary, names: Dictionary, titles: Dictionary = {}) -> Array[Dictionary]:
	var lies: Dictionary = {}
	for npc: StringName in books:
		for t: DialogueTopic in (books[npc] as TopicBook).topics:
			for fact in t.lie_teaches:
				lies[fact] = npc
	var out: Array[Dictionary] = []
	for npc: StringName in books:
		for t: DialogueTopic in (books[npc] as TopicBook).topics:
			if t.requires_knowledge.size() < 2 or not knowledge.knows_all(t.requires_knowledge):
				continue
			if not t.hidden_by_knowledge.is_empty() and knowledge.knows_any(t.hidden_by_knowledge):
				continue
			for fact in t.requires_knowledge:
				if lies.has(fact):
					var liar: StringName = lies[fact]
					out.append({
						"liar": MemoryText.name_of(liar, names), "liar_id": liar,
						"lie": title(fact, names, titles),
						"question": t.question,
						"with": MemoryText.name_of(npc, names), "with_id": npc,
					})
	return out


# --- Parole della finestra --------------------------------------------------------

## Quando l'hai saputo, detto come in un taccuino: "oggi, 14:30", "ieri, 9:00", "giorno 3".
static func when(hour: float, now: float) -> String:
	var day := int(hour / 24.0) + 1
	var today := int(now / 24.0) + 1
	var h := fposmod(hour, 24.0)
	var clock := "%d:%02d" % [int(h), int((h - int(h)) * 60.0)]
	if day == today:
		return "oggi, " + clock
	if day == today - 1:
		return "ieri, " + clock
	return "giorno %d" % day


## Quanto regge una voce quando la racconti (0..1).
static func solid_word(solid: float) -> String:
	if solid >= 0.7:
		return "bene"
	if solid >= 0.4:
		return "così così"
	return "poco"


## La scadenza di una cosa in sospeso.
static func due_text(due_day: int, today: int, late: bool) -> String:
	if late:
		return "scaduta: giorno %d" % due_day
	if due_day <= 0:
		return "senza scadenza"
	if due_day == today:
		return "entro oggi"
	if due_day == today + 1:
		return "entro domani"
	return "entro il giorno %d" % due_day


static func _item_name(item_id: String) -> String:
	var def := ItemDefinition.find(StringName(item_id))
	return def.display_name.to_lower() if def != null else MemoryText.pretty(StringName(item_id))


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
