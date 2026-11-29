class_name Storylet
extends Resource
## Un piccolo evento con condizioni d'innesco ed effetti (es. "Lite in piazza").
## Ogni storylet concreto è una sottoclasse che sovrascrive can_trigger/apply,
## oppure (in futuro) un .tres con condizioni dichiarative.

@export var id: StringName
@export var display_name: String
## Quanto alza la tensione del paese quando scatta.
@export var tension: float = 10.0
@export var once: bool = true

var has_fired := false


func is_available() -> bool:
	return not (once and has_fired)


## Da sovrascrivere.
func can_trigger(_minds: Dictionary, _ctx: WorldContext) -> bool:
	return false


## Da sovrascrivere. Ricordarsi di chiamare super.apply() per segnare lo storylet come avvenuto.
func apply(_minds: Dictionary, _ctx: WorldContext) -> void:
	has_fired = true
