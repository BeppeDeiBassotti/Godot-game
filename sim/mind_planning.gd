class_name MindPlanning
extends RefCounted
## Aiutante di NpcMind: il collegamento tra agenda, obiettivi e mente. Pianifica la
## giornata, chiude gli impegni con i loro effetti (umore, scopo, ricordi) e applica
## quello che succede agli obiettivi. Funzioni statiche: lo stato resta nella mente.

## Punti di "scopo" per un impegno di importanza 1 rispettato o saltato.
const PURPOSE_RESPECTED := 6.0
const PURPOSE_MISSED := -10.0
## Punti di umore quando un obiettivo si ferma perché manca qualcosa.
const BLOCKED_MOOD := -4.0


## All'inizio di ogni tick: le voci di oggi dagli impegni fissi, i primi obiettivi,
## e il passo pronto di ogni obiettivo nel primo buco libero.
static func plan(mind: NpcMind, ctx: WorldContext) -> void:
	var now := ctx.total_hours()
	var impulsivity := mind.personality.impulsivity if mind.personality != null else 0.0
	var planned := mind.agenda.planned_day
	mind.agenda.plan_day(ctx.day, mind.schedule, impulsivity, ctx.rng, now)
	if mind.agenda.planned_day != planned:
		DayFlavor.plan_day(mind, ctx)  # prima dei segreti: gli impegni nascosti non si toccano
		CovertRules.after_plan(mind, ctx.day)
		SecretAftermath.after_plan(mind, ctx.day)
	for id in mind.first_goals:
		mind.goals.start(id, ctx.day)
	mind.first_goals.clear()
	var born := GoalTriggers.spawn(mind, ctx)
	if born != null:
		DayFlavor.make_room(mind)
		mind.goal_changed.emit(GoalBook.Event.BORN, born)
	apply_goal_events(mind, mind.goals.plan(mind.agenda, mind.agent.inventory, now, _homes(ctx)), ctx)


## Dove abita ognuno (npc_id -> luogo di casa), per i passi "a casa di {chi}".
static func _homes(ctx: WorldContext) -> Dictionary:
	var homes := {}
	for h: Household in ctx.households.values():
		for id in h.members:
			homes[id] = h.house_id
	return homes


## Chiude gli impegni scaduti o fatti: l'esito tocca l'umore e il bisogno di scopo,
## un impegno saltato diventa un ricordo (materia per frasi e voci), e se era il
## passo di un obiettivo lo fa avanzare.
static func close_commitments(mind: NpcMind, ctx: WorldContext) -> void:
	var now := ctx.total_hours()
	SocialIntentions.note_company(mind, ctx)
	for e in mind.agenda.resolve(now):
		if e.has("flavor") and e["outcome"] != "RESPECTED":
			continue  # un'uscita per voglia del giorno non fatta: era solo una voglia
		if MealRules.skipped_gladly(mind, e):
			mind.commitment_resolved.emit(e)
			continue  # il pranzo saltato da sazio non è una mancanza
		if e.has("together") and mind.current != null and (e["actions"] as Array).has(String(mind.current.id)):
			mind.finish_current()  # una cosa fatta insieme finisce per tutti: non ne fa un'altra ora da solo
		SocialIntentions.after_gathering(mind, e, now)
		var importance: float = e["importance"]
		mind.agent.add_mood(Agenda.mood_effect(e))
		var purpose: Need = mind.needs.get(&"scopo")
		if purpose != null:
			if e["outcome"] == "RESPECTED":
				purpose.satisfy(PURPOSE_RESPECTED * importance)
			elif e["outcome"] == "MISSED":
				purpose.value = maxf(purpose.value + PURPOSE_MISSED * importance, 0.0)
		if e["outcome"] == "MISSED":
			_remember(mind, StringName("%s_missed_%s_%d" % [mind.npc_id, e["id"], int(e["day"])]), &"missed", StringName(e["id"]), -40.0 * importance, ctx)
		mind.commitment_resolved.emit(e)
		apply_goal_events(mind, mind.goals.on_resolved(e, mind.agent.inventory, ctx.items, now), ctx)


## Un obiettivo riuscito, fallito o fermo tocca l'umore e resta come ricordo.
static func apply_goal_events(mind: NpcMind, events: Array, ctx: WorldContext) -> void:
	for ev: Array in events:
		var goal: Goal = ev[1]
		var def: GoalDefinition = mind.goals.definitions[goal.goal_id]
		var id := StringName("%s_goal_%s_%d" % [mind.npc_id, goal.goal_id, ctx.day])
		match ev[0]:
			GoalBook.Event.ACHIEVED:
				mind.agent.add_mood(def.reward_mood)
				_remember(mind, id, &"achieved", goal.goal_id, 50.0, ctx)
			GoalBook.Event.FAILED:
				mind.agent.add_mood(def.fail_mood)
				_remember(mind, id, &"gave_up_on", goal.goal_id, -50.0, ctx)
			GoalBook.Event.BLOCKED:
				mind.agent.add_mood(BLOCKED_MOOD)
				_remember(mind, StringName("%s_fermo" % id), &"stuck_on", goal.goal_id, -25.0, ctx)
		mind.goal_changed.emit(ev[0], goal)


## Un bisogno basso passa davanti all'impegno che chiama: prima si mangia, poi si
## torna all'impegno. Quanto basso dipende da quanto l'impegno conta: per uno
## importante solo un bisogno urgente, per uno da poco basta un bisogno trascurato.
## `scored` è la lista [punteggio, azione] di NpcMind.choose_action(), ritoccata qui.
static func let_urgent_need_win(mind: NpcMind, scored: Array, top_committed: float, now: float) -> void:
	var importance := clampf((top_committed - Agenda.PULL_BASE) / Agenda.PULL, 0.0, 1.0)
	var threshold := lerpf(NpcMind.NEGLECTED_NEED, NpcMind.URGENT_NEED, importance)
	var low: Array = mind.needs.values().filter(func(n: Need) -> bool: return n.value < threshold)
	low.sort_custom(func(x: Need, y: Need) -> bool: return x.value < y.value)
	for need: Need in low:
		var best: Array = []
		for entry: Array in scored:
			var action: NpcAction = entry[1]
			if not NpcMind.really_satisfies(action, need.id):
				continue
			if mind.agenda.is_committed(action.id, now):
				if entry[0] >= top_committed * Agenda.ALTERNATIVE - 0.001:
					return  # l'impegno stesso ci pensa (ha sonno ed è ora di andare a letto)
				continue
			if best.is_empty() or entry[0] > best[0]:
				best = entry
		if best.is_empty():
			continue  # niente che lo soddisfi adesso: si guarda il bisogno dopo
		best[0] = maxf(best[0], top_committed * NpcMind.URGENT_OVER_COMMITMENT)
		mind.last_scores[(best[1] as NpcAction).id] = best[0]
		return


static func _remember(mind: NpcMind, id: StringName, verb: StringName, object: StringName, weight: float, ctx: WorldContext) -> void:
	var m := Memory.new()
	m.id = id
	m.subject = mind.npc_id
	m.verb = verb
	m.object = object
	m.place = ctx.place_of(mind.npc_id)
	m.game_time = ctx.total_hours()
	m.emotional_weight = weight
	mind.memory.add(m)
