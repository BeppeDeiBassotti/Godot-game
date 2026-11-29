extends OmniLight3D
## La luce dentro una casa: accesa quando la simulazione dice che il padrone
## è in casa, sveglio, e fuori è buio (Household.lights_on). Messa da genera_paese.py.

@export var house_id: StringName


func _process(_delta: float) -> void:
	var h: Household = WorldState.households.get(house_id)
	visible = h != null and h.lights_on
