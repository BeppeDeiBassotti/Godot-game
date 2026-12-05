class_name ClueSpot
extends Marker3D
## Una cosa da guardare da vicino che non è una postazione (impronte, una cassa, dei
## fiori freschi): quando il giocatore le arriva a due passi conta come vista
## (PlayerKnowledge.see), e se è l'indizio di un segreto (Clue di tipo PLACE con
## `ref` = thing) entra nel taccuino. Si mette nella scena come i luoghi (R13).

## L'id della cosa: lo stesso scritto nel `ref` dell'indizio.
@export var thing: StringName
## Da quanti metri conta come vista.
@export var radius: float = PlayerKnowledge.SEEN_RADIUS


func _ready() -> void:
	add_to_group(&"indizi")
