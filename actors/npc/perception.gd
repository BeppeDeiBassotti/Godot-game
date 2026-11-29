extends Node3D
## Percezione di un NPC: cono visivo e raggio d'udito, influenzati da luce,
## nebbia e rumore. Emette segnali che diventeranno Memory nella mente.
## STUB: per ora controlla solo se il giocatore è nel cono visivo.
## TODO(milestone 3): raycast per le occlusioni, udito, nebbia/notte.

signal saw(subject: Node3D)
signal heard(subject: Node3D)

@export var view_distance := 15.0
@export_range(0, 180) var view_angle_degrees := 60.0


## Vero se `target` è entro distanza e angolo del cono visivo.
func can_see(target: Node3D) -> bool:
	var to_target := target.global_position - global_position
	if to_target.length() > view_distance:
		return false
	var forward := -global_transform.basis.z
	return rad_to_deg(forward.angle_to(to_target.normalized())) <= view_angle_degrees * 0.5
