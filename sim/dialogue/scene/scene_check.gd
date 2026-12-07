class_name SceneCheck
extends RefCounted
## Il controllo di una scena scritta a mano (regole pure, scheda 19): dice cosa non va
## prima che la scena arrivi nel gioco. Lo chiamano tools/build_scenes.gd (non salva una
## scena con errori), i test e la tabella di copertura.
##
## Una scena è a posto se:
## - ogni momento si raggiunge e da ogni momento si arriva a un finale (niente vicoli
##   ciechi, niente giri senza uscita);
## - dove ci sono righe, almeno una si può scegliere sempre (il giocatore non resta mai
##   davanti a un menu vuoto);
## - ha almeno MIN_ENDINGS finali diversi e almeno MIN_CHOICES momenti in cui si sceglie
##   (strade diverse);
## - ogni finale lascia qualcosa che resta nel paese (SceneEffect.LASTING);
## - una prova ha sempre dove andare se fallisce;
## - condizioni ed effetti usano solo i tipi che esistono.

const MIN_ENDINGS := 2
const MIN_CHOICES := 2
## Oltre queste parole una battuta non sta nella finestra senza scorrere.
const MAX_WORDS := 60


## I problemi di `scene` (vuoto = a posto). `known_npcs`: gli id degli abitanti, per
## controllare chi parla (vuoto = non si controlla).
static func problems(scene: TalkScene, known_npcs: Array[StringName] = []) -> Array[String]:
	var out: Array[String] = []
	if scene == null:
		return ["la scena non si carica"] as Array[String]
	if scene.id == &"":
		out.append("manca l'id")
	if scene.npc_id == &"":
		out.append("manca l'abitante (npc_id)")
	elif not known_npcs.is_empty() and not known_npcs.has(scene.npc_id):
		out.append("l'abitante '%s' non esiste" % scene.npc_id)
	if scene.title.strip_edges() == "":
		out.append("manca il titolo per il taccuino")
	if not TalkScene.STARTS.has(scene.starts):
		out.append("modo di cominciare sconosciuto: '%s'" % scene.starts)
	if scene.starts == TalkScene.ON_ROW and scene.row.strip_edges() == "":
		out.append("comincia da una riga del menu ma la riga è vuota")
	_check_gates(scene.opens, "apertura", out)
	var by_id := {}
	for b in scene.beats:
		if b == null or b.id == &"":
			out.append("un momento senza id")
			continue
		if by_id.has(b.id):
			out.append("due momenti con l'id '%s'" % b.id)
		by_id[b.id] = b
	if not by_id.has(scene.start):
		out.append("il primo momento '%s' non esiste" % scene.start)
		return out
	var deciding := 0
	for id: StringName in by_id:
		var b: SceneBeat = by_id[id]
		var where := "momento '%s'" % id
		if b.text.strip_edges() == "":
			out.append("%s: battuta vuota" % where)
		_check_text(b.text, where, out)
		if b.speaker != &"" and b.speaker != SceneBeat.NARRATOR and not known_npcs.is_empty() and not known_npcs.has(b.speaker):
			out.append("%s: parla '%s', che non esiste" % [where, b.speaker])
		_check_effects(b.effects, where, out)
		if b.is_ending():
			if not b.choices.is_empty() or b.next != &"":
				out.append("%s: è un finale ma continua" % where)
			if not _has_lasting(b.effects):
				out.append("%s: il finale '%s' non lascia niente che resti (ricordo, stima, oggetto, patto…)" % [where, b.ending])
			continue
		if b.choices.is_empty():
			if b.next == &"":
				out.append("%s: vicolo cieco (né righe, né seguito, né finale)" % where)
			elif not by_id.has(b.next):
				out.append("%s: il seguito '%s' non esiste" % [where, b.next])
			continue
		deciding += 1
		var always := false
		for c in b.choices:
			if c == null:
				out.append("%s: una riga vuota" % where)
				continue
			var row := "%s, riga \"%s\"" % [where, c.text.left(30)]
			if c.text.strip_edges() == "":
				out.append("%s: riga senza testo" % where)
			_check_text(c.text, row, out)
			if not by_id.has(c.to):
				out.append("%s: porta a '%s', che non esiste" % [row, c.to])
			if c.is_check():
				if not SceneChoice.CHECKS.has(c.check):
					out.append("%s: tipo di prova sconosciuto '%s'" % [row, c.check])
				if not by_id.has(c.to_fail):
					out.append("%s: è una prova ma non dice dove si va se fallisce" % row)
				if c.chance < 0.0 or c.chance > 1.0:
					out.append("%s: la riuscita di partenza deve stare tra 0 e 1" % row)
				for f in c.factors:
					if f != null and f.bonus != 0.0 and f.label == "":
						out.append("%s: un fattore senza nome (label)" % row)
			elif c.to_fail != &"":
				out.append("%s: ha un 'se fallisce' ma non è una prova" % row)
			_check_gates(c.gates, row, out)
			_check_gates(c.factors, row, out)
			_check_effects(c.effects, row, out)
			if c.gates.is_empty():
				always = true
		if not always:
			out.append("%s: nessuna riga è sempre disponibile (il giocatore può restare senza scelte)" % where)
	# raggiungibilità: dal primo momento in avanti, e da ogni momento verso un finale
	var forward := _reach(scene.start, by_id)
	for id: StringName in by_id:
		if not forward.has(id):
			out.append("momento '%s': non ci si arriva mai" % id)
	var ends := _can_end(by_id)
	for id: StringName in forward:
		if not ends.has(id):
			out.append("momento '%s': da qui non si arriva a nessun finale" % id)
	var reachable_endings: Array[StringName] = []
	for id: StringName in forward:
		var b: SceneBeat = by_id[id]
		if b.is_ending() and not reachable_endings.has(b.ending):
			reachable_endings.append(b.ending)
	if reachable_endings.size() < MIN_ENDINGS:
		out.append("ha %d finali: ne servono almeno %d diversi" % [reachable_endings.size(), MIN_ENDINGS])
	if deciding < MIN_CHOICES:
		out.append("si sceglie in %d momenti: ne servono almeno %d" % [deciding, MIN_CHOICES])
	return out


## Le misure di una scena, per la tabella: {beats, choices, checks, endings, words}.
static func measure(scene: TalkScene) -> Dictionary:
	var choices := 0
	var checks := 0
	var words := 0
	for b in scene.beats:
		if b == null:
			continue
		words += b.text.split(" ", false).size()
		for c in b.choices:
			if c == null:
				continue
			choices += 1
			if c.is_check():
				checks += 1
	return {"beats": scene.beats.size(), "choices": choices, "checks": checks, "endings": scene.endings().size(), "words": words}


static func _next_ids(b: SceneBeat) -> Array[StringName]:
	var out: Array[StringName] = []
	if b.is_ending():
		return out
	if b.choices.is_empty():
		if b.next != &"":
			out.append(b.next)
		return out
	for c in b.choices:
		if c == null:
			continue
		out.append(c.to)
		if c.to_fail != &"":
			out.append(c.to_fail)
	return out


static func _reach(start: StringName, by_id: Dictionary) -> Dictionary:
	var seen := {}
	var todo: Array[StringName] = [start]
	while not todo.is_empty():
		var id: StringName = todo.pop_back()
		if seen.has(id) or not by_id.has(id):
			continue
		seen[id] = true
		todo.append_array(_next_ids(by_id[id]))
	return seen


## I momenti da cui si arriva a un finale.
static func _can_end(by_id: Dictionary) -> Dictionary:
	var ok := {}
	for id: StringName in by_id:
		if (by_id[id] as SceneBeat).is_ending():
			ok[id] = true
	var changed := true
	while changed:
		changed = false
		for id: StringName in by_id:
			if ok.has(id):
				continue
			for n in _next_ids(by_id[id]):
				if ok.has(n):
					ok[id] = true
					changed = true
					break
	return ok


static func _has_lasting(effects: Array[SceneEffect]) -> bool:
	for e in effects:
		if e != null and e.is_lasting():
			return true
	return false


static func _check_gates(gates: Array[SceneGate], where: String, out: Array[String]) -> void:
	for g in gates:
		if g == null:
			out.append("%s: una condizione vuota" % where)
		elif not g.any_of.is_empty():
			_check_gates(g.any_of, where, out)
		elif not (SceneGate.NUMBERS.has(g.kind) or SceneGate.LISTS.has(g.kind) or SceneGate.TABLES.has(g.kind)):
			out.append("%s: condizione di tipo sconosciuto '%s'" % [where, g.kind])
		elif not SceneGate.NUMBERS.has(g.kind) and g.key == &"":
			out.append("%s: la condizione '%s' non dice su cosa (key)" % [where, g.kind])


static func _check_effects(effects: Array[SceneEffect], where: String, out: Array[String]) -> void:
	for e in effects:
		if e == null:
			out.append("%s: un effetto vuoto" % where)
		elif not SceneEffect.KINDS.has(e.kind):
			out.append("%s: effetto di tipo sconosciuto '%s'" % [where, e.kind])
		elif e.key == &"" and not [SceneEffect.REGARD, SceneEffect.TRUST, SceneEffect.SUSPICION, SceneEffect.MOOD, SceneEffect.PAY].has(e.kind):
			out.append("%s: l'effetto '%s' non dice cosa (key)" % [where, e.kind])


## Parentesi dei frasari lasciate aperte, varianti a caso (in una scena non servono),
## battute troppo lunghe.
static func _check_text(text: String, where: String, out: Array[String]) -> void:
	for pair: Array in [["<<", ">>"], ["((", "))"], ["{", "}"]]:
		if text.count(pair[0]) != text.count(pair[1]):
			out.append("%s: '%s' e '%s' non tornano" % [where, pair[0], pair[1]])
	if text.contains("[["):
		out.append("%s: le varianti [[a|b]] in una scena non si usano" % where)
	if text.split(" ", false).size() > MAX_WORDS:
		out.append("%s: più di %d parole, va spezzata in due momenti" % [where, MAX_WORDS])
