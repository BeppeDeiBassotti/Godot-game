class_name BellRope
extends StaticBody3D
## La corda della campana, appesa lungo il fianco del campanile: ci si arrampica fino
## alla cella in cima, dove c'è la campana (world/campana_chiesa.gd).
## - E dal basso: ti aggrappi. W sali, S scendi, Spazio (o di nuovo E) lasci la presa.
## - Arrivato in cima entri nella cella; da lassù E sulla corda per riaggrapparti e scendere.
## Il gesto del corpo sta in actors/character/character_climb.gd (Character.start_climb).
## L'origine del nodo è il piede della corda; +X locale punta fuori dalla torre.
## Messa da tools/modelli/genera_paese.py (punti_corda della chiesa).

## Quota (locale) del pavimento della cella: lì in cima si scende dalla corda.
@export var top_y := 9.6
## Dove si posa chi arriva su, lungo X locale (negativo = dentro la cella).
@export var landing_x := -0.65
## Quanto sta staccato dalla corda chi ci è appeso (la torre è dall'altra parte).
const HANG_OFFSET := 0.45

var _floor_y := NAN


func interaction_hint() -> String:
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and player.has_method("is_climbing") and player.is_climbing():
		return "E: lascia la corda"
	if player != null and is_up_here(player.global_position):
		return "E: scendi con la corda"
	return "E: arrampicati sulla corda (W su, S giù)"


func interact(by: Node) -> void:
	var body := by as Character
	if body == null:
		return
	if body.is_climbing():
		body.stop_climb()
	else:
		body.start_climb(self)


## Chi sta in `pos` è su nella cella (o quasi), non ai piedi della torre.
func is_up_here(pos: Vector3) -> bool:
	return to_local(pos).y > top_y - 1.0


## Dove stanno i piedi di chi è appeso alla corda all'altezza (locale) `local_y`.
func hang_point(local_y: float) -> Vector3:
	return to_global(Vector3(HANG_OFFSET, local_y, 0.0))


## Dove si posa chi arriva in cima.
func landing_point() -> Vector3:
	return to_global(Vector3(landing_x, top_y + 0.05, 0.0))


## La quota (locale) del terreno sotto chi è appeso: lì in fondo si lascia la corda.
func bottom_y() -> float:
	if is_nan(_floor_y):
		_floor_y = 0.0
		var from := hang_point(2.0)
		var query := PhysicsRayQueryParameters3D.create(from, hang_point(-3.0))
		query.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			_floor_y = to_local(hit["position"]).y
	return _floor_y


## Da che parte guarda chi è appeso: verso la corda e la torre (rotazione Y del corpo).
func facing_yaw() -> float:
	var out := global_transform.basis.x
	return atan2(out.x, out.z)
