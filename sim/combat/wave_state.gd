class_name WaveState
extends RefCounted
## L'orda a ondate dell'arena degli zombie (regole in WaveRules): a che ondata si è,
## quanti zombie devono ancora uscire, quanti sono in piedi, la pausa tra un'ondata e
## l'altra, e i primati del giocatore. Sta in WorldState.waves e si salva nella sezione
## `ondate` (WorldSave).
## Un'orda in corso non si salva (i corpi degli zombie non si salvano): dopo un
## caricamento l'arena è ferma e restano solo i primati.

enum Phase { IDLE, FIGHT, PAUSE }

var phase := Phase.IDLE
## L'ondata in corso (1 = la prima), o l'ultima finita durante la pausa. 0 = arena ferma.
var wave := 0
## Chi deve ancora uscire in questa ondata, nell'ordine (WaveRules.composition).
var queue: Array[StringName] = []
## Quanti sono fuori e in piedi.
var alive := 0
## Secondi reali al prossimo zombie, e alla prossima ondata (in pausa).
var spawn_in := 0.0
var pause_left := 0.0
## Questa orda: ondate superate, zombie abbattuti, euro guadagnati.
var run_cleared := 0
var run_kills := 0
var run_euro := 0
## Il primato com'era quando questa orda è cominciata (per dire se è stato battuto).
var best_before := 0

## Primati (si salvano): ondate superate nell'orda migliore, zombie abbattuti in
## tutto, orde cominciate, ondate superate nell'ultima.
var best_wave := 0
var total_kills := 0
var runs := 0
var last_wave := 0


func is_running() -> bool:
	return phase != Phase.IDLE


## Quanti ne restano in questa ondata, tra chi è fuori e chi deve uscire.
func left() -> int:
	return alive + queue.size()


func to_dict() -> Dictionary:
	return {"best_wave": best_wave, "total_kills": total_kills, "runs": runs, "last_wave": last_wave}


static func from_dict(d: Dictionary) -> WaveState:
	var s := WaveState.new()
	s.best_wave = maxi(int(d.get("best_wave", 0)), 0)
	s.total_kills = maxi(int(d.get("total_kills", 0)), 0)
	s.runs = maxi(int(d.get("runs", 0)), 0)
	s.last_wave = maxi(int(d.get("last_wave", 0)), 0)
	return s


## Per F3.
func describe() -> String:
	var now := "ferma"
	if phase == Phase.FIGHT:
		now = "ondata %d · fuori %d · da uscire %d" % [wave, alive, queue.size()]
	elif phase == Phase.PAUSE:
		now = "pausa dopo l'ondata %d (%.0f s)" % [wave, pause_left]
	return "%s · primato %d · abbattuti %d · orde %d" % [now, best_wave, total_kills, runs]
