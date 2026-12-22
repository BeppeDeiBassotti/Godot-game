class_name Awareness
extends RefCounted
## Quanto un NPC si è accorto di un altro personaggio (di solito il giocatore).
## È un "misuratore" 0..1 che sale con ciò che vede e sente e scende quando non
## percepisce niente: è la base di furti, allerta e, in futuro, fiducia e proprietà.
## Il tempo è in ore di gioco (R11): 1 secondo reale = 1/150 di ora (GameTime.REAL_SECONDS_PER_GAME_HOUR).

enum State { UNAWARE, SUSPICIOUS, DETECTED }

## Velocità di salita per stimolo pieno, in "misuratori" per ora di gioco
## (un'ora di gioco = 150 secondi veri: 225 = da zero a pieno in due terzi di secondo
## guardando da vicino). Erano 90, 30 e 18, tarati quando l'ora durava un minuto: con
## l'ora a due minuti e mezzo ci volevano quasi due secondi per vedere uno a tre metri.
const SIGHT_RATE := 225.0
const HEARING_RATE := 75.0
## Velocità di discesa quando non percepisce niente.
const DECAY_RATE := 45.0
## Col solo udito non si arriva a "visto": al massimo si insospettisce.
const HEARING_CAP := 0.6
## Soglie: sopra SUSPICIOUS_AT si gira a guardare; a 1 ti ha visto, e resta
## "visto" finché il misuratore non scende sotto LOSE_AT.
const SUSPICIOUS_AT := 0.3
const LOSE_AT := 0.4
## Ore di gioco dopo cui, se non ti vede più, smette di pensare che tu sia ancora in casa.
const FORGET_IN_HOUSE_HOURS := 2.0
## Per essere TESTIMONE di una cosa che il bersaglio fa bisogna averlo sotto gli occhi:
## vale lo sguardo di adesso o di questo attimo fa (un secondo e mezzo vero).
const GLANCE_HOURS := 0.01

var target_id: StringName
var level: float = 0.0
var detected: bool = false
## Lo sta vedendo proprio adesso (non salvato: vale per l'ultimo sguardo).
var seeing: bool = false
## Ora di gioco dell'ultimo sguardo vero (vista > 0); -1 = mai misurato. Non salvato.
var last_sight_hour: float = -1.0
## Ora di gioco (totale) dell'ultima volta che ha visto il bersaglio; -1 = mai.
var last_seen_hour: float = -1.0
## Casa (proprietario) in cui sa che il bersaglio si trova (&"" = nessuna):
## chi sa che sei in casa non si fa sorprendere.
var known_in_house: StringName = &""
## Ora di gioco (totale) dell'ultima volta che l'ha visto in casa sua; -1 = mai.
## Serve a sospettare di qualcuno quando sparisce qualcosa (HomeTheft).
var last_seen_in_house_hour: float = -1.0
## Ore di gioco passate, sotto i suoi occhi, attorno a casa sua (YardRules), a che punto
## è arrivato con lui (YardRules.Stage) e l'ultima ora in cui ce l'ha visto.
var loiter_hours: float = 0.0
var loiter_stage: int = 0
var loiter_seen_hour: float = -1.0
## A che punto è con lui per le stanze di casa sua dove non deve stare (RoomRules).
var room_watch := RoomWatch.new()


static func create(id: StringName) -> Awareness:
	var a := Awareness.new()
	a.target_id = id
	return a


func state() -> State:
	if detected:
		return State.DETECTED
	if level >= SUSPICIOUS_AT:
		return State.SUSPICIOUS
	return State.UNAWARE


## Aggiorna con gli stimoli (0..1) di vista e udito. `target_house` è la casa in
## cui si trova ora il bersaglio, `my_id` l'id dell'osservatore. Restituisce true
## se il bersaglio è appena diventato "visto".
func update(sight: float, hearing: float, delta_hours: float, now: float, target_house: StringName = &"", my_id: StringName = &"") -> bool:
	var was_detected := detected
	seeing = sight > 0.0
	if seeing:
		last_sight_hour = now
	if sight > 0.0:
		level = minf(1.0, level + sight * SIGHT_RATE * delta_hours)
	if hearing > 0.0 and level < HEARING_CAP:
		level = minf(HEARING_CAP, level + hearing * HEARING_RATE * delta_hours)
	if sight <= 0.0 and hearing <= 0.0:
		level = maxf(0.0, level - DECAY_RATE * delta_hours)
	if level >= 1.0:
		detected = true
	elif level < LOSE_AT:
		detected = false
	if detected:
		last_seen_hour = now
		if target_house != &"" and target_house == my_id:
			known_in_house = target_house
			last_seen_in_house_hour = now
	# Uscito di casa, o non visto da troppo: non pensa più che tu sia dentro.
	if known_in_house != &"" and (target_house != known_in_house or now - last_seen_hour > FORGET_IN_HOUSE_HOURS):
		known_in_house = &""
	return detected and not was_detected


## Lo sta guardando mentre fa una cosa (testimone): l'ha scoperto E lo vede adesso, o
## l'ha visto un attimo fa. "Scoperto" da solo non basta: resta per qualche secondo
## dopo che uno è sparito dietro un muro, e finché lo si sente muoversi. Senza `now`,
## o se la vista non è mai stata misurata (prove, partita appena caricata), vale `detected`.
func watching(now: float = -1.0) -> bool:
	if not detected:
		return false
	if now < 0.0 or last_sight_hour < 0.0:
		return true
	return seeing or now - last_sight_hour <= GLANCE_HOURS


## Un colpo di attenzione improvviso (rumore vicino, una mano in tasca).
func alert(amount: float) -> void:
	level = clampf(level + amount, 0.0, 1.0)
	if level >= 1.0:
		detected = true


func to_dict() -> Dictionary:
	return {"target": target_id, "level": level, "detected": detected, "last_seen": last_seen_hour, "in_house": known_in_house, "seen_in_house": last_seen_in_house_hour,
		"loiter_hours": loiter_hours, "loiter_stage": YardRules.Stage.keys()[loiter_stage], "loiter_seen": loiter_seen_hour, "room": room_watch.to_dict()}


static func from_dict(d: Dictionary) -> Awareness:
	var a := Awareness.create(StringName(d.get("target", "")))
	a.level = d.get("level", 0.0)
	a.detected = d.get("detected", false)
	a.last_seen_hour = d.get("last_seen", -1.0)
	a.known_in_house = StringName(d.get("in_house", ""))
	a.last_seen_in_house_hour = d.get("seen_in_house", -1.0)
	a.loiter_hours = float(d.get("loiter_hours", 0.0))
	a.loiter_stage = maxi(YardRules.Stage.keys().find(String(d.get("loiter_stage", "NONE"))), 0)
	a.loiter_seen_hour = float(d.get("loiter_seen", -1.0))
	var watch: Variant = d.get("room")
	if watch is Dictionary:
		a.room_watch = RoomWatch.from_dict(watch)
	return a
