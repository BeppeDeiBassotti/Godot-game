extends Node
## Autoload "AiPilot": la rete per gli abitanti guidati per intero da Claude Haiku
## (esperimento del 13/12/2026: solo Bill). Sottile: mette un MindPilot nella mente,
## guarda quando serve una decisione, la chiede al modello e la consegna. Cosa si può
## scegliere e come si legge la risposta lo dice la logica pura (sim/pilot/).
##
## - Interruttore "Bill AI" nel menu di pausa (Gameplay): WorldState.GAME_SETTINGS_PATH,
##   [gioco] bill_ai. È una preferenza di chi gioca, non della partita.
## - La chiave API è quella della sfera onnisciente: user://sfera_onnisciente.cfg
##   ([claude] api_key) sul PC di chi gioca, o la variabile ANTHROPIC_API_KEY. Mai nel
##   progetto.
## - Senza chiave, offline o dopo tre errori di fila Bill torna alla mente di sempre;
##   dopo PAUSE_SECONDS si riprova.
## - Ogni decisione finisce nel registro della partita (F4, categoria IA) con il perché,
##   e per intero (situazione mandata e risposta) in registri/bill_ai_<partita>.md.
## Vedi docs/BILL_AI.md.

## Una decisione presa: per la finestra di debug e i test sulla scena.
signal decided(npc_id: StringName, text: String, why: String)

## Gli abitanti guidati dal modello.
const PILOTED: Array[StringName] = [&"bill"]
const SETTINGS_PATH := "user://sfera_onnisciente.cfg"
const TIMEOUT := 25.0
## Secondi reali minimi tra due richieste per lo stesso abitante (limita la spesa).
const MIN_GAP_SECONDS := 20.0
## Dopo questi errori di fila si lascia stare per PAUSE_SECONDS.
const MAX_ERRORS := 3
const PAUSE_SECONDS := 120.0
const CHECK_SECONDS := 0.5

var enabled := true
var api_key := ""
## Perché adesso non guida ("" se guida): per il menu e F4.
var status := ""
var input_tokens := 0
var output_tokens := 0
var decisions := 0

var _busy := {}          # npc_id -> true mentre aspetta la risposta
var _last_request := {}  # npc_id -> secondi reali
var _errors := 0
var _paused_until := 0.0
var _check_in := 0.0
var _key_check_in := 0.0
var _record: FileAccess
var _was_guiding := false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(WorldState.GAME_SETTINGS_PATH) == OK:
		enabled = bool(cfg.get_value("gioco", "bill_ai", true))
	_load_key()


## Accende o spegne la guida del modello e lo ricorda per le prossime partite.
func set_enabled(on: bool) -> void:
	enabled = on
	var cfg := ConfigFile.new()
	cfg.load(WorldState.GAME_SETTINGS_PATH)
	cfg.set_value("gioco", "bill_ai", on)
	cfg.save(WorldState.GAME_SETTINGS_PATH)
	_errors = 0
	_paused_until = 0.0
	_sync()


func has_key() -> bool:
	return api_key.strip_edges() != ""


## Vero se il modello sta guidando davvero (acceso, con la chiave, rete su).
func guiding() -> bool:
	return enabled and has_key() and _now() >= _paused_until


## Costo stimato in dollari (prezzi di Claude Haiku 5.5, come la sfera).
func cost_dollars() -> float:
	return input_tokens * 0.10 / 1000000.0 + output_tokens * 0.50 / 1000000.0


func _load_key() -> void:
	var cfg := ConfigFile.new()
	api_key = ""
	if cfg.load(SETTINGS_PATH) == OK:
		api_key = str(cfg.get_value("claude", "api_key", ""))
	if api_key == "":
		api_key = OS.get_environment("ANTHROPIC_API_KEY")


func _process(delta: float) -> void:
	_check_in -= delta
	if _check_in > 0.0:
		return
	_check_in = CHECK_SECONDS
	if not has_key() and enabled:
		# la chiave può arrivare dopo (incollata nella sfera o nel dialogo con Bill)
		_key_check_in -= CHECK_SECONDS
		if _key_check_in <= 0.0:
			_key_check_in = 5.0
			_load_key()
	_sync()
	if not guiding() or GameClock.paused or WorldState.skipping.active:
		return
	for id in PILOTED:
		var mind: NpcMind = WorldState.minds.get(id)
		if mind == null or mind.pilot == null or _busy.has(id) or mind.is_dead() or mind.is_knocked_out():
			continue
		if _now() - float(_last_request.get(id, -INF)) < MIN_GAP_SECONDS:
			continue
		var pilot := mind.pilot
		if pilot.ask_now != "":
			_decide(mind, pilot.ask_now, true)
		elif pilot.ask_next and pilot.pending.is_empty():
			_decide(mind, "Stai per finire quello che fai: cosa fai dopo? (Se vuoi continuare, ripeti la stessa azione.)", false)


## Tiene allineati i MindPilot delle menti (che rinascono a ogni caricamento) con
## l'interruttore e lo stato della rete.
func _sync() -> void:
	var on := guiding()
	status = "" if on else ("spento" if not enabled else ("manca la chiave API" if not has_key() else "in pausa dopo errori di rete"))
	for id in PILOTED:
		var mind: NpcMind = WorldState.minds.get(id)
		if mind == null:
			continue
		if mind.pilot == null:
			mind.pilot = MindPilot.new()
			mind.pilot.ask_now = "Comincia la giornata."
		mind.pilot.enabled = enabled
		mind.pilot.active = on
	if on != _was_guiding:
		_was_guiding = on
		GameLog.add(EventLog.Kind.IA, "Bill AI: %s" % ("guida Claude Haiku" if on else "guida la mente di sempre (%s)" % status), PILOTED)


func _decide(mind: NpcMind, reason: String, now: bool) -> void:
	var id := mind.npc_id
	var pilot := mind.pilot
	_busy[id] = true
	_last_request[id] = _now()
	pilot.ask_now = ""
	pilot.ask_next = false
	var ctx := WorldState.make_context()
	var card := LiveVoice.card_for(id)
	var msg := PilotPrompt.decide_message(mind, ctx, WorldState.minds, reason)
	pilot.events.clear()
	var res := await _post(PilotPrompt.decide_body(PilotPrompt.decide_system(mind, card), str(msg.text)))
	_busy.erase(id)
	# nel frattempo si è caricata una partita o si è spento: la risposta non serve più
	if WorldState.minds.get(id) != mind or mind.pilot != pilot or not guiding():
		return
	if str(res.error) != "":
		_failed(mind, str(res.error), str(msg.text), "")
		return
	ctx = WorldState.make_context()
	var decision := PilotPrompt.read(res.data, msg.offered, ctx)
	var raw := PilotPrompt.response_text(res.data)
	if str(decision.error) != "":
		_failed(mind, str(decision.error), str(msg.text), raw)
		return
	_errors = 0
	decisions += 1
	var usage: Dictionary = (res.data as Dictionary).get("usage", {})
	input_tokens += int(usage.get("input_tokens", 0)) + int(usage.get("cache_read_input_tokens", 0)) + int(usage.get("cache_creation_input_tokens", 0))
	output_tokens += int(usage.get("output_tokens", 0))
	var text := PilotPrompt.describe(decision, RumorBus.names())
	var why := str(decision.why)
	pilot.pending = decision
	var applied := true
	if now or not pilot.own_current:
		applied = pilot.apply_now(mind, ctx)
	pilot.remember("%s %s%s" % [_clock(), text, ": " + why if why != "" else ""])
	GameLog.add(EventLog.Kind.IA, "%s (Haiku) decide: %s%s%s" % [mind.display_name, text, " · perché: " + why if why != "" else "",
		"" if applied else " · non si può più fare, sceglie la mente di sempre"], [id] as Array[StringName])
	_write_record(mind, reason, str(msg.text), raw)
	var say := str(decision.say)
	if say != "" and applied:
		_say(id, say)
	decided.emit(id, text, why)


func _failed(mind: NpcMind, error: String, sent: String, raw: String) -> void:
	_errors += 1
	mind.pilot.ask_now = "Riprova: l'ultima risposta non andava bene (%s)." % error
	GameLog.add(EventLog.Kind.IA, "%s (Haiku): decisione non arrivata: %s" % [mind.display_name, error], [mind.npc_id] as Array[StringName])
	_write_record(mind, "ERRORE: " + error, sent, raw)
	if _errors >= MAX_ERRORS:
		_errors = 0
		_paused_until = _now() + PAUSE_SECONDS
		_sync()


## La frase che ha deciso di dire ad alta voce, sopra la testa.
func _say(id: StringName, text: String) -> void:
	for n: Node in get_tree().get_nodes_in_group(&"npc"):
		var npc := n as Npc
		if npc != null and npc.mind != null and npc.mind.npc_id == id and npc.conversation_partner == null:
			npc.say_line(text)
			GameLog.add(EventLog.Kind.DIALOGO, "%s (Haiku, ad alta voce): «%s»" % [npc.mind.display_name, text], [id] as Array[StringName])
			return


## La situazione mandata e la risposta, per intero, accanto al registro della partita.
func _write_record(mind: NpcMind, reason: String, sent: String, raw: String) -> void:
	if _record == null:
		var path := GameLog.companion_path("bill_ai", "md")
		if path == "":
			return
		_record = FileAccess.open(path, FileAccess.WRITE)
		if _record == null:
			return
		_record.store_line("# Le decisioni di Bill guidato da Claude Haiku\n")
		_record.store_line("Partita del registro %s, modello %s.\n" % [GameLog.file_path.get_file(), LiveVoice.MODEL])
	_record.store_line("## %s · %s · %s\n" % [_clock(), mind.display_name, reason])
	_record.store_line("Risposta:\n\n```\n%s\n```\n" % raw)
	_record.store_line("<details><summary>Situazione mandata</summary>\n\n```\n%s\n```\n\n</details>\n" % sent)
	_record.store_line("_Finora: %d decisioni, %d token letti e %d scritti, circa %.3f $._\n" % [decisions, input_tokens, output_tokens, cost_dollars()])
	_record.flush()


func _post(body: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)
	var err := http.request(LiveVoice.API_URL, LiveVoice.headers(api_key), HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"error": "richiesta non partita (errore %d)" % err, "data": null}
	var r: Array = await http.request_completed
	http.queue_free()
	var result: int = r[0]
	var code: int = r[1]
	var text := (r[3] as PackedByteArray).get_string_from_utf8()
	if result == HTTPRequest.RESULT_TIMEOUT:
		return {"error": "Claude non ha risposto in tempo", "data": null}
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"error": "niente connessione (offline?)", "data": null}
	var data: Variant = JSON.parse_string(text)
	if code != 200:
		if data is Dictionary and (data as Dictionary).get("error") is Dictionary:
			return {"error": "errore %d: %s" % [code, str(((data as Dictionary).error as Dictionary).get("message", ""))], "data": null}
		return {"error": "l'API ha risposto con il codice %d" % code, "data": null}
	return {"error": "", "data": data}


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## "g2 14:05", come le righe del registro della partita.
static func _clock() -> String:
	var t := GameClock.time
	return "g%d %02d:%02d" % [t.day(), t.hour_int(), t.minute()]
