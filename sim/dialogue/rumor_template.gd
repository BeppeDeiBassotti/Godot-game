class_name RumorTemplate
extends Resource
## Una voce che il giocatore può inventare su qualcuno: "<persona> <verbo> <oggetto>".
## Diventa un ricordo falso (Memory.is_true = false) che gira per il paese.

@export var verb: StringName
@export var object: StringName
## Come la dice il giocatore. Segnaposto: {persona}.
@export var text: String
## Quanto è grave (peso emotivo del ricordo, -100..100).
@export_range(-100, 100) var emotional_weight: float = -40.0
## Per queste persone la "voce inventata" è in realtà vera (es. Ernesto va
## davvero di notte alla miniera): il ricordo nasce vero.
@export var true_for: Array[StringName] = []
