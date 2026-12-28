class_name TalkAction
extends NpcAction
## Chiacchierare con chi è nello stesso luogo: qui passano le voci.
## Lo scambio vero lo fa RumorExchange; la mente registra solo con chi ha parlato,
## e l'autoload RumorBus esegue lo scambio (vedi NpcMind.talked_with).
## R10: con la stessa persona al massimo una chiacchierata ogni COOLDOWN_HOURS.

const COOLDOWN_HOURS := 1.0


func perform(mind: NpcMind, delta_hours: float, ctx: WorldContext) -> void:
	super.perform(mind, delta_hours, ctx)
	var now := ctx.total_hours()
	var free: Array[StringName] = []
	for other in ctx.others_at_same_place(mind.npc_id):
		if now - float(mind.last_talk_with.get(other, -INF)) >= COOLDOWN_HOURS:
			free.append(other)
	if free.is_empty():
		return
	# Prima chi cercava per dirgli qualcosa (anche uno con cui ce l'ha), poi chi gli va.
	var partner := SocialIntentions.wants_to_speak_to(mind, free)
	if mind.pilot != null and mind.pilot.active and mind.pilot.own_current:
		partner = mind.pilot.partner(free)  # guidato da fuori: con chi ha deciso lui
	if partner == &"":
		partner = MindMemory.pick_partner(mind, free, ctx.rng)
	if partner == &"":
		return  # c'è solo gente con cui non ha voglia di parlare
	mind.last_talk_with[partner] = now
	mind.talked_with.emit(partner)
