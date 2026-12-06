class_name ClueSpot
extends Marker3D
## Una cosa da guardare da vicino che non è una postazione (impronte, una cassa, dei
## fiori freschi): quando il giocatore le arriva a due passi conta come vista
## (PlayerKnowledge.see), e se è l'indizio di un segreto (Clue di tipo PLACE con
## `ref` = thing) entra nel taccuino. Si mette nella scena come i luoghi (R13): quelle
## del paese le scrive tools/modelli/indizi_paese.py.

## L'id della cosa: lo stesso scritto nel `ref` dell'indizio.
@export var thing: StringName
## Da quanti metri conta come vista.
@export var radius: float = PlayerKnowledge.SEEN_RADIUS
## Se sta chiusa in un mobile (l'id del contenitore): non basta passarci accanto, si
## trova aprendolo (ItemContainer.interact chiama `found_in`).
@export var inside: StringName


func _ready() -> void:
	add_to_group(&"indizi")


## Si vede passando? Quelle chiuse in un mobile no.
func in_sight_of(point: Vector3) -> bool:
	return inside == &"" and not gone() and global_position.distance_to(point) <= radius


## Il padrone l'ha fatta sparire (SecretAftermath.hide_evidence): non c'è più niente da vedere.
func gone() -> bool:
	return SecretAftermath.is_gone(WorldState.secrets, thing)


## Il giocatore ha aperto un mobile: quello che c'era chiuso dentro adesso l'ha visto.
static func found_in(tree: SceneTree, container_id: StringName) -> void:
	for node in tree.get_nodes_in_group(&"indizi"):
		var spot := node as ClueSpot
		if spot != null and spot.inside == container_id and not spot.gone():
			WorldState.player_knowledge.see(spot.thing, GameClock.time.total_hours)
