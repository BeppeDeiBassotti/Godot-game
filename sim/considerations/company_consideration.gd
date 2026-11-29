class_name CompanyConsideration
extends Consideration
## 1 se c'è almeno un altro NPC nello stesso luogo, 0 altrimenti.
## TODO(milestone 3): pesare per l'affetto verso chi è presente.


func input(mind: NpcMind, ctx: WorldContext) -> float:
	return 1.0 if not ctx.others_at_same_place(mind.npc_id).is_empty() else 0.0
