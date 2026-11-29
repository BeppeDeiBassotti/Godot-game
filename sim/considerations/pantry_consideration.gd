class_name PantryConsideration
extends Consideration
## Quanto è vuota la dispensa di casa (0 = piena, 1 = vuota): spinge a fare la spesa.


func input(mind: NpcMind, ctx: WorldContext) -> float:
	var home := ctx.household_of(mind.npc_id)
	return home.pantry_need() if home != null else 0.0
