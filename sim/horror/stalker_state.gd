class_name StalkerState
extends RefCounted
## Quello che il Lungo "sa" del giocatore (regole in StalkerRules): quanto è inquieto
## adesso, quante volte l'ha visto, quando l'ultima, le notti in cui l'ha seguito.
## Sta in WorldState.stalker e si salva nella sezione `lungo` (WorldSave).
## Il punto in cui si trova adesso e cosa sta facendo non si salvano: è il corpo
## (actors/stalker/stalker.gd) a deciderlo, e dopo un caricamento ricomincia nascosto.

## Lontananza per "mai": JSON non sa scrivere -INF.
const NEVER := -1.0e9

## Inquietudine 0..1: sale nel bosco di notte, scende fuori. Più è alta, più il Lungo
## si avvicina e si fa vedere a lungo.
var dread := 0.0
## Quante volte il giocatore l'ha visto davvero (l'ha guardato abbastanza).
var sightings := 0
## Ore di gioco totali dell'ultima volta che l'ha visto.
var last_seen_hour := NEVER
## Quante notti diverse l'ha seguito, e l'ultima (StalkerRules.night_of).
var nights := 0
var last_night := -1
## La notte in cui si è già fatto trovare davanti (una sola per notte).
var front_night := -1
## Quante volte ha chiamato con la voce di qualcun altro.
var mimicked := 0


func to_dict() -> Dictionary:
	return {"dread": dread, "sightings": sightings, "last_seen_hour": last_seen_hour,
		"nights": nights, "last_night": last_night, "front_night": front_night, "mimicked": mimicked}


static func from_dict(d: Dictionary) -> StalkerState:
	var s := StalkerState.new()
	s.dread = clampf(float(d.get("dread", 0.0)), 0.0, 1.0)
	s.sightings = int(d.get("sightings", 0))
	s.last_seen_hour = float(d.get("last_seen_hour", NEVER))
	s.nights = int(d.get("nights", 0))
	s.last_night = int(d.get("last_night", -1))
	s.front_night = int(d.get("front_night", -1))
	s.mimicked = int(d.get("mimicked", 0))
	return s


## Per F3.
func describe() -> String:
	return "inquietudine %.2f · visto %d volte · notti %d" % [dread, sightings, nights]
