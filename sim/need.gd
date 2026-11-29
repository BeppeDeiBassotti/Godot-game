class_name Need
extends Resource
## Un bisogno di un NPC. 100 = pienamente soddisfatto, 0 = urgentissimo.

@export var id: StringName
@export_range(0, 100) var value: float = 100.0
## Punti persi per ogni ora di gioco.
@export var decay_per_hour: float = 5.0
## Asse di personalità che accelera o rallenta il decadimento (vuoto = nessuno).
@export var personality_axis: StringName = &""
## Quanto pesa questo bisogno nella soddisfazione generale dell'NPC.
@export var weight: float = 1.0


func decay(delta_hours: float, personality: Personality = null) -> void:
	var mult := 1.0
	if personality != null and personality_axis != &"":
		mult = personality.decay_multiplier(personality_axis)
	value = clampf(value - decay_per_hour * mult * delta_hours, 0.0, 100.0)


func satisfy(amount: float) -> void:
	value = clampf(value + amount, 0.0, 100.0)


## 0 = nessuna urgenza, 1 = urgenza massima. È l'input tipico delle considerazioni.
func urgency() -> float:
	return 1.0 - value / 100.0
