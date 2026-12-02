class_name Seat
extends Marker3D
## Un posto a sedere: banco della chiesa, panca dell'osteria o di casa, panchina della piazza.
## Generato da tools/modelli/genera_paese.py (nodo "Sedili" di paese.tscn).
## L'origine è sul pavimento sotto il bacino di chi siede; −Z locale = dove guarda.
## Un NPC che fa un'azione con l'animazione "seduto" prende il posto libero più vicino
## (vedi Npc._sit()); se non ce n'è, si siede per terra.

## Il luogo a cui appartiene (es. &"chiesa"): un NPC usa solo i posti del luogo in cui si trova.
## Vuoto sul posto di una sedia che si sposta (figlio di un Pickup ingombrante): il luogo
## lo dà la posizione, così una sedia portata in piazza diventa un posto della piazza.
@export var place_id: StringName

## Raggio entro cui una sedia spostata appartiene a un luogo (come il giocatore).
const MOVABLE_PLACE_RADIUS := 6.0
## Una sedia inclinata più di così (coseno tra il suo "su" e la verticale) è rovesciata.
const UPRIGHT := 0.9

## Chi lo occupa adesso (null = libero).
var occupant: Node3D


func _ready() -> void:
	add_to_group(&"sedili")


func is_free() -> bool:
	return not has_occupant() and _usable()


func has_occupant() -> bool:
	return occupant != null and is_instance_valid(occupant)


## Il luogo del posto: quello scritto, o per una sedia che si sposta quello in cui si trova.
func current_place() -> StringName:
	if place_id != &"" or not get_parent() is Pickup:
		return place_id
	var world := get_node_or_null(^"/root/WorldState")
	return world.place_at(global_position, MOVABLE_PLACE_RADIUS) if world != null else &""


## Una sedia che si sposta è un posto solo se sta dritta, ferma e nessuno la tiene in mano.
func _usable() -> bool:
	var body := get_parent() as Pickup
	if body == null:
		return true
	return not body.is_held() and body.global_basis.y.normalized().dot(Vector3.UP) >= UPRIGHT \
			and body.linear_velocity.length() < Pickup.AT_REST


## Il posto libero più vicino a `pos` entro `radius` metri (stesso piano), o null.
## `place` = solo i posti di quel luogo (&"" = nessun luogo: nessun posto).
static func nearest_free(tree: SceneTree, pos: Vector3, radius: float, place: StringName) -> Seat:
	if place == &"":
		return null
	var best: Seat = null
	var best_d := radius
	for node in tree.get_nodes_in_group(&"sedili"):
		var s := node as Seat
		if s == null or not s.is_free() or absf(s.global_position.y - pos.y) > 1.0 or s.current_place() != place:
			continue
		var d := s.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = s
	return best
