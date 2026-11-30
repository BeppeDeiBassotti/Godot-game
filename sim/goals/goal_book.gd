class_name GoalBook
extends RefCounted
## Gli obiettivi a medio termine di un NPC e il loro pianificatore (logica pura).
## Regola: un obiettivo non comanda il corpo. Quando un passo è pronto lo mette in
## agenda (Agenda.add) nel primo buco libero di oggi; tutto il resto (andarci,
## bisogni urgenti che passano davanti, esito, umore) lo fa già l'agenda.
## Vedi docs/schede/06_obiettivi.md.

## Quanti obiettivi aperti insieme al massimo.
const MAX_OPEN := 2
## Frazione delle ore di un passo che basta per dirlo fatto.
const STEP_DONE_RATIO := 0.9
## Ore di attesa prima di cercare di nuovo un buco in agenda.
const RETRY_HOURS := 1.0
## Anticipo minimo con cui un passo entra in agenda (c'è la strada da fare).
const NOTICE_HOURS := 0.5

## Cosa è successo a un obiettivo, per chi tiene il libro (NpcMind): umore, ricordi, frasi.
enum Event { STEP_DONE, ACHIEVED, FAILED }

## I modelli che questo NPC conosce: goal_id -> GoalDefinition.
var definitions: Dictionary = {}
var goals: Array[Goal] = []


func learn(def: GoalDefinition) -> void:
	if def != null:
		definitions[def.id] = def


## Comincia un obiettivo. Null se è già aperto, non lo conosce o ne ha già troppi.
func start(goal_id: StringName, day: int) -> Goal:
	if not definitions.has(goal_id) or find(goal_id) != null or open_goals().size() >= MAX_OPEN:
		return null
	var g := Goal.new()
	g.goal_id = goal_id
	g.born_day = day
	goals.append(g)
	return g


## L'obiettivo aperto con questo id, o null.
func find(goal_id: StringName) -> Goal:
	for g in goals:
		if g.goal_id == goal_id and g.is_open():
			return g
	return null


func open_goals() -> Array[Goal]:
	return goals.filter(func(g: Goal) -> bool: return g.is_open())


## Da chiamare a ogni tick: mette in agenda il passo corrente di ogni obiettivo aperto
## che non ha già una voce in attesa, e fa scadere quelli fuori tempo. Restituisce
## gli eventi (qui solo FAILED per scadenza) come [Event, Goal].
func plan(agenda: Agenda, inventory: Inventory, now: float) -> Array:
	var events: Array = []
	var day := int(now / 24.0) + 1
	for g in open_goals():
		var def: GoalDefinition = definitions[g.goal_id]
		if def.deadline_days > 0 and day > g.born_day + def.deadline_days:
			g.state = Goal.State.FAILED
			events.append([Event.FAILED, g])
			continue
		if now < g.retry_at or _has_pending(agenda, g.goal_id):
			continue
		g.retry_at = now + RETRY_HOURS
		var step := current_step(g)
		if step == null:
			continue
		var todo := step
		g.state = Goal.State.ACTIVE
		g.blocked_reason = ""
		if step.needs_item != &"" and (inventory == null or inventory.count(step.needs_item) < step.needs_count):
			todo = step.fallback
			if todo == null:
				g.state = Goal.State.BLOCKED
				g.blocked_reason = "manca: %s" % step.needs_item
				continue
		_schedule(agenda, g, def, todo, todo == step, now)
	return events


## Una voce d'agenda si è chiusa: se era il passo di un obiettivo, lo fa avanzare.
## Restituisce gli eventi come [Event, Goal].
func on_resolved(entry: Dictionary) -> Array:
	var events: Array = []
	var g := find(StringName(entry.get("goal", "")))
	if g == null:
		return events
	g.retry_at = 0.0
	if entry["outcome"] == "MISSED":
		g.failures += 1
		if g.failures >= Goal.MAX_FAILURES:
			g.state = Goal.State.FAILED
			events.append([Event.FAILED, g])
		return events
	g.failures = 0
	if not bool(entry.get("goal_main", true)):
		return events  # era il ripiego (procurarsi quello che manca): il passo vero resta da fare
	var step := current_step(g)
	g.step_hours += float(entry["done"])
	if step == null or g.step_hours < step.hours * STEP_DONE_RATIO:
		return events
	g.step += 1
	g.step_hours = 0.0
	var def: GoalDefinition = definitions[g.goal_id]
	if g.step >= def.steps.size():
		g.state = Goal.State.DONE
		events.append([Event.ACHIEVED, g])
	else:
		events.append([Event.STEP_DONE, g])
	return events


func current_step(g: Goal) -> GoalStep:
	var def: GoalDefinition = definitions.get(g.goal_id)
	if def == null or g.step < 0 or g.step >= def.steps.size():
		return null
	return def.steps[g.step]


## "Legna per l'inverno, passo 1 di 2 (Far legna nel bosco), entro g6", o "" se non ne ha.
func text(g: Goal) -> String:
	var def: GoalDefinition = definitions.get(g.goal_id)
	if def == null:
		return ""
	var step := current_step(g)
	var parts := "%s, passo %d di %d" % [def.label, g.step + 1, def.steps.size()]
	if step != null:
		parts += " (%s)" % step.label
	if def.deadline_days > 0:
		parts += ", entro il giorno %d" % (g.born_day + def.deadline_days)
	if g.state == Goal.State.BLOCKED:
		parts += " · FERMO, %s" % g.blocked_reason
	return parts


func label_of(g: Goal) -> String:
	var def: GoalDefinition = definitions.get(g.goal_id)
	return def.label if def != null else String(g.goal_id)


func to_dict() -> Dictionary:
	return {"goals": goals.map(func(g: Goal) -> Dictionary: return g.to_dict())}


## I modelli non si salvano: si reimparano dalla scheda dell'NPC (learn()).
func load_dict(d: Dictionary) -> void:
	goals.clear()
	for g: Dictionary in d.get("goals", []):
		goals.append(Goal.from_dict(g))


static func _has_pending(agenda: Agenda, goal_id: StringName) -> bool:
	for e in agenda.entries:
		if e.get("goal", "") == String(goal_id) and e["outcome"] == "PENDING":
			return true
	return false


## Mette il passo nel primo buco libero di oggi dentro la sua fascia; se non c'è, riproverà.
func _schedule(agenda: Agenda, g: Goal, def: GoalDefinition, step: GoalStep, is_main: bool, now: float) -> void:
	var day := int(now / 24.0) + 1
	if not step.allowed_on(GameTime.weekday_of(day)):
		return
	var left := step.hours - (g.step_hours if is_main else 0.0)
	var duration := clampf(left, 0.25, step.session_hours)
	var day_start := (day - 1) * 24.0
	var slot := agenda.free_slot(maxf(now + NOTICE_HOURS, day_start + step.from_hour), day_start + step.to_hour, duration)
	if slot < 0.0:
		return
	var entry := agenda.add(StringName("%s_%d" % [g.goal_id, g.step]), step.label, [step.action_id], slot, duration, def.importance, 1.0, day)
	entry["goal"] = String(g.goal_id)
	entry["goal_main"] = is_main
