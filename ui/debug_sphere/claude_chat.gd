class_name ClaudeChat
extends RefCounted
## La conversazione con Claude della sfera onnisciente (ui/debug_sphere/): costruisce
## il corpo della richiesta all'API Messages di Anthropic e legge le risposte.
## Logica pura, senza rete né autoload: la rete la fa ClaudeLink, i dati li dà
## SphereTools. Così si prova nei test.
##
## La storia è solo in aggiunta (mai riscritta): i blocchi "thinking" che il modello
## restituisce vanno rimandati identici insieme ai risultati degli strumenti.

const MODEL := "claude-haiku-5-5"
const API_URL := "https://api.anthropic.com/v1/messages"
const API_VERSION := "2026-10-21"
const MAX_TOKENS := 8000
## Quanto ragiona: "medium" è il punto giusto tra velocità e risposte sensate.
const EFFORT := "medium"
## Oltre questi giri di strumenti per una sola domanda la sfera si ferma.
const MAX_TOOL_ROUNDS := 8
## Un risultato di strumento più lungo di così viene tagliato (con un avviso al modello).
const MAX_RESULT_CHARS := 16000

var system_prompt := ""
var tools: Array = []
## I messaggi della conversazione, nel formato dell'API ({role, content}).
var messages: Array = []
## Giri di strumenti fatti per la domanda in corso.
var rounds := 0
## Token usati in tutta la conversazione (per il costo, mostrato nella finestra).
var input_tokens := 0
var output_tokens := 0


func _init(p_system: String = "", p_tools: Array = []) -> void:
	system_prompt = p_system
	tools = p_tools


## Aggiunge la domanda dello sviluppatore. `context` è una riga di contesto (ora, dove
## sei) che viaggia con la domanda, non nel prompt di sistema (che resta fisso).
func ask(question: String, context: String = "") -> void:
	rounds = 0
	var text := question if context == "" else "%s\n\n[contesto: %s]" % [question, context]
	messages.append({"role": "user", "content": [{"type": "text", "text": text}]})


## Il corpo JSON della prossima richiesta.
func body() -> Dictionary:
	var b := {
		"model": MODEL,
		"max_tokens": MAX_TOKENS,
		"system": system_prompt,
		"messages": messages,
		"thinking": {"type": "adaptive"},
		"output_config": {"effort": EFFORT},
	}
	if not tools.is_empty():
		b["tools"] = tools
	return b


## Gli header HTTP per la chiave data.
static func headers(api_key: String) -> PackedStringArray:
	return PackedStringArray([
		"content-type: application/json",
		"x-api-key: " + api_key,
		"anthropic-version: " + API_VERSION,
	])


## Legge una risposta dell'API (già decodificata da JSON) e la aggiunge alla storia.
## Ritorna {kind, text, calls}:
##   kind "answer": `text` è la risposta finale;
##   kind "tools": `calls` = [{id, name, input}] da eseguire, poi add_results();
##   kind "error": `text` spiega cosa è andato storto, in italiano.
func read_response(data: Variant) -> Dictionary:
	if not data is Dictionary:
		return {"kind": "error", "text": "Risposta illeggibile dall'API.", "calls": []}
	var d: Dictionary = data
	if d.get("type", "") == "error":
		return {"kind": "error", "text": error_text(d), "calls": []}
	var usage: Dictionary = d.get("usage", {})
	input_tokens += int(usage.get("input_tokens", 0)) + int(usage.get("cache_read_input_tokens", 0)) + int(usage.get("cache_creation_input_tokens", 0))
	output_tokens += int(usage.get("output_tokens", 0))
	var content: Array = d.get("content", [])
	var stop := str(d.get("stop_reason", ""))
	if stop == "refusal":
		# Una risposta rifiutata non entra nella storia: la domanda resta senza seguito.
		_drop_last_question()
		return {"kind": "error", "text": "Il modello ha rifiutato di rispondere a questa domanda.", "calls": []}
	# Il contenuto dell'assistente torna nella storia così com'è (thinking compresi).
	messages.append({"role": "assistant", "content": content})
	var text := _text_of(content)
	var calls: Array = []
	for block: Variant in content:
		if block is Dictionary and (block as Dictionary).get("type", "") == "tool_use":
			var b: Dictionary = block
			calls.append({"id": str(b.get("id", "")), "name": str(b.get("name", "")), "input": b.get("input", {})})
	if stop == "tool_use" and not calls.is_empty():
		rounds += 1
		return {"kind": "tools", "text": text, "calls": calls}
	if text == "":
		text = "(nessuna risposta: il modello si è fermato per %s)" % (stop if stop != "" else "motivo sconosciuto")
	elif stop == "max_tokens":
		text += "\n(risposta tagliata: troppo lunga)"
	return {"kind": "answer", "text": text, "calls": []}


## Aggiunge i risultati degli strumenti, tutti in un solo messaggio. `results`:
## [{id, text, error}] nello stesso ordine delle chiamate.
func add_results(results: Array) -> void:
	var blocks: Array = []
	for r: Dictionary in results:
		var text := str(r.get("text", ""))
		if text.length() > MAX_RESULT_CHARS:
			text = text.substr(0, MAX_RESULT_CHARS) + "\n[…tagliato: chiedi qualcosa di più preciso]"
		if text == "":
			text = "(vuoto)"
		var block := {"type": "tool_result", "tool_use_id": str(r.get("id", "")), "content": text}
		if bool(r.get("error", false)):
			block["is_error"] = true
		blocks.append(block)
	if rounds >= MAX_TOOL_ROUNDS:
		blocks.append({"type": "text", "text": "Basta strumenti: rispondi adesso con quello che sai."})
	messages.append({"role": "user", "content": blocks})


## Quando una richiesta fallisce (rete, chiave), la domanda rimasta senza risposta va
## tolta, così la storia resta valida per la prossima.
func abandon_question() -> void:
	# Torna indietro fino all'ultima domanda scritta dallo sviluppatore (compresa).
	while not messages.is_empty():
		var m: Dictionary = messages.pop_back()
		if m.get("role", "") == "user" and _is_question(m):
			return


func reset() -> void:
	messages.clear()
	rounds = 0


## Costo stimato in dollari ai prezzi di Claude Haiku 5.5 (0,10 $ / 0,50 $ per milione di token).
func cost_dollars() -> float:
	return input_tokens * 0.10 / 1000000.0 + output_tokens * 0.50 / 1000000.0


## Un errore dell'API, spiegato in italiano.
static func error_text(d: Dictionary) -> String:
	var err: Dictionary = d.get("error", {})
	var kind := str(err.get("type", ""))
	var msg := str(err.get("message", ""))
	match kind:
		"authentication_error":
			return "La chiave API non è valida. Controlla di averla copiata tutta (comincia con sk-ant-)."
		"permission_error":
			return "La chiave non ha il permesso di usare questo modello."
		"rate_limit_error":
			return "Troppe domande in poco tempo: aspetta qualche secondo e riprova."
		"overloaded_error":
			return "I server di Anthropic sono occupati: riprova tra poco."
		"invalid_request_error":
			if msg.to_lower().contains("credit"):
				return "Il credito dell'account Anthropic è finito: ricaricalo su console.anthropic.com (Billing)."
			return "Richiesta rifiutata dall'API: " + msg
	return "Errore dell'API (%s): %s" % [kind, msg]


static func _text_of(content: Array) -> String:
	var parts: PackedStringArray = []
	for block: Variant in content:
		if block is Dictionary and (block as Dictionary).get("type", "") == "text":
			parts.append(str((block as Dictionary).get("text", "")))
	return "\n".join(parts).strip_edges()


static func _is_question(m: Dictionary) -> bool:
	var content: Variant = m.get("content", [])
	if content is Array:
		for block: Variant in content:
			if block is Dictionary and (block as Dictionary).get("type", "") == "tool_result":
				return false
	return true


func _drop_last_question() -> void:
	abandon_question()
