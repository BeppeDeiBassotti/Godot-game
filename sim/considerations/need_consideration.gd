class_name NeedConsideration
extends Consideration
## Urgenza di un bisogno: più il bisogno è basso, più l'azione conviene.

@export var need_id: StringName


func input(mind: NpcMind, _ctx: WorldContext) -> float:
	var need: Need = mind.needs.get(need_id)
	if need == null:
		return 0.0
	return need.urgency()
