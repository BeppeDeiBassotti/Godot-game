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
const TOPIC_ORDER: Array[String] = ["id", "question", "parent_id", "about", "answer_surface", "min_rapport_surface",
	"answer_half", "min_rapport_half", "answer_truth", "min_rapport_truth", "refusal", "lie",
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
			out.append(e)
	return out


static func save_topic_dicts(npc_id: StringName, topics: Array[Dictionary]) -> Error:
	return _write(topic_path(npc_id), {"abitante": String(npc_id), "argomenti": topics})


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
	for k: String in ["id", "question", "nota"]:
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
	for d in topics:
		var parent := String(d.get("parent_id", ""))
		if parent != "" and not ids.has(parent):
			out.append("«%s» segue «%s», che non c'è" % [d.get("id", ""), parent])
	return out
