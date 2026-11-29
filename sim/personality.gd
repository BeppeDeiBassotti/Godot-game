class_name Personality
extends Resource
## I cinque assi di personalità di un NPC (0..100), letti direttamente dall'IA.
## Vedi docs/GDD.md, "Schede NPC".

@export_range(0, 100) var sociability: float = 50.0
@export_range(0, 100) var trust: float = 50.0
@export_range(0, 100) var curiosity: float = 50.0
@export_range(0, 100) var impulsivity: float = 50.0
@export_range(0, 100) var morality: float = 50.0


## Valore di un asse per nome (&"sociability", &"curiosity", ...). 50 se l'asse non esiste.
func get_axis(axis: StringName) -> float:
	if axis in [&"sociability", &"trust", &"curiosity", &"impulsivity", &"morality"]:
		return get(axis)
	return 50.0


## Moltiplicatore 0.5..1.5 usato per modulare il decadimento dei bisogni.
## Esempio: Rosa (socievolezza 90) perde socialità molto più in fretta di Ernesto (25).
func decay_multiplier(axis: StringName) -> float:
	return lerpf(0.5, 1.5, get_axis(axis) / 100.0)
