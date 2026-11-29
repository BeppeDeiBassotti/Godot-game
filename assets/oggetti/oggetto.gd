extends RigidBody3D
## Un oggetto nel mondo che si può raccogliere con E e impugnare.
## Versione provvisoria: lo mette direttamente nelle mani del giocatore (actors/player/hands.gd).
## TODO(milestone 3): quando il sistema di inventario condiviso giocatore/NPC (Pickup in
## world/items/pickup.gd) arriva su main, le scene in assets/oggetti/ useranno quello script:
## le proprietà esportate hanno già gli stessi nomi, così i valori restano.

@export var item_id: StringName
@export var display_name: String
@export var weight := 0.5
@export var owner_id: StringName


func interact(player: Node) -> void:
	var hands := player.get_node_or_null("Head/Camera3D/Mani")
	if hands != null and hands.has_method("hold_from_world"):
		hands.hold_from_world(self)
