@tool
extends Marker3D
## Segna un luogo del paese (piazzetta, osteria, ...) e lo registra in WorldState.
## Gli NPC ci camminano incontro quando un'azione ha quel target_place.

@export var place_id: StringName


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	WorldState.register_place(place_id, global_position)
