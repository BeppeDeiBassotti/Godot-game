class_name ClaudeLink
extends Node
## La sfera onnisciente parla con Claude (API Messages di Anthropic, via internet).
## Fa il giro: domanda → il modello chiede strumenti → SphereTools li esegue (sola
## lettura) → risultati al modello → … → risposta. La conversazione sta in ClaudeChat.
##
## La chiave API è dello sviluppatore e resta SOLO sul suo PC: in
## user://sfera_onnisciente.cfg (su Windows in %APPDATA%\Godot\app_userdata\...),
## fuori dalla cartella del progetto, quindi mai su GitHub. In alternativa si legge la
## variabile d'ambiente ANTHROPIC_API_KEY.
##
## Ogni domanda e risposta resta scritta, per sistemare dopo quello che non va: una riga
## SFERA nel registro della partita (GameLog, F4) e la chat intera in un file accanto,
## registri/sfera_<orario della partita>.md (GameLog.companion_path). La chiave no.

signal status(text: String)
signal answered(text: String)
signal failed(text: String)

const SETTINGS_PATH := "user://sfera_onnisciente.cfg"
const REQUEST_TIMEOUT := 120.0

const SYSTEM_PROMPT := """Sei la Sfera onnisciente: uno strumento di debug dentro Pianvecchio, un gioco Godot in prima persona ambientato in una frazione di montagna del nord Italia, con pochi abitanti simulati in profondità (bisogni, Utility AI che sceglie le azioni con punteggi, agenda di impegni, ricordi con peso e decadimento, stima e rapporti, percezione con vista e udito, voci che passano di bocca in bocca deformandosi, segreti, umori forti come "terrorizzato").

Chi ti scrive è lo sviluppatore che sta giocando: vuole capire cosa succede nella simulazione e perché. Sai tutto: puoi rivelare segreti, pensieri e numeri.

Come lavori:
- Guarda sempre i dati con gli strumenti prima di rispondere; non inventare. Se i dati non bastano per dire il perché, dillo e di' cosa manca.
- Ci sono anche animali con un nome e un padrone: Otto è il cane di Ottavio (non Ottavio!), la Contessa è il maiale da tartufi di Ernesto, Bianchina la capra di Tóni, Ginevra la capra di Ottavio, più il cavallo. Per qualunque domanda su un animale o una "bestia" usa lo strumento animali. Se un nome può essere sia un animale sia un abitante, controlla entrambi.
- Per una domanda su un abitante leggi la sua scheda; per "perché ha fatto X" guarda anche i ricordi e il registro.
- Rispondi in italiano, breve e concreto (poche frasi o un elenco corto), citando i numeri che spiegano il comportamento (punteggi delle azioni, umore, percezione, stima, peso dei ricordi).
- Se vedi qualcosa che sembra un difetto del gioco (un abitante bloccato, una reazione sbagliata, un errore nel registro), segnalalo in una riga che comincia con "Possibile difetto:".
- Non hai modo di cambiare il gioco: puoi solo guardare."""

var chat := ClaudeChat.new(SYSTEM_PROMPT, SphereToolList.DEFINITIONS)
var tools: SphereTools
var busy := false
var api_key := ""
## Mostrare la sfera che segue il giocatore.
var show_sphere := true
## Il file della chat di questa partita (vuoto se il registro è spento).
var record_path := ""
## Quanto di una risposta finisce nella riga del registro (la risposta intera è nel file).
const LOG_ANSWER_CHARS := 300

var _record: FileAccess


func _ready() -> void:
	tools = SphereTools.new(get_tree())
	load_settings()


func has_key() -> bool:
	return api_key.strip_edges() != ""


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		api_key = str(cfg.get_value("claude", "api_key", ""))
		show_sphere = bool(cfg.get_value("sfera", "visibile", true))
	if api_key == "":
		api_key = OS.get_environment("ANTHROPIC_API_KEY")


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("claude", "api_key", api_key)
	cfg.set_value("sfera", "visibile", show_sphere)
	cfg.save(SETTINGS_PATH)


func set_key(key: String) -> void:
	api_key = key.strip_edges()
	save_settings()


## Fa una domanda. Emette status durante il lavoro, poi answered o failed.
func ask(question: String, context: String = "") -> void:
	if busy or question.strip_edges() == "":
		return
	if not has_key():
		failed.emit("Manca la chiave API: incollala qui sotto (vedi la guida in docs/SFERA_ONNISCIENTE.md).")
		return
	busy = true
	chat.ask(question, context)
	_record_question(question, context)
	status.emit("Ci penso…")
	while true:
		var res := await _post(chat.body())
		if res.error != "":
			chat.abandon_question()
			busy = false
			_record_reply("Errore", str(res.error))
			failed.emit(res.error)
			return
		var step := chat.read_response(res.data)
		if step.kind == "error":
			chat.abandon_question()
			busy = false
			_record_reply("Errore", str(step.text))
			failed.emit(str(step.text))
			return
		if step.kind == "answer":
			busy = false
			_record_reply("Risposta", str(step.text))
			answered.emit(str(step.text))
			return
		var results: Array = []
		var names: PackedStringArray = []
		for tool_call: Dictionary in step.calls:
			names.append(_tool_label(str(tool_call.name), tool_call.input))
			var out := tools.run(str(tool_call.name), tool_call.input)
			results.append({"id": tool_call.id, "text": out.text, "error": out.error})
		status.emit("Guardo: " + ", ".join(names) + "…")
		_record_line("_guarda: %s_" % ", ".join(names))
		chat.add_results(results)


func new_conversation() -> void:
	if not busy:
		chat.reset()
		_record_line("\n---\n\n_Nuova conversazione._\n")


func _record_question(question: String, context: String) -> void:
	GameLog.add(EventLog.Kind.SFERA, "Domanda: " + question)
	_record_line("## %s · Domanda\n\n%s\n\n_contesto: %s_\n" % [_clock(), question, context])


func _record_reply(title: String, text: String) -> void:
	var short := text.replace("\n", " ")
	if short.length() > LOG_ANSWER_CHARS:
		short = short.substr(0, LOG_ANSWER_CHARS) + "… (intera in %s)" % record_path.get_file()
	GameLog.add(EventLog.Kind.SFERA, "%s: %s" % [title, short])
	_record_line("\n**%s** (%s, %d token letti e %d scritti finora, circa %.3f $):\n\n%s\n" % [title,
		_clock(), chat.input_tokens, chat.output_tokens, chat.cost_dollars(), text])


## Aggiunge testo al file della chat; lo crea alla prima domanda della partita.
func _record_line(text: String) -> void:
	if _record == null:
		record_path = GameLog.companion_path("sfera", "md")
		if record_path == "":
			return
		_record = FileAccess.open(record_path, FileAccess.WRITE)
		if _record == null:
			record_path = ""
			return
		_record.store_line("# Chat con la sfera onnisciente")
		_record.store_line("")
		_record.store_line("Partita del registro %s, modello %s." % [GameLog.file_path.get_file(), ClaudeChat.MODEL])
		_record.store_line("")
	_record.store_line(text)
	_record.flush()


func _post(body: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT
	add_child(http)
	var err := http.request(ClaudeChat.API_URL, ClaudeChat.headers(api_key), HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"error": "Non riesco a mandare la richiesta (errore %d)." % err, "data": null}
	var r: Array = await http.request_completed
	http.queue_free()
	var result: int = r[0]
	var code: int = r[1]
	var text := (r[3] as PackedByteArray).get_string_from_utf8()
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"error": "Niente connessione con Anthropic (sei offline? codice %d)." % result, "data": null}
	var data: Variant = JSON.parse_string(text)
	if code != 200:
		if data is Dictionary:
			return {"error": ClaudeChat.error_text(data), "data": null}
		return {"error": "L'API ha risposto con il codice %d." % code, "data": null}
	return {"error": "", "data": data}


static func _tool_label(tool_name: String, input: Variant) -> String:
	var who := ""
	if input is Dictionary:
		who = str((input as Dictionary).get("chi", ""))
	return tool_name.replace("_", " ") + ("" if who == "" else " di " + who)


## "g2 14:05", come le righe del registro della partita.
static func _clock() -> String:
	var t := GameClock.time
	return "g%d %02d:%02d" % [t.day(), t.hour_int(), t.minute()]
