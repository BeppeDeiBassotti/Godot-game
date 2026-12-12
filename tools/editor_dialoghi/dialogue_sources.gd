@tool
class_name DialogueSources
extends RefCounted
## I testi dei dialoghi di un abitante come file di DATI che l'editor dei dialoghi
## (addons/editor_dialoghi, la scheda "Dialoghi" di Godot) legge e riscrive:
##   tools/voci/testi/<abitante>.json       le frasi per situazione, con le note
##   tools/argomenti/testi/<abitante>.json  gli argomenti (domande del menu), con le note
## Gli stessi file li leggono tools/build_voices.gd e tools/build_topics.gd, che scrivono
## i .tres che usa il gioco. Un abitante senza questi file resta scritto nei .gd di sempre.
## Prova del 07/12/2026: per ora solo Bill.

const VOICE_DIR := "res://tools/voci/testi"
const TOPIC_DIR := "res://tools/argomenti/testi"
const T := preload("res://tools/argomenti/_base.gd")
## I campi di un argomento nell'ordine in cui li mostra l'editor (gli altri dopo).
const TOPIC_ORDER: Array[String] = ["id", "question", "parent_id", "about", "style", "answer_surface", "min_rapport_surface",
	"answer_half", "min_rapport_half", "answer_truth", "min_rapport_truth", "refusal", "again_surface", "again_half", "again_truth", "question_again", "lie", "lie_base", "lie_again",
	"teaches_surface", "teaches_half", "teaches_truth", "lie_teaches", "requires_knowledge",
	"hidden_by_knowledge", "requires_any_clue", "during_actions", "seen_things", "secret_id",
	"sensitivity", "affection_delta", "trust_delta"]


static func voice_path(npc_id: StringName) -> String:
	return "%s/%s.json" % [VOICE_DIR, npc_id]


static func topic_path(npc_id: StringName) -> String:
	return "%s/%s.json" % [TOPIC_DIR, npc_id]


## Gli abitanti che hanno già i testi come dati (quelli che l'editor sa aprire).
static func editable_npcs() -> Array[StringName]:
	var out: Array[StringName] = []
	if DirAccess.dir_exists_absolute(VOICE_DIR):
		for f in DirAccess.get_files_at(VOICE_DIR):
			if f.ends_with(".json"):
				out.append(StringName(f.get_basename()))
	out.sort()
	return out


# --- frasi ---------------------------------------------------------------------------

## Le frasi: {"chiave": [{"testo": "…", "nota": "…"}, …]} (chiave come in tools/voci/_base.gd).
static func load_lines(npc_id: StringName) -> Dictionary:
	var d := _read(voice_path(npc_id))
	var out := {}
	var lines: Dictionary = d.get("frasi", {})
	for key: String in lines:
		var list: Array = []
		for e: Variant in lines[key]:
			if e is String:
				list.append({"testo": e, "nota": ""})
			elif e is Dictionary:
				list.append({"testo": String(e.get("testo", "")), "nota": String(e.get("nota", ""))})
		out[key] = list
	return out


static func save_lines(npc_id: StringName, lines: Dictionary) -> Error:
	var keys := lines.keys()
	keys.sort()
	var clean := {}
	for key: String in keys:
		var list: Array = []
		for e: Dictionary in lines[key]:
			if String(e.get("testo", "")).strip_edges() == "":
				continue
			var item := {"testo": String(e["testo"]).strip_edges()}
			if String(e.get("nota", "")).strip_edges() != "":
				item["nota"] = String(e["nota"]).strip_edges()
			list.append(item)
		if not list.is_empty():
			clean[key] = list
	return _write(voice_path(npc_id), {"abitante": String(npc_id), "frasi": clean})


## Per tools/voci/_base.gd: {"chiave": ["testo", …]}.
static func plain_lines(lines: Dictionary) -> Dictionary:
	var out := {}
	for key: String in lines:
		var texts: Array[String] = []
		for e: Dictionary in lines[key]:
			texts.append(String(e["testo"]))
		out[key] = texts
	return out


# --- argomenti -----------------------------------------------------------------------

## Gli argomenti: [{"id": "…", "question": "…", …campi di DialogueTopic, "nota": "…"}].
static func load_topic_dicts(npc_id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Variant in _read(topic_path(npc_id)).get("argomenti", []):
		if e is Dictionary:
			var d: Dictionary = e
			if d.has("style"):
				d["style"] = int(d["style"])  # il JSON dà i numeri come decimali: è una scelta, 0/1/2
			out.append(d)
	return out


static func save_topic_dicts(npc_id: StringName, topics: Array[Dictionary]) -> Error:
	var clean: Array[Dictionary] = []
	for d in topics:
		var c := {}
		for k: String in d:
			if not k.begins_with("_"):  # i segni dell'editor (es. "_nuovo") non vanno nel file
				c[k] = d[k]
		clean.append(c)
	return _write(topic_path(npc_id), {"abitante": String(npc_id), "argomenti": clean})


## Un argomento come dato (solo i campi diversi dal valore di partenza, più id e domanda).
static func topic_to_dict(t: DialogueTopic, note: String = "") -> Dictionary:
	var blank := DialogueTopic.new()
	var d := {"id": String(t.id), "question": t.question}
	for p in t.get_property_list():
		var name: String = p["name"]
		if not (p["usage"] & PROPERTY_USAGE_STORAGE) or name in ["id", "question", "script", "resource_local_to_scene", "resource_path", "resource_name", "resource_scene_unique_id"]:
			continue
		var v: Variant = t.get(name)
		if v == blank.get(name):
			continue
		if v is StringName:
			v = String(v)
		elif v is Array:
			v = (v as Array).map(func(x: Variant) -> String: return String(x))
		d[name] = v
	if note != "":
		d["nota"] = note
	return d


static func topic_from_dict(d: Dictionary) -> DialogueTopic:
	var fields := d.duplicate()
	var id := StringName(String(fields.get("id", "")))
	var question := String(fields.get("question", ""))
	for k: String in fields.keys():
		if k in ["id", "question", "nota"] or k.begins_with("_"):
			fields.erase(k)
	for k: String in fields.keys():
		if fields[k] is Array:
			var names: Array[StringName] = []
			for x: Variant in fields[k]:
				names.append(StringName(String(x)))
			fields[k] = names
		elif fields[k] is String and (DialogueTopic.new().get(k) is StringName):
			fields[k] = StringName(fields[k])
	return T.topic(id, question, fields)


static func load_topics(npc_id: StringName) -> Array[DialogueTopic]:
	var out: Array[DialogueTopic] = []
	for d in load_topic_dicts(npc_id):
		out.append(topic_from_dict(d))
	return out


# --- file ----------------------------------------------------------------------------

static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func _write(path: String, data: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t", false) + "\n")
	return OK


# --- chiavi delle frasi ----------------------------------------------------------------

## Le condizioni dopo @ in una chiave, con come si dicono a parole (tools/voci/_base.gd).
const CONDITIONS := {
	"bassa": "se è di cattivo umore", "alta": "se è di buon umore",
	"scosso": "se è ancora scosso da uno spavento",
	"amico": "se ti vuole bene", "nemico": "se ce l'ha con te",
	"notte": "di notte", "mattina": "di mattina", "sera": "di sera",
	"lavoro": "al lavoro", "casa": "a casa sua", "ospite": "in casa d'altri", "fuori": "in giro",
}


## "" se la chiave va bene, altrimenti cosa non va.
static func check_key(key: String) -> String:
	var k := key.strip_edges()
	if k == "":
		return "La situazione è vuota"
	if k.contains(" "):
		return "Niente spazi nella situazione: usa _ (per esempio saluto_amico)"
	var parts := k.split("@")
	if parts[0] == "":
		return "Manca il nome della situazione prima di @"
	for i in range(1, parts.size()):
		var tag := parts[i]
		if CONDITIONS.has(tag):
			continue
		if tag.begins_with("su=") and tag.length() > 3:
			continue
		return "Condizione sconosciuta «@%s» (vanno bene: %s, su=nome)" % [tag, ", ".join(PackedStringArray(CONDITIONS.keys()))]
	return ""


## "saluto@notte@su=rosa+" -> "saluto · di notte · parlando di rosa (se le vuole bene)".
static func describe_key(key: String) -> String:
	var parts := key.split("@")
	var out := PackedStringArray([parts[0].replace(":", " · bisogno: ")])
	for i in range(1, parts.size()):
		var tag := parts[i]
		if CONDITIONS.has(tag):
			out.append(CONDITIONS[tag])
		elif tag.begins_with("su="):
			var who := tag.substr(3)
			var how := ""
			if who.ends_with("+"):
				how = " (se gli piace)"
			elif who.ends_with("-"):
				how = " (se non gli piace)"
			out.append("parlando di %s%s" % [who.trim_suffix("+").trim_suffix("-"), how])
		else:
			out.append("@" + tag)
	return " · ".join(out)


## Le situazioni che compaiono nelle voci di tutti gli abitanti (per scegliere quella giusta).
static func known_situations() -> Array[String]:
	var seen := {}
	var dir := "res://data/dialogue/voci"
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".tres"):
				continue
			var v := load("%s/%s" % [dir, f]) as VoiceProfile
			if v != null and v.book != null:
				for l in v.book.lines:
					seen[String(l.situation)] = true
	var out: Array[String] = []
	out.assign(seen.keys())
	out.sort()
	return out


# --- rigenerare i dati del gioco -----------------------------------------------------------

const V := preload("res://tools/voci/_base.gd")


## Riscrive data/dialogue/voci/<abitante>.tres dalle frasi salvate (come tools/build_voices.gd).
static func rebuild_voice(npc_id: StringName) -> Error:
	var script := load("res://tools/voci/%s.gd" % npc_id) as GDScript
	if script == null:
		return ERR_FILE_NOT_FOUND
	var v: VoiceProfile = script.call("voice")
	v.book = V.book(npc_id, plain_lines(load_lines(npc_id)))
	return ResourceSaver.save(v, VoiceProfile.DIR % npc_id)


## Riscrive data/dialogue/argomenti/<abitante>.tres dagli argomenti salvati (come tools/build_topics.gd).
static func rebuild_topics(npc_id: StringName) -> Error:
	var book := TopicBook.new()
	book.topics.assign(load_topics(npc_id))
	return ResourceSaver.save(book, "res://data/dialogue/argomenti/%s.tres" % npc_id)


## I problemi degli argomenti (id doppi o vuoti, seguiti senza padre).
static func check_topics(topics: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	var ids := {}
	for d in topics:
		var id := String(d.get("id", ""))
		if id == "" or id.contains(" "):
			out.append("Un argomento ha l'id vuoto o con spazi («%s»)" % id)
		elif ids.has(id):
			out.append("Due argomenti con lo stesso id «%s»" % id)
		ids[id] = true
	var parent_of := {}
	for d in topics:
		var parent := String(d.get("parent_id", ""))
		parent_of[String(d.get("id", ""))] = parent
		if parent != "" and not ids.has(parent):
			out.append("«%s» segue «%s», che non c'è" % [d.get("id", ""), parent])
		if String(d.get("question", "")).strip_edges() == "":
			out.append("«%s» non ha la domanda del giocatore" % d.get("id", ""))
		if String(d.get("answer_surface", "")).strip_edges() == "" and String(d.get("answer_half", "")).strip_edges() == "" and String(d.get("answer_truth", "")).strip_edges() == "":
			out.append("«%s» non ha nessuna risposta" % d.get("question", d.get("id", "")))
		for f: String in ["question", "answer_surface", "answer_half", "answer_truth", "refusal", "lie", "again_surface", "again_half", "again_truth", "lie_again"]:
			var problem := check_line(String(d.get(f, "")))
			if problem != "":
				out.append("«%s»: %s" % [d.get("question", d.get("id", "")), problem])
	# Seguiti in cerchio (A segue B che segue A): la domanda non comparirebbe mai.
	for id: String in parent_of:
		var seen := {id: true}
		var at: String = parent_of[id]
		while at != "" and parent_of.has(at):
			if seen.has(at):
				out.append("«%s» segue una domanda che a sua volta segue lei: è un cerchio" % id)
				break
			seen[at] = true
			at = parent_of[at]
	return out


## "" se una frase si può usare, altrimenti cosa non va (parentesi lasciate aperte).
static func check_line(text: String) -> String:
	for pair: Array in [["[[", "]]", "[[una|altra]]"], ["<<", ">>", "<<Lei|tu>>"], ["{", "}", "{segnaposto}"]]:
		if text.count(pair[0]) != text.count(pair[1]):
			return "parentesi %s … %s lasciata aperta (si scrive così: %s)" % [pair[0], pair[1], pair[2]]
	var depth := 0
	for i in text.length():
		if text.substr(i, 2) == "<<":
			depth += 1
		elif text.substr(i, 2) == ">>":
			depth -= 1
			if depth < 0:
				return ">> prima di << (si scrive così: <<Lei|tu>>)"
	return ""


# --- etichette delle cose che il giocatore sa --------------------------------------------

## I campi di un argomento che contengono etichette, e cosa vuol dire esserci.
const KNOWLEDGE_FIELDS := {
	"teaches_surface": "si scopre con la risposta di superficie",
	"teaches_half": "si scopre con la mezza verità",
	"teaches_truth": "si scopre con la verità",
	"lie_teaches": "resta in testa dopo la bugia",
	"requires_knowledge": "serve per far comparire la domanda",
	"hidden_by_knowledge": "fa sparire la domanda",
}


## Il titolo del taccuino di un'etichetta ("" se non ne ha: sim/dialogue/notebook_titles.gd).
static func knowledge_title(label: String) -> String:
	return String(NotebookTitles.TITLES.get(StringName(label), ""))


## Tutte le etichette conosciute: quelle con un titolo nel taccuino e quelle usate negli argomenti.
static func knowledge_labels(own_topics: Array[Dictionary] = []) -> Array[String]:
	var seen := {}
	for k: StringName in NotebookTitles.TITLES:
		seen[String(k)] = true
	for d in own_topics:
		for f: String in KNOWLEDGE_FIELDS:
			for x: Variant in d.get(f, []):
				seen[String(x)] = true
	var dir := "res://data/dialogue/argomenti"
	if DirAccess.dir_exists_absolute(dir):
		for file in DirAccess.get_files_at(dir):
			var book: TopicBook = (load("%s/%s" % [dir, file]) as TopicBook) if file.ends_with(".tres") else null
			if book == null:
				continue
			for t in book.topics:
				for f: String in KNOWLEDGE_FIELDS:
					for x: Variant in t.get(f):
						seen[String(x)] = true
	var out: Array[String] = []
	out.assign(seen.keys())
	out.sort()
	return out


## Dove compare un'etichetta: [{kind: "argomento"|"scena"|"segreto", npc, id, knot, what, path, line}].
## Per l'abitante aperto valgono gli argomenti in memoria (anche non salvati).
static func knowledge_usages(label: String, own_npc: StringName, own_topics: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in own_topics:
		for f: String in KNOWLEDGE_FIELDS:
			if (d.get(f, []) as Array).has(label):
				out.append({"kind": "argomento", "npc": String(own_npc), "id": String(d.get("id", "")),
					"what": "«%s»: %s" % [d.get("question", ""), KNOWLEDGE_FIELDS[f]]})
	var dir := "res://data/dialogue/argomenti"
	if DirAccess.dir_exists_absolute(dir):
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".tres") or file.get_basename() == String(own_npc):
				continue
			var book := load("%s/%s" % [dir, file]) as TopicBook
			if book == null:
				continue
			for t in book.topics:
				for f: String in KNOWLEDGE_FIELDS:
					if (t.get(f) as Array).has(StringName(label)):
						out.append({"kind": "argomento", "npc": file.get_basename(), "id": String(t.id),
							"what": "%s, «%s»: %s" % [file.get_basename().capitalize(), t.question, KNOWLEDGE_FIELDS[f]]})
	var word := RegEx.create_from_string("(?<![A-Za-z0-9_])%s(?![A-Za-z0-9_])" % label)
	var ink_dir := "res://data/dialogue/ink"
	if DirAccess.dir_exists_absolute(ink_dir):
		for file in DirAccess.get_files_at(ink_dir):
			if not file.ends_with(".ink"):
				continue
			var knot := ""
			var lines := FileAccess.get_file_as_string("%s/%s" % [ink_dir, file]).split("\n")
			for i in lines.size():
				var s := lines[i].strip_edges()
				if s.begins_with("==="):
					knot = s.trim_prefix("===").trim_suffix("===").strip_edges().trim_suffix("=").strip_edges()
				elif word.search(s) != null:
					out.append({"kind": "scena", "path": "%s/%s" % [ink_dir, file], "knot": knot, "line": i + 1,
						"what": "Scena «%s»%s" % [file.get_basename(), (", riquadro «%s»" % knot) if knot != "" else ", intestazione"]})
	var sec_dir := "res://tools/segreti"
	if DirAccess.dir_exists_absolute(sec_dir):
		for file in DirAccess.get_files_at(sec_dir):
			if not file.ends_with(".gd") or file.begins_with("_"):
				continue
			var path := "%s/%s" % [sec_dir, file]
			var lines := FileAccess.get_file_as_string(path).split("\n")
			for i in lines.size():
				if word.search(lines[i]) != null:
					out.append({"kind": "segreto", "path": path, "line": i + 1,
						"what": "Segreti di %s (riga %d)" % [file.get_basename().capitalize(), i + 1]})
					break
	return out


# --- nomi da scegliere negli altri campi ----------------------------------------------------

## Le scelte per un campo che vuole un nome: [[id, descrizione], …] in ordine.
## `kind`: "segreto", "indizio", "posto" (posti e persone).
static func name_choices(kind: String) -> Array:
	var found := {}
	match kind:
		"segreto", "indizio":
			var dir := "res://data/segreti"
			if DirAccess.dir_exists_absolute(dir):
				for file in DirAccess.get_files_at(dir):
					var sheet: SecretSheet = (load("%s/%s" % [dir, file]) as SecretSheet) if file.ends_with(".tres") else null
					if sheet == null:
						continue
					for sec in sheet.secrets:
						var who := String(sec.owner_id).capitalize()
						if kind == "segreto":
							found[String(sec.id)] = "%s: %s" % [who, sec.title]
						else:
							for c in sec.clues:
								found[String(c.id)] = "%s, «%s»%s" % [who, sec.title, (": " + c.note) if c.note != "" else ""]
		"posto":
			var npcs := "res://data/npcs"
			if DirAccess.dir_exists_absolute(npcs):
				for file in DirAccess.get_files_at(npcs):
					var def: NpcDefinition = (load("%s/%s" % [npcs, file]) as NpcDefinition) if file.ends_with(".tres") else null
					if def != null:
						found[String(def.id)] = "persona: %s" % def.display_name
			var scene := "res://world/paese.tscn"
			if FileAccess.file_exists(scene):
				var re := RegEx.create_from_string("place_id = &?\"([a-z_0-9]+)\"")
				for m in re.search_all(FileAccess.get_file_as_string(scene)):
					if not found.has(m.get_string(1)):
						found[m.get_string(1)] = "posto"
	var keys := found.keys()
	keys.sort()
	var out: Array = []
	for k: String in keys:
		out.append([k, found[k]])
	return out
