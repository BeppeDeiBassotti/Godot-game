class_name Secret
extends Resource
## Un segreto: un fatto speciale con un livello di esposizione e indizi nel mondo.

@export var id: StringName
@export var owner_id: StringName
@export_multiline var description: String
## 0 = sepolto, 100 = lo sanno tutti.
@export_range(0, 100) var exposure: float = 0.0
## Id degli oggetti-indizio nel mondo (es. &"lampada_incisa").
@export var clues: Array[StringName] = []


func expose(amount: float) -> void:
	exposure = clampf(exposure + amount, 0.0, 100.0)
	# TODO(milestone 5): alzare il bisogno di Sicurezza del proprietario.
