class_name DialogueAiVoice
extends Node
## La voce con Claude nella finestra di dialogo (figlio di DialogueBox): per gli abitanti
## con una scheda in data/voce_ai/ (per ora solo Ernesto) il giocatore può sempre
## scrivere, e la risposta la dice Claude Haiku con la voce del personaggio.
##
## Cosa risponde lo decide la simulazione (DialogueSession.say_text, poi LiveVoice):
## qui c'è solo la rete. Se manca la chiave, se si è offline o la risposta non arriva
## in tempo, si usa la battuta scritta del gioco e basta.
##
## La chiave API è la stessa della sfera onnisciente: user://sfera_onnisciente.cfg
## (sezione [claude], api_key), sul PC del giocatore, fuori dalla cartella del progetto,
## quindi mai su GitHub; oppure la variabile d'ambiente ANTHROPIC_API_KEY.

const SETTINGS_PATH := "user://sfera_onnisciente.cfg"
## Oltre questo tempo si lascia stare e si mostra la battuta scritta.
const TIMEOUT := 20.0
const KEY_PREFIX := "sk-ant-"

var api_key := ""
## Spento a mano nel file delle impostazioni ([voce_ai] attiva = false).
var enabled := true
## Un errore dell'ultima richiesta, da mostrare in piccolo ("" se è andata bene).
var last_error := ""
## Le conversazioni già fatte, per abitante: [{role, content}] (solo per questa partita).
var histories: Dictionary = {}
var busy := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		api_key = str(cfg.get_value("claude", "api_key", ""))
		enabled = bool(cfg.get_value("voce_ai", "attiva", true))
	if api_key == "":
		api_key = OS.get_environment("ANTHROPIC_API_KEY")


func has_key() -> bool:
	return api_key.strip_edges() != ""


## Vero se la frase scritta è una chiave API incollata nel campo.
static func looks_like_key(text: String) -> bool:
	return text.strip_edges().begins_with(KEY_PREFIX)


## Salva la chiave nello stesso file della sfera, senza toccare le altre impostazioni.
func set_key(key: String) -> void:
	api_key = key.strip_edges()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("claude", "api_key", api_key)
	cfg.save(SETTINGS_PATH)


## Rilegge la chiave se ancora non c'è: il giocatore può averla messa nella sfera (F2)
## dopo che la finestra di dialogo era già nata.
func refresh() -> void:
	if not has_key():
		load_settings()


## Vero se con questo abitante si parla con Claude (scheda presente e voce accesa).
func speaks_for(mind: NpcMind) -> bool:
	if not enabled or mind == null or not LiveVoice.has_card(mind.npc_id):
		return false
	return pilots(mind) or not LiveVoice.card_for(mind.npc_id).pilot_only


## Vero se l'abitante è guidato per intero dal modello (interruttore "Bill AI" acceso):
## allora decide lui cosa dire, e anche le righe dei menu le dice con parole sue.
static func pilots(mind: NpcMind) -> bool:
	return mind != null and mind.pilot != null and mind.pilot.enabled


## La battuta detta da Claude per il turno appena giocato. `scripted` è quella che ha
## scritto il gioco (DialogueSession.npc_line dopo say_text). "" se non è arrivata:
## allora si mostra `scripted` (e last_error dice perché).
## `menu_row` vero se il giocatore ha scelto una riga dei menu (solo con chi è guidato
## per intero): la battuta del gioco racconta cose già successe.
func reply(s: DialogueSession, ctx: WorldContext, player_text: String, scripted: String, menu_row := false) -> String:
	last_error = ""
	if not has_key():
		last_error = "Manca la chiave API"
		return ""
	var mind := s.mind
	_rng.seed = hash(String(mind.npc_id)) + int(ctx.total_hours())
	var card := LiveVoice.card_for(mind.npc_id)
	var system := ""
	var turn := ""
	if pilots(mind):
		system = PilotPrompt.talk_system(mind, card, s.available_topics(), s.rapport(), _rng)
		turn = PilotPrompt.talk_turn(mind, s, ctx, player_text, scripted, menu_row or not LiveVoice.is_free(s))
	else:
		system = LiveVoice.system_prompt(mind, card, s.available_topics(), s.rapport(), _rng)
		turn = LiveVoice.turn_message(mind, s, ctx, player_text, scripted, LiveVoice.is_free(s))
	var history: Array = histories.get(mind.npc_id, [])
	var body := LiveVoice.request_body(system, LiveVoice.messages(history, turn))
	busy = true
	var res := await _post(body)
	busy = false
	if str(res.error) != "":
		last_error = str(res.error)
		return ""
	var read := LiveVoice.read_response(res.data, mind.display_name)
	if str(read.error) != "":
		last_error = str(read.error)
		return ""
	var text := str(read.text)
	# nella storia restano solo le frasi dette, non la situazione di ogni turno
	history.append({"role": "user", "content": player_text.strip_edges()})
	history.append({"role": "assistant", "content": text})
	if history.size() > LiveVoice.HISTORY_MESSAGES * 2:
		history = history.slice(history.size() - LiveVoice.HISTORY_MESSAGES * 2)
	histories[mind.npc_id] = history
	return text


func _post(body: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)
	var err := http.request(LiveVoice.API_URL, LiveVoice.headers(api_key), HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"error": "Richiesta non partita (errore %d)" % err, "data": null}
	var r: Array = await http.request_completed
	http.queue_free()
	var result: int = r[0]
	var code: int = r[1]
	var text := (r[3] as PackedByteArray).get_string_from_utf8()
	if result == HTTPRequest.RESULT_TIMEOUT:
		return {"error": "Claude non ha risposto in tempo", "data": null}
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"error": "Niente connessione (offline?)", "data": null}
	var data: Variant = JSON.parse_string(text)
	if code != 200:
		if data is Dictionary and (data as Dictionary).get("error") is Dictionary:
			return {"error": "Errore %d: %s" % [code, str(((data as Dictionary).error as Dictionary).get("message", ""))], "data": null}
		return {"error": "L'API ha risposto con il codice %d" % code, "data": null}
	return {"error": "", "data": data}
