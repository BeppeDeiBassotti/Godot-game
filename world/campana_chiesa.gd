class_name ChurchBell
extends StaticBody3D
## La campana nella cella del campanile: ci si arriva su per la corda (world/corda_campana.gd)
## e con E la si suona a martello. La sente tutta la valle e il paese si allarma:
## WorldState.report_bell_rung() (regole in sim/world/bell_alarm.gd).
## Messa da tools/modelli/genera_paese.py (punti_corda della chiesa).

## Rintocchi per ogni volta che si preme E, e secondi tra l'uno e l'altro.
const STROKES := 4
const STROKE_SECONDS := 0.7
## Fin dove arriva la mano: solo chi è su nella cella.
const REACH := 2.5

var _ringing := false


func interaction_hint() -> String:
	return "E: suona la campana"


func interact(by: Node) -> void:
	var body := by as Node3D
	if body == null or _ringing or body.global_position.distance_to(global_position) > REACH:
		return
	_ringing = true
	var ringer: StringName = AgentState.PLAYER_ID
	var agent: AgentState = by.get(&"agent")
	if agent != null:
		ringer = agent.id
	WorldState.report_bell_rung(ringer, global_position)
	for _i in STROKES:
		Audio.play_at(&"campana", global_position, 6.0, Audio.BELL_MAX_DISTANCE, 0.03, Audio.BUS_BELLS)
		await get_tree().create_timer(STROKE_SECONDS).timeout
		if not is_inside_tree():
			return
	_ringing = false

