class_name LlmClient
extends Node
## Parla con un LLM locale sul PC (prova della voce, world/prova_llm/). Funziona con
## qualsiasi programma che offre l'API "stile OpenAI" su questo computer:
## LM Studio (porta 1234), Ollama (porta 11434) o il server di llama.cpp (porta 8080).
## Li prova in quest'ordine e usa il primo che risponde. Niente internet: solo 127.0.0.1.

signal status_changed(text: String, ok: bool)
signal replied(text: String, seconds: float)
signal failed(text: String)

const SERVERS := [
	{"name": "LM Studio", "url": "http://127.0.0.1:1234"},
	{"name": "Ollama", "url": "http://127.0.0.1:11434"},
	{"name": "llama.cpp", "url": "http://127.0.0.1:8080"},
]
## Quanto aspettare una risposta prima di arrendersi (il primo messaggio carica il
## modello in memoria e può metterci di più).
const REPLY_TIMEOUT := 180.0
const PROBE_TIMEOUT := 10.0

var server_name := ""
var base_url := ""
var model := ""
var busy := false


## Cerca un server acceso e il suo modello. Emette status_changed.
func connect_to_server() -> bool:
	server_name = ""
	base_url = ""
	model = ""
	status_changed.emit("Cerco il programma del modello sul PC…", false)
	for s: Dictionary in SERVERS:
		var res := await _request(str(s.url) + "/v1/models", HTTPClient.METHOD_GET, "", PROBE_TIMEOUT)
		if res.code != 200:
			continue
		var data: Variant = JSON.parse_string(res.body)
		var id := _pick_model(data)
		if id == "":
			status_changed.emit("%s è acceso ma non ha un modello caricato: scaricane uno e caricalo (vedi la guida)." % s.name, false)
			return false
		server_name = str(s.name)
		base_url = str(s.url)
		model = id
		status_changed.emit("Collegato a %s · modello: %s" % [server_name, model], true)
		return true
	status_changed.emit("Nessun modello trovato. Apri LM Studio, carica il modello e accendi il server (vedi docs/PROVA_LLM.md), poi premi «Ricollega».", false)
	return false


## Manda la conversazione al modello. Emette replied o failed.
func ask(body: Dictionary) -> void:
	if busy:
		return
	if base_url == "":
		failed.emit("Non sono collegato a nessun modello.")
		return
	busy = true
	var start := Time.get_ticks_msec()
	var res := await _request(base_url + "/v1/chat/completions", HTTPClient.METHOD_POST, JSON.stringify(body), REPLY_TIMEOUT)
	busy = false
	var seconds := (Time.get_ticks_msec() - start) / 1000.0
	if res.code != 200:
		failed.emit("Il modello non ha risposto (codice %d). %s" % [res.code, res.body.substr(0, 200)])
		return
	var data: Variant = JSON.parse_string(res.body)
	var text := _content(data)
	if text == "":
		if _reasoning(data) != "":
			failed.emit("Il modello ha passato tutto il tempo a ragionare e non ha risposto. In LM Studio spegni «Enable Thinking» nelle impostazioni del modello (vedi la guida).")
		else:
			failed.emit("Il modello ha risposto vuoto.")
		return
	replied.emit(text, seconds)


## Il primo modello di chat nell'elenco di /v1/models (salta quelli per gli embedding).
static func _pick_model(data: Variant) -> String:
	if not (data is Dictionary):
		return ""
	var list: Variant = (data as Dictionary).get("data", [])
	if not (list is Array):
		return ""
	for m: Variant in list:
		if m is Dictionary:
			var id := str((m as Dictionary).get("id", ""))
			if id != "" and not id.to_lower().contains("embed"):
				return id
	return ""


## Il testo della risposta in formato OpenAI (choices[0].message.content).
static func _content(data: Variant) -> String:
	if not (data is Dictionary):
		return ""
	var choices: Variant = (data as Dictionary).get("choices", [])
	if not (choices is Array) or (choices as Array).is_empty():
		return ""
	var first: Variant = (choices as Array)[0]
	if not (first is Dictionary):
		return ""
	var msg: Variant = (first as Dictionary).get("message", {})
	if msg is Dictionary:
		return str((msg as Dictionary).get("content", ""))
	return ""


## Il ragionamento che alcuni server mettono a parte (reasoning_content / reasoning).
static func _reasoning(data: Variant) -> String:
	if not (data is Dictionary):
		return ""
	var choices: Variant = (data as Dictionary).get("choices", [])
	if not (choices is Array) or (choices as Array).is_empty() or not ((choices as Array)[0] is Dictionary):
		return ""
	var msg: Variant = ((choices as Array)[0] as Dictionary).get("message", {})
	if not (msg is Dictionary):
		return ""
	var m := msg as Dictionary
	return str(m.get("reasoning_content", m.get("reasoning", "")))


class Result:
	var code := 0
	var body := ""


func _request(url: String, method: HTTPClient.Method, body: String, timeout: float) -> Result:
	var http := HTTPRequest.new()
	http.timeout = timeout
	add_child(http)
	var out := Result.new()
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := http.request(url, headers, method, body)
	if err != OK:
		http.queue_free()
		return out
	var r: Array = await http.request_completed
	http.queue_free()
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS:
		return out
	out.code = int(r[1])
	out.body = (r[3] as PackedByteArray).get_string_from_utf8()
	return out
