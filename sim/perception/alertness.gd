class_name Alertness
extends RefCounted
## Quanto un abitante è in guardia IN GENERALE. Awareness risponde a "mi sono accorto
## di te?"; l'allerta risponde a "c'è qualcosa che non va?": un rumore di scasso, una
## cosa sparita, uno sparo, un corpo per terra. Starà in `NpcMind.alertness`.
##
## Due numeri, tutti e due 0..1:
## - `level`, l'allarme del momento: sale di colpo con uno stimolo, tiene per un po' e
##   poi cala in ore di gioco (più in fretta se è andato a guardare e non c'era niente);
## - `unease`, l'inquietudine: resta per giorni dopo un fatto serio (un furto in casa, un
##   morto) e cambia le abitudini: porta a chiave, chiave di scorta ritirata, sonno leggero.
##
## Regole pure (R1, R11): niente nodi, tempo in ore di gioco. Cosa fare lo decide la
## mente (un'azione normale, `controllare`, pesata da check_pull()): niente comanda il
## corpo dall'alto. Vedi docs/schede/20_case_e_stanze.md.

enum State { CALM, WARY, SEARCHING, ALARMED }
## Cosa gli viene da fare (respond()): lo traduce in azioni la mente, non il corpo.
enum Response { NONE, LISTEN, CHECK, LOCK_UP, FETCH_HELP, FLEE }

## Soglie di `level` per ogni stato.
const WARY_AT := 0.25
const SEARCHING_AT := 0.5
const ALARMED_AT := 0.8
## L'inquietudine da sola non porta oltre "in guardia": conta al massimo così.
const UNEASE_CAP := 0.45

## Dopo uno stimolo l'allarme tiene per queste ore prima di calare (mezzo minuto vero).
const HOLD_HOURS := 0.2
## Quanto cala l'allarme per ora di gioco; e quante volte più in fretta dopo che è
## andato a vedere senza trovare niente.
const DECAY_PER_HOUR := 0.6
const CHECKED_DECAY := 3.0
## L'inquietudine passa in tre giorni.
const UNEASE_DECAY_PER_HOUR := 1.0 / 72.0
## Uno stimolo più debole non sposta il posto da controllare, finché quello di prima è fresco.
const STIMULUS_FRESH_HOURS := 0.5

## Da questa inquietudine in su tiene la porta sempre chiusa a chiave; da questa ritira
## la chiave di scorta; da questa dorme male (sente come da sveglio).
const LOCK_AT := 0.3
const HIDE_KEY_AT := 0.5
const LIGHT_SLEEP_AT := 0.4
## In allarme vede e sente fino a questo fattore in più, e ha fino a tanta pazienza in meno.
const MAX_ATTENTION := 1.5
const MIN_PATIENCE := 0.4
## Fegato (Assault.courage) da cui uno va a vedere di persona.
const CHECK_COURAGE := 25.0
## Curiosità da cui ci va anche con poco fegato, se non è un pericolo vero.
const CHECK_CURIOSITY := 65.0
## Quanto dell'allarme di un altro si attacca a chi lo vede o lo sente gridare.
const CONTAGION := 0.6

## Gli stimoli: quanto alzano l'allarme e quanta inquietudine lasciano. Chi chiama scala
## con la distanza (`scale` di raise()). Uno stimolo nuovo è una riga qui.
const STIMULI := {
	&"noise": {"level": 0.2, "unease": 0.0},            # un rumore che non torna
	&"thrown": {"level": 0.3, "unease": 0.0},           # una cosa lanciata che cade: è il modo di distrarre
	&"item_out_of_place": {"level": 0.15, "unease": 0.05},  # una cosa sua non dove l'aveva lasciata
	&"door_found_open": {"level": 0.35, "unease": 0.15},   # la porta che aveva chiuso è aperta
	&"stranger_at_night": {"level": 0.3, "unease": 0.1},
	&"lock_noise": {"level": 0.45, "unease": 0.1},      # qualcuno armeggia a una serratura
	&"missing_item": {"level": 0.4, "unease": 0.5},     # si accorge che manca qualcosa
	&"forced_lock": {"level": 0.6, "unease": 0.5},      # trova una serratura rotta
	&"intruder": {"level": 0.6, "unease": 0.4},         # uno in casa che non doveva esserci
	&"rumor_thief": {"level": 0.1, "unease": 0.35},     # "c'è un ladro in paese": poco adesso, a lungo
	&"fight": {"level": 0.6, "unease": 0.15},
	&"cry_for_help": {"level": 0.7, "unease": 0.1},
	&"gunshot": {"level": 0.9, "unease": 0.3},
	&"explosion": {"level": 1.0, "unease": 0.4},
	&"zombie": {"level": 1.0, "unease": 0.6},
	&"body": {"level": 1.0, "unease": 0.8},             # un corpo per terra
}
## Gli stimoli che sono un pericolo per chi va a vedere: lì non basta la curiosità.
const DANGERS: Array[StringName] = [&"gunshot", &"explosion", &"zombie", &"fight"]
## Quelli per cui si corre a chiamare qualcuno (l'autorità, un vicino) più che guardare.
const CALL_FOR: Array[StringName] = [&"body", &"cry_for_help"]

## Nomi a schermo (F3).
const NAMES := {State.CALM: "tranquillo", State.WARY: "in guardia", State.SEARCHING: "sta cercando", State.ALARMED: "in allarme"}
const CAUSE_NAMES := {
	&"noise": "un rumore", &"thrown": "qualcosa è caduto", &"item_out_of_place": "una cosa fuori posto",
	&"door_found_open": "la porta aperta", &"stranger_at_night": "uno sconosciuto di notte",
	&"lock_noise": "rumore di serratura", &"missing_item": "manca qualcosa", &"forced_lock": "serratura rotta",
	&"intruder": "uno in casa", &"rumor_thief": "voci di un ladro", &"fight": "una rissa",
	&"cry_for_help": "un grido", &"gunshot": "uno sparo", &"explosion": "un'esplosione",
	&"zombie": "uno zombie", &"body": "un corpo a terra",
}
const RESPONSE_NAMES := {Response.NONE: "niente", Response.LISTEN: "tende l'orecchio", Response.CHECK: "va a vedere",
	Response.LOCK_UP: "si chiude in casa", Response.FETCH_HELP: "corre a chiamare", Response.FLEE: "scappa"}

var level: float = 0.0
var unease: float = 0.0
## L'ultimo stimolo che conta: cosa, dove (posizione nel mondo e luogo), quando.
var cause: StringName = &""
var stimulus_pos := Vector3.ZERO
var stimulus_place: StringName = &""
var stimulus_hour: float = -1.0
## Chi pensa che sia stato (&"" = non lo sa).
var suspect: StringName = &""
## È già andato a guardare e non c'era niente.
var checked := false
var _hold_left: float = 0.0


## Quanto è in guardia adesso, contando l'inquietudine di fondo.
func effective() -> float:
	return maxf(level, minf(unease, 1.0) * UNEASE_CAP)


func state() -> State:
	var e := effective()
	if e >= ALARMED_AT:
		return State.ALARMED
	if e >= SEARCHING_AT:
		return State.SEARCHING
	if e >= WARY_AT:
		return State.WARY
	return State.CALM


## Quanto il carattere amplifica uno stimolo (0,75..1,25): i diffidenti e i curiosi si
## mettono in guardia prima.
static func sensitivity(p: Personality) -> float:
	if p == null:
		return 1.0
	return lerpf(0.75, 1.25, ((100.0 - p.trust) * 0.6 + p.curiosity * 0.4) / 100.0)


## Uno stimolo. `why` è una chiave di STIMULI, `where` il punto da cui viene, `scale`
## (0..1) quanto arriva forte (distanza, muri, sonno: lo decide chi chiama). Restituisce
## true se lo stato è salito (è il momento di una battuta o di una faccia).
func raise(why: StringName, where: Vector3, now: float, p: Personality = null, scale := 1.0, place: StringName = &"", who: StringName = &"") -> bool:
	var s: Dictionary = STIMULI.get(why, {})
	if s.is_empty() or scale <= 0.0:
		return false
	var before := state()
	var amount := float(s["level"]) * clampf(scale, 0.0, 1.0) * sensitivity(p)
	var stronger := amount >= level or stimulus_hour < 0.0 or now - stimulus_hour > STIMULUS_FRESH_HOURS
	# stimoli ripetuti si sommano a metà: tre rumori fanno più di uno, non tre volte tanto
	level = clampf(maxf(level, amount) + minf(level, amount) * 0.5, 0.0, 1.0)
	unease = clampf(unease + float(s["unease"]) * clampf(scale, 0.0, 1.0), 0.0, 1.0)
	_hold_left = HOLD_HOURS
	if stronger:
		# un fatto diverso senza un colpevole in vista non eredita il sospettato di prima
		if who != &"" or why != cause:
			suspect = who
		cause = why
		stimulus_pos = where
		stimulus_place = place
		stimulus_hour = now
		checked = false
	elif who != &"" and suspect == &"":
		suspect = who
	return state() > before


## L'allarme di un altro si attacca: vedere uno spaventato, o sentirlo gridare. `bond`
## (0..1) dice quanto gli crede (fiducia, stima). Non supera mai quello dell'altro.
func catch_from(other: Alertness, bond: float, now: float) -> bool:
	if other == null or other.state() < State.SEARCHING:
		return false
	var before := state()
	var got := other.level * CONTAGION * clampf(bond, 0.2, 1.0)
	if got <= level:
		return false
	level = got
	_hold_left = HOLD_HOURS
	cause = other.cause
	stimulus_pos = other.stimulus_pos
	stimulus_place = other.stimulus_place
	stimulus_hour = now
	suspect = other.suspect
	checked = false
	return state() > before


## È andato a vedere. `found` = ha trovato qualcosa (lo stimolo vero lo alzerà di nuovo
## per conto suo); altrimenti si calma in fretta.
func mark_checked(found := false) -> void:
	checked = not found
	if checked:
		_hold_left = 0.0


## Il tempo passa.
func tick(delta_hours: float) -> void:
	if delta_hours <= 0.0:
		return
	unease = maxf(0.0, unease - UNEASE_DECAY_PER_HOUR * delta_hours)
	var left := delta_hours
	if _hold_left > 0.0:
		var held := minf(_hold_left, left)
		_hold_left -= held
		left -= held
	if left > 0.0 and level > 0.0:
		level = maxf(0.0, level - DECAY_PER_HOUR * (CHECKED_DECAY if checked else 1.0) * left)
	if level <= 0.0 and cause != &"":
		cause = &""
		suspect = &""
		stimulus_place = &""
		stimulus_hour = -1.0
		checked = false


## Qualcuno l'ha rassicurato ("era il gatto", l'appuntato è passato): cala di `amount`.
func reassure(amount: float) -> void:
	level = maxf(0.0, level - amount)
	unease = maxf(0.0, unease - amount * 0.5)


## Vede e sente meglio: da moltiplicare per PerceptionRules.attention() (1..MAX_ATTENTION).
func attention_factor() -> float:
	return lerpf(1.0, MAX_ATTENTION, effective())


## Ha meno pazienza con chi trova fuori posto (RoomRules.patience(), YardRules): 1..MIN_PATIENCE.
func patience_factor() -> float:
	return lerpf(1.0, MIN_PATIENCE, effective())


## Tiene la porta a chiave qualunque sia la sua abitudine, e ritira la chiave di scorta.
func locks_door() -> bool:
	return unease >= LOCK_AT or state() >= State.SEARCHING


func hides_spare_key() -> bool:
	return unease >= HIDE_KEY_AT


## Dorme con un orecchio solo: lo stimolo d'udito non viene ridotto dal sonno.
func sleeps_lightly() -> bool:
	return unease >= LIGHT_SLEEP_AT


## C'è un posto da andare a guardare?
func has_lead() -> bool:
	return cause != &"" and stimulus_hour >= 0.0 and not checked


## Quanto "chiama" l'azione di andare a controllare (0..1), per la sua Consideration.
func check_pull() -> float:
	if not has_lead() or state() < State.SEARCHING:
		return 0.0
	return clampf((effective() - SEARCHING_AT) / (1.0 - SEARCHING_AT) * 0.6 + 0.4, 0.0, 1.0)


## Cosa gli viene da fare, secondo lo stato, la causa e il carattere. `courage` è
## Assault.courage() di adesso (fegato, salute, arma addosso); `child` = è un bambino;
## `at_home` = è in casa sua.
func respond(p: Personality, courage: float, child: bool, at_home: bool) -> Response:
	var st := state()
	if st == State.CALM:
		return Response.NONE
	if st == State.WARY:
		return Response.LISTEN
	if child:
		# un bambino non va a vedere: corre da un grande (o resta in casa)
		return Response.LOCK_UP if at_home else Response.FETCH_HELP
	var danger := cause in DANGERS
	var curious := p != null and p.curiosity >= CHECK_CURIOSITY
	if st == State.SEARCHING:
		if not has_lead():
			return Response.LISTEN
		if courage >= CHECK_COURAGE or (curious and not danger):
			return Response.CHECK
		return Response.LOCK_UP if at_home else Response.LISTEN
	# in allarme
	if cause in CALL_FOR:
		return Response.CHECK if courage >= Assault.FIGHT_AT and cause != &"body" else Response.FETCH_HELP
	if danger:
		if courage >= Assault.FIGHT_AT:
			return Response.CHECK
		return Response.LOCK_UP if at_home else Response.FLEE
	# roba sua: un intruso, una serratura rotta, una cosa sparita
	if courage >= CHECK_COURAGE:
		return Response.CHECK
	return Response.FETCH_HELP if not at_home else Response.LOCK_UP


## Una riga per F3: "sta cercando (rumore di serratura, 0.3 h fa) → va a vedere".
func describe(now: float) -> String:
	var out: String = NAMES[state()]
	if cause != &"":
		out += " (%s, %.1f h fa)" % [CAUSE_NAMES.get(cause, String(cause)), maxf(0.0, now - stimulus_hour)]
	if unease >= 0.05:
		out += ", inquieto %d%%" % roundi(unease * 100.0)
	return out


func to_dict() -> Dictionary:
	return {"level": level, "unease": unease, "cause": String(cause), "pos": [stimulus_pos.x, stimulus_pos.y, stimulus_pos.z],
		"place": String(stimulus_place), "hour": stimulus_hour, "suspect": String(suspect), "checked": checked, "hold": _hold_left}


static func from_dict(d: Dictionary) -> Alertness:
	var a := Alertness.new()
	a.level = clampf(float(d.get("level", 0.0)), 0.0, 1.0)
	a.unease = clampf(float(d.get("unease", 0.0)), 0.0, 1.0)
	a.cause = StringName(d.get("cause", ""))
	a.stimulus_pos = SaveCodec.vec3(d.get("pos", null))
	a.stimulus_place = StringName(d.get("place", ""))
	a.stimulus_hour = float(d.get("hour", -1.0))
	a.suspect = StringName(d.get("suspect", ""))
	a.checked = bool(d.get("checked", false))
	a._hold_left = float(d.get("hold", 0.0))
	return a
