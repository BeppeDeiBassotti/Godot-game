class_name MindPilot
extends RefCounted
## Un abitante guidato da fuori (esperimento del 13/12/2026: Bill guidato da Claude Haiku).
## Sta in `NpcMind.pilot` (null per tutti gli altri) e non decide niente da solo: tiene la
## decisione arrivata dal modello e la porge alla mente quando questa sceglie.
##
## Le regole del mondo restano della simulazione: il modello sceglie **tra le azioni che
## la mente può fare adesso** (PilotPrompt.options: porte chiuse, soldi, orari dei posti),
## chi è terrorizzato o a terra non lo ascolta, e il corpo segue come sempre
## `mind.current`. Quello che cambia è chi sceglie: al posto dei punteggi (Utility AI),
## dell'agenda e dei bisogni urgenti, che al modello vengono solo raccontati.
##
## Se `active` è falso (interruttore spento, chiave mancante, rete giù) la mente fa
## tutto come prima. La rete sta in autoload/ai_pilot.gd; lo stato non si salva.

## Le due azioni in più che il modello può scegliere oltre a quelle della scheda.
const GO_ID := &"pilota_andare"
const TALK_ID := &"pilota_parlare"
## Quante ore di gioco prima della fine dell'azione si chiede già la prossima.
const AHEAD_HOURS := 0.2
## Ogni quante ore di gioco si richiede comunque "continui o cambi?".
const CHECK_IN_HOURS := 1.0
## Quante decisioni passate ricordare al modello.
const HISTORY := 6

## L'interruttore "Bill AI" del menu (acceso anche senza chiave).
var enabled := true
## Vero quando il modello sta guidando davvero (interruttore, chiave, rete).
var active := false
## La decisione arrivata e non ancora presa dalla mente ({} se non c'è): vedi PilotPrompt.read().
var pending: Dictionary = {}
## Perché serve una decisione **subito** ("" = non serve).
var ask_now := ""
## Vero se serve la prossima decisione (l'azione in corso sta per finire).
var ask_next := false
## L'azione in corso l'ha scelta il modello (falso: l'ha scelta la mente, per ripiego).
var own_current := false
## Con chi vuole parlare (&"" = con chi capita).
var talk_to: StringName = &""
## Le cose che ha deciso di raccontare (Memory.key()); il resto lo tiene per sé.
var tell: Array[String] = []
## Il perché dell'ultima decisione, con le sue parole.
var last_why := ""
## Le ultime decisioni, in parole ("g2 14:05 Bighellonare in piazza: perché…").
var history: PackedStringArray = []
## Cose successe da raccontare al modello alla prossima richiesta (porta chiusa…).
var events: PackedStringArray = []
## Ora di gioco dell'ultima decisione presa.
var decided_at := -INF

var _go: NpcAction
var _talk: TalkAction
var _nudged := ""


## "Andare in un posto e guardarsi intorno": il posto lo mette la decisione.
func go_action() -> NpcAction:
	if _go == null:
		_go = NpcAction.new()
		_go.id = GO_ID
		_go.display_name = "Andare in un posto e stare lì a guardare"
		_go.duration_hours = 0.5
		_go.animation = &"guardarsi_intorno"
		_go.satisfies = {&"divertimento": 8.0}
	return _go


## "Andare da qualcuno a parlare": il posto è quello dove sta la persona.
func talk_action() -> TalkAction:
	if _talk == null:
		_talk = TalkAction.new()
		_talk.id = TALK_ID
		_talk.display_name = "Andare da qualcuno a parlare"
		_talk.duration_hours = 0.5
		_talk.animation = &"parlare"
		_talk.satisfies = {&"socialita": 15.0}
	return _talk


## La mente sta scegliendo: se c'è una decisione valida la prende (e si svuota),
## altrimenti null (sceglie la mente) e chiede subito una decisione al modello.
func take(mind: NpcMind, ctx: WorldContext) -> NpcAction:
	var d := pending
	pending = {}
	var action: NpcAction = d.get("action")
	if action == null or not PilotPrompt.can_do(mind, action, ctx, d.get("place", &"")):
		own_current = false
		if ask_now == "":
			ask_now = "Hai finito (o hai dovuto lasciare) quello che facevi."
		return null
	talk_to = d.get("talk_to", &"")
	tell.assign(d.get("tell", []))
	last_why = str(d.get("why", ""))
	if action.id == GO_ID or action.id == TALK_ID:
		action.target_place = d.get("place", &"")
	_place = d.get("place", &"") if action.target_tag != &"" else &""
	own_current = true
	ask_now = ""
	ask_next = false
	_nudged = ""
	decided_at = ctx.total_hours()
	return action


var _place: StringName = &""


## Il posto scelto dal modello per un'azione che ne ammette più d'uno (bere: quale fontana).
func target_for(action: NpcAction, chosen: StringName) -> StringName:
	return _place if own_current and _place != &"" and action.target_tag != &"" else chosen


## La decisione è arrivata mentre faceva altro: la applica adesso. Falso se non si può
## (terrorizzato, a terra) o se non è più valida.
func apply_now(mind: NpcMind, ctx: WorldContext) -> bool:
	if pending.is_empty() or mind.is_knocked_out() or MoodRules.has(mind, MoodRules.TERRIFIED, ctx.total_hours()):
		pending = {}
		return false
	var same: bool = pending.get("action") == mind.current and own_current \
		and (pending.get("place", &"") in [&"", mind.current_target])
	if same:
		# continua: cambiano solo con chi parla e cosa racconta
		talk_to = pending.get("talk_to", &"")
		tell.assign(pending.get("tell", []))
		last_why = str(pending.get("why", ""))
		decided_at = ctx.total_hours()
		pending = {}
		ask_now = ""
		return true
	var action := take(mind, ctx)
	if action == null:
		return false
	mind.switch_to(action, ctx)
	return true


## A ogni tick della mente: guarda se è ora di chiedere una decisione (l'azione sta per
## finire, un bisogno è urgente, è l'ora di un impegno, è passato un po').
func watch(mind: NpcMind, ctx: WorldContext) -> void:
	if mind.current == null:
		return
	var now := ctx.total_hours()
	if mind.current.duration_hours - mind.current_elapsed <= AHEAD_HOURS and pending.is_empty():
		ask_next = true
	if mind.is_asleep():
		return  # chi dorme non ci ripensa: si chiede solo verso la fine
	var urgent := mind.lowest_need()
	if urgent != null and urgent.value < NpcMind.URGENT_NEED and not NpcMind.really_satisfies(mind.current, urgent.id):
		_nudge("Un bisogno è diventato urgente: %s." % String(urgent.id))
		return
	var due := mind.agenda.due(now)
	if not due.is_empty() and not (due["actions"] as Array).has(String(mind.current.id)):
		_nudge("È l'ora di un impegno: %s." % ", ".join(PackedStringArray(due["actions"] as Array)))
		return
	if now - decided_at >= CHECK_IN_HOURS and pending.is_empty():
		decided_at = now
		ask_now = "È passata un'ora: continui o cambi?"


## Una cosa successa che il modello deve sapere alla prossima decisione.
func note(text: String) -> void:
	if not events.has(text):
		events.append(text)
	if events.size() > 6:
		events.remove_at(0)


## Segna la decisione presa nella storia breve che torna al modello.
func remember(line: String) -> void:
	history.append(line)
	if history.size() > HISTORY:
		history.remove_at(0)


## Con chi parlare tra i presenti liberi (&"" = sceglie la mente come sempre).
func partner(free: Array[StringName]) -> StringName:
	return talk_to if talk_to != &"" and free.has(talk_to) else &""


## Lo stesso motivo non si richiede due volte di fila: se il modello ha già deciso
## sapendolo (ha sete e resta dov'è), va bene così fino alla prossima decisione.
func _nudge(reason: String) -> void:
	if _nudged == reason:
		return
	_nudged = reason
	ask_now = reason
