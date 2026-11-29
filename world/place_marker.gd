@tool
extends Marker3D
## Segna un luogo del paese (piazzetta, osteria, ...) e lo registra in WorldState.
## Gli NPC ci camminano incontro quando un'azione ha quel luogo come meta,
## oppure cercano il più vicino con un certo tag (es. &"acqua").

@export var place_id: StringName
## Cosa offre il luogo: &"acqua", &"casa", ...
@export var tags: Array[StringName] = []
## Orari di apertura (0..24). Se close_hour < open_hour scavalca la mezzanotte.
@export_range(0, 24) var open_hour: float = 0.0
@export_range(0, 24) var close_hour: float = 24.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	WorldState.register_place(PlaceInfo.create(place_id, global_position, tags, open_hour, close_hour))
