@tool
class_name InkMap
extends RefCounted
## La mappa di una scena in Ink per l'editor dei dialoghi: i riquadri (i "knot" di Ink,
## le righe "=== nome ===") con il loro testo, le righe del giocatore (le scelte "*" e "+")
## e dove porta ognuna ("-> nome"). Legge il testo del file .ink e lo riscrive: tutto
## quello che non tocca resta com'è, commenti compresi. Non è un compilatore: per il
## gioco il .ink si esporta in JSON con Inky (o con inklecate).

const KNOT_RE := "^\\s*={2,}\\s*([A-Za-z_][A-Za-z0-9_]*)\\s*=*\\s*$"
const DIVERT_RE := "->\\s*([A-Za-z_][A-Za-z0-9_.]*)"
## Dove un divert non porta a un riquadro.
const ENDS: Array[String] = ["END", "DONE"]

## Le righe prima del primo riquadro (intestazione, variabili, "-> apre").
var header: PackedStringArray = []
## I riquadri in ordine: [{name, body: Array di righe}].
var knots: Array[Dictionary] = []
var _knot_re := RegEx.create_from_string(KNOT_RE)
var _divert_re := RegEx.create_from_string(DIVERT_RE)


static func parse(text: String) -> InkMap:
	var m := InkMap.new()
	var current: Dictionary = {}
	for line in text.replace("\r\n", "\n").split("\n"):
		var found := m._knot_re.search(line)
		if found != null:
			current = {"name": found.get_string(1), "body": []}
			m.knots.append(current)
		elif current.is_empty():
			m.header.append(line)
		else:
			(current["body"] as Array).append(line)
	return m


## Il testo del file.
func to_text() -> String:
	var out := PackedStringArray()
	out.append_array(PackedStringArray(_trimmed(Array(header))))
	for k in knots:
		out.append("")
		out.append("=== %s ===" % k["name"])
		out.append_array(PackedStringArray(_trimmed(k["body"])))
	return "\n".join(out).strip_edges(false, true) + "\n"


func names() -> PackedStringArray:
	var out := PackedStringArray()
	for k in knots:
		out.append(String(k["name"]))
	return out


func knot(name: String) -> Dictionary:
	for k in knots:
		if k["name"] == name:
			return k
	return {}


## Il primo riquadro (dove porta "-> nome" nell'intestazione, o il primo scritto).
func start() -> String:
	for line in header:
		var d := _divert_re.search(line.strip_edges())
		if d != null and not line.strip_edges().begins_with("//"):
			return d.get_string(1)
	return String(knots[0]["name"]) if not knots.is_empty() else ""


## Le righe del giocatore di un riquadro: [{line, text, targets, tags}]. `line` = il numero
## della riga nel testo del riquadro; `targets` = i riquadri dove può portare.
func choices(name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var body: Array = knot(name).get("body", [])
	var current: Dictionary = {}
	for i in body.size():
		var s := String(body[i]).strip_edges()
		if s.begins_with("*") or s.begins_with("+"):
			current = {"line": i, "text": choice_text(s), "targets": [] as Array[String], "tags": choice_tags(s)}
			out.append(current)
		elif s.begins_with("-") and not s.begins_with("->"):
			current = {}  # un punto di raccolta chiude la scelta
		if not current.is_empty() and not s.begins_with("//"):
			for d in _divert_re.search_all(s):
				var t := d.get_string(1)
				if not ENDS.has(t) and not (current["targets"] as Array).has(t):
					(current["targets"] as Array).append(t)
	return out


## Dove va il riquadro da solo, prima di ogni scelta ("-> nome" in una riga normale).
func flows(name: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line: Variant in knot(name).get("body", []):
		var s := String(line).strip_edges()
		if s.begins_with("*") or s.begins_with("+"):
			break
		if s.begins_with("//"):
			continue
		for d in _divert_re.search_all(s):
			var t := d.get_string(1)
			if not ENDS.has(t) and not out.has(t):
				out.append(t)
	return out


## Il riquadro finisce la scena (ha "#finale")?
func ending(name: String) -> String:
	for line: Variant in knot(name).get("body", []):
		var at := String(line).find("#finale")
		if at >= 0:
			return String(line).substr(at + 7).get_slice("#", 0).strip_edges().trim_prefix(":").strip_edges()
	return ""


## Le battute del riquadro (senza scelte, commenti e diverts), per l'anteprima.
func lines_of(name: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line: Variant in knot(name).get("body", []):
		var s := String(line).strip_edges()
		if s.begins_with("*") or s.begins_with("+"):
			break
		if s == "" or s.begins_with("//") or s.begins_with("->") or s.begins_with("~") or s.begins_with("{"):
			continue
		out.append(s.get_slice("#", 0).strip_edges())
	return out


static func choice_text(line: String) -> String:
	var s := line.strip_edges().lstrip("*+ ").strip_edges()
	var open := s.find("[")
	var close := s.find("]")
	if open >= 0 and close > open:
		s = s.substr(open + 1, close - open - 1)
	s = s.get_slice("#", 0).get_slice("->", 0)
	if s.begins_with("{"):
		s = s.substr(s.find("}") + 1)
	return s.strip_edges()


static func choice_tags(line: String) -> PackedStringArray:
	var out := PackedStringArray()
	var s := line
	var close := s.find("]")
	if close >= 0:
		s = s.substr(0, close)
	var parts := s.split("#")
	for i in range(1, parts.size()):
		var t := parts[i].strip_edges()
		if t != "":
			out.append(t)
	return out


# --- cambiare la mappa ---------------------------------------------------------------

func set_body(name: String, text: String) -> void:
	for k in knots:
		if k["name"] == name:
			k["body"] = Array(text.replace("\r\n", "\n").split("\n"))


## Un riquadro nuovo in fondo (con un nome libero, sistemato se c'è già).
func add_knot(base: String = "nuovo", speaker: String = "Bill") -> String:
	var name := base.strip_edges().to_lower().replace(" ", "_")
	if name == "" or not name.is_valid_ascii_identifier():
		name = "nuovo"
	var n := name
	var i := 2
	while not knot(n).is_empty():
		n = "%s_%d" % [name, i]
		i += 1
	knots.append({"name": n, "body": ["%s: \"...\"" % speaker, "-> END"]})
	return n


func remove_knot(name: String) -> void:
	for i in knots.size():
		if knots[i]["name"] == name:
			knots.remove_at(i)
			return


## La riga numero `index` del riquadro porta a `target` (cambia il suo "-> …").
func set_choice_target(name: String, index: int, target: String) -> void:
	var list := choices(name)
	if index < 0 or index >= list.size():
		return
	var k := knot(name)
	var body: Array = k["body"]
	var at: int = list[index]["line"]
	var line := String(body[at])
	var d := _divert_re.search(line)
	if d != null:
		line = line.substr(0, d.get_start()) + "-> " + target + line.substr(d.get_end())
	else:
		line = line.rstrip(" ") + " -> " + target
	body[at] = line


## Una riga del giocatore in fondo al riquadro, prima delle righe vuote finali.
func add_choice(name: String, text: String, target: String) -> void:
	var k := knot(name)
	if k.is_empty():
		return
	var body := _trimmed(k["body"])
	body.append("* [%s] -> %s" % [text, target if target != "" else "END"])
	k["body"] = body


static func _trimmed(lines: Array) -> Array:
	var out := lines.duplicate()
	while not out.is_empty() and String(out[out.size() - 1]).strip_edges() == "":
		out.remove_at(out.size() - 1)
	return out
