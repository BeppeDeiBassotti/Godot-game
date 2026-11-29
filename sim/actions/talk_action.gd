class_name TalkAction
extends NpcAction
## Chiacchierare con chi è nello stesso luogo: qui passano le voci.
## Lo scambio vero lo fa RumorExchange; la mente registra solo con chi ha parlato,
## e l'autoload RumorBus esegue lo scambio (vedi NpcMind.talked_with).


func perform(mind: NpcMind, delta_hours: float, ctx: WorldContext) -> void:
	super.perform(mind, delta_hours, ctx)
	var others := ctx.others_at_same_place(mind.npc_id)
	if not others.is_empty():
		mind.talked_with.emit(others[ctx.rng.randi() % others.size()])
