class_name RoomWatch
extends RefCounted
## A che punto è il padrone di casa con uno che ha visto in una stanza dove non deve
## stare (RoomRules.step): da quanto lo vede lì, e cosa gli ha già detto. Uno per coppia
## padrone → visitatore; sta nell'Awareness del padrone, accanto al conto del cortile.
## Il tempo è in ore di gioco (R11).

## L'ultima stanza in cui l'ha visto fuori posto.
var room_id: StringName = &""
## Ore di gioco passate lì sotto i suoi occhi.
var hours: float = 0.0
## RoomRules.Stage: cosa gli ha già detto.
var stage: int = 0
## Ora di gioco (totale) dell'ultima volta che ce l'ha visto; -1 = mai.
var seen_hour: float = -1.0


func reset() -> void:
	room_id = &""
	hours = 0.0
	stage = 0
	seen_hour = -1.0


## Fuori dalla stanza il conto cala, ma il tempo in più che gli è stato lasciato per
## andarsene (ore sotto zero, TrespassTalk.settle) resta.
func cool(delta_hours: float) -> void:
	hours = maxf(minf(hours, 0.0), hours - delta_hours)


func to_dict() -> Dictionary:
	return {"room": String(room_id), "hours": hours, "stage": RoomRules.Stage.keys()[stage], "seen": seen_hour}


static func from_dict(d: Dictionary) -> RoomWatch:
	var w := RoomWatch.new()
	w.room_id = StringName(d.get("room", ""))
	w.hours = float(d.get("hours", 0.0))
	w.stage = maxi(RoomRules.Stage.keys().find(String(d.get("stage", "NONE"))), 0)
	w.seen_hour = float(d.get("seen", -1.0))
	return w
