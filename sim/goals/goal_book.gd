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
enum Event { STEP_DONE, ACHIEVED, FAILED, BLOCKED, BORN }
## Giorni dopo cui un obiettivo chiuso esce dal libro.
const KEEP_CLOSED_DAYS := 14

## I modelli che questo NPC conosce: goal_id -> GoalDefinition.
var definitions: Dictionary = {}
var goals: Array[Goal] = []
## Quando ha cominciato ogni obiettivo l'ultima volta (goal_id -> giorno), per le pause.
var last_born: Dictionary = {}
## Ultimo giorno in cui ha tirato a sorte se farselo venire in mente (goal_id -> giorno).
var rolled: Dictionary = {}
## Ore di gioco totali prima di cui GoalTriggers non riguarda gli inneschi.
var next_trigger_check := 0.0
var _weekly_checked := 0  # ultimo giorno in cui ha guardato gli obiettivi settimanali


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
	last_born[goal_id] = day
	goals.append(g)
	return g


## L'obiettivo aperto con questo id, o null.
func find(goal_id: StringName) -> Goal:
	for g in goals:
		if g.goal_id == goal_id and g.is_open():
			return g
	return null


## Lascia perdere un obiettivo senza esito (non serve più: l'ha già fatto in un altro
## modo): sparisce con le sue voci d'agenda ancora aperte, senza umore né ricordi.
func drop(g: Goal, agenda: Agenda) -> void:
	goals.erase(g)
	agenda.entries = agenda.entries.filter(func(e: Dictionary) -> bool:
		return not (e.get("goal", "") == String(g.goal_id) and e["outcome"] == "PENDING"))


func open_goals() -> Array[Goal]:
	return goals.filter(func(g: Goal) -> bool: return g.is_open())


## Da chiamare a ogni tick: fa nascere gli obiettivi che tornano ogni settimana, mette
## in agenda il passo corrente di ogni obiettivo aperto che non ha già una voce in
## attesa, e fa scadere quelli fuori tempo. Restituisce gli eventi (FAILED per
## scadenza, BLOCKED quando manca qualcosa e non c'è ripiego) come [Event, Goal].
## `homes` (npc_id -> luogo di casa) serve ai passi che si fanno a casa di qualcuno.
func plan(agenda: Agenda, inventory: Inventory, now: float, homes: Dictionary = {}) -> Array:
	var events: Array = []
	var day := int(now / 24.0) + 1
	_begin_weekly(day)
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
		var was_blocked := g.state == Goal.State.BLOCKED
		g.state = Goal.State.ACTIVE
		g.blocked_reason = ""
		if step.needs_item != &"" and (inventory == null or inventory.count(step.needs_item) < step.needs_count):
			todo = step.fallback
			if todo == null:
				g.state = Goal.State.BLOCKED
				g.blocked_reason = "manca: %s" % step.needs_item
				if not was_blocked:
					events.append([Event.BLOCKED, g])
				continue
		if todo == step and step.once_a_day and g.last_session_day == day:
			continue  # per oggi ha già dato: domani
		_schedule(agenda, g, def, todo, todo == step, now, homes)
	return events


## Gli obiettivi che tornano ogni settimana nascono nel loro giorno (una volta), e
## quelli chiusi da un pezzo escono dal libro.
func _begin_weekly(day: int) -> void:
	if day == _weekly_checked:
		return
	_weekly_checked = day
	goals = goals.filter(func(g: Goal) -> bool: return g.is_open() or g.born_day > day - KEEP_CLOSED_DAYS or _awaits_player(g))
	for def: GoalDefinition in definitions.values():
		if def.repeat_weekday != GameTime.weekday_of(day):
			continue
		if not goals.any(func(g: Goal) -> bool: return g.goal_id == def.id and g.born_day == day):
			start(def.id, day)


## Un favore chiesto dal giocatore e chiuso resta nel libro finché lui non passa a
## ritirarlo (o a sentirsi dire che è andata male): non scade come gli altri.
func _awaits_player(g: Goal) -> bool:
	return g.about == AgentState.PLAYER_ID and not g.delivered


## Una voce d'agenda si è chiusa: se era il passo di un obiettivo, lo fa avanzare.
## Con `inventory` e `items` il passo finito dà e consuma i suoi oggetti (gives_item,
## uses_up); senza, avanza soltanto. Restituisce gli eventi come [Event, Goal].
func on_resolved(entry: Dictionary, inventory: Inventory = null, items: ItemRegistry = null, now: float = 0.0) -> Array:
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
	var step := current_step(g)
	if not bool(entry.get("goal_main", true)):
		# era il ripiego (procurarsi quello che manca): il passo vero resta da fare
		if step != null and step.fallback != null:
			_give(step.fallback, inventory, items, now)
		return events
	g.step_hours += float(entry["done"])
	g.last_session_day = int(entry["day"])
	if step == null or g.step_hours < step.hours * STEP_DONE_RATIO:
		return events
	_use_up(step, inventory, now)
	_give(step, inventory, items, now)
	g.last_session_day = 0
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
	var parts := "%s, passo %d di %d" % [label_of(g), g.step + 1, def.steps.size()]
	if step != null:
		parts += " (%s" % named(step.label, g)
		if g.step_hours > 0.0:
			parts += ", %.1f di %.1f ore" % [g.step_hours, step.hours]
		parts += ")"
	if def.deadline_days > 0:
		parts += ", entro il giorno %d" % (g.born_day + def.deadline_days)
	if g.state == Goal.State.BLOCKED:
		parts += " · FERMO, %s" % g.blocked_reason
	return parts


func label_of(g: Goal) -> String:
	var def: GoalDefinition = definitions.get(g.goal_id)
	return named(def.label, g) if def != null else String(g.goal_id)


## "{chi}" nei testi diventa la persona di cui parla l'obiettivo.
static func named(text_with_who: String, g: Goal) -> String:
	return text_with_who.replace("{chi}", String(g.about).capitalize())


func to_dict() -> Dictionary:
	return {
		"goals": goals.map(func(g: Goal) -> Dictionary: return g.to_dict()),
		"last_born": _plain(last_born), "rolled": _plain(rolled),
	}


static func _plain(by_goal: Dictionary) -> Dictionary:
	var out := {}
	for id: Variant in by_goal:
		out[String(id)] = int(by_goal[id])
	return out


## I modelli non si salvano: si reimparano dalla scheda dell'NPC (learn()).
func load_dict(d: Dictionary) -> void:
	goals.clear()
	for g: Dictionary in d.get("goals", []):
		goals.append(Goal.from_dict(g))
	last_born.clear()
	rolled.clear()
	for id: Variant in d.get("last_born", {}):
		last_born[StringName(id)] = int(d["last_born"][id])
	for id: Variant in d.get("rolled", {}):
		rolled[StringName(id)] = int(d["rolled"][id])


## Gli è arrivato quello che mancava (glielo hanno portato): via il ripiego non ancora
## cominciato, e al prossimo giro mette in agenda il passo vero.
func item_arrived(agenda: Agenda, g: Goal) -> void:
	agenda.entries = agenda.entries.filter(func(e: Dictionary) -> bool:
		return not (e.get("goal", "") == String(g.goal_id) and not bool(e.get("goal_main", true)) \
			and e["outcome"] == "PENDING" and float(e["started_at"]) < 0.0))
	g.retry_at = 0.0


## Finito un passo, quello che dà finisce in tasca (se c'è posto e il mondo ha un registro).
static func _give(step: GoalStep, inventory: Inventory, items: ItemRegistry, now: float) -> void:
	if step.gives_item == null or inventory == null or items == null:
		return
	for i in step.gives_count:
		if inventory.free_slots() <= 0 or inventory.total_weight() + step.gives_item.weight > inventory.max_weight:
			return  # non ci sta: non nasce nemmeno (niente oggetti orfani nel registro)
		Inventory.transfer(items.create(step.gives_item, inventory.owner_id), null, inventory, inventory.owner_id, now)


## Finito un passo che consuma quello che serviva, lo toglie dalla tasca.
static func _use_up(step: GoalStep, inventory: Inventory, now: float) -> void:
	if not step.uses_up or step.needs_item == &"" or inventory == null:
		return
	for i in step.needs_count:
		Inventory.consume(inventory.find(step.needs_item), inventory, inventory.owner_id, now)


static func _has_pending(agenda: Agenda, goal_id: StringName) -> bool:
	for e in agenda.entries:
		if e.get("goal", "") == String(goal_id) and e["outcome"] == "PENDING":
			return true
	return false


## Mette il passo nel primo buco libero di oggi dentro la sua fascia; se non c'è, riproverà.
func _schedule(agenda: Agenda, g: Goal, def: GoalDefinition, step: GoalStep, is_main: bool, now: float, homes: Dictionary = {}) -> void:
	var day := int(now / 24.0) + 1
	if not step.allowed_on(GameTime.weekday_of(day)):
		return
	var left := step.hours - (g.step_hours if is_main else 0.0)
	var duration := clampf(left, 0.25, step.session_hours)
	var day_start := (day - 1) * 24.0
	var slot := agenda.free_slot(maxf(now + NOTICE_HOURS, day_start + step.from_hour), day_start + step.to_hour, duration)
	if slot < 0.0:
		return
	var entry := agenda.add(StringName("%s_%d" % [g.goal_id, g.step]), named(step.label, g), [step.action_id], slot, duration, def.importance, 1.0, day)
	entry["goal"] = String(g.goal_id)
	entry["goal_main"] = is_main
	if step.at_place != &"":
		entry["place"] = String(step.at_place)
	elif step.at_about_home and homes.has(g.about):
		entry["place"] = String(homes[g.about])
