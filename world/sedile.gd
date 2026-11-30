class_name Seat
extends Marker3D
## Un posto a sedere: banco della chiesa, panca dell'osteria o di casa, panchina della piazza.
## Generato da tools/modelli/genera_paese.py (nodo "Sedili" di paese.tscn).
## L'origine è sul pavimento sotto il bacino di chi siede; −Z locale = dove guarda.
## Un NPC che fa un'azione con l'animazione "seduto" prende il posto libero più vicino
## (vedi Npc._sit()); se non ce n'è, si siede per terra.

## Il luogo a cui appartiene (es. &"chiesa"): un NPC usa solo i posti del luogo in cui si trova.
@export var place_id: StringName

## Chi lo occupa adesso (null = libero).
var occupant: Node3D


func _ready() -> void:
	add_to_group(&"sedili")


func is_free() -> bool:
	return occupant == null or not is_instance_valid(occupant)


## Il posto libero più vicino a `pos` entro `radius` metri (stesso piano), o null.
## `place` = solo i posti di quel luogo (&"" = nessun luogo: nessun posto).
static func nearest_free(tree: SceneTree, pos: Vector3, radius: float, place: StringName) -> Seat:
	if place == &"":
		return null
	var best: Seat = null
	var best_d := radius
	for node in tree.get_nodes_in_group(&"sedili"):
		var s := node as Seat
		if s == null or s.place_id != place or not s.is_free() or absf(s.global_position.y - pos.y) > 1.0:
			continue
		var d := s.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = s
	return best
