class_name GoalTriggers
extends RefCounted
## Quando un obiettivo nasce da solo (logica pura). Guarda i modelli che l'NPC conosce
## con `auto` acceso e, se le loro condizioni valgono (stagione, carattere, un ricordo
## fresco, qualcuno giù di morale lì accanto), lo fa cominciare. Il caso passa da
## ctx.rng, una volta al giorno per obiettivo. Vedi docs/schede/06_obiettivi.md.

## Ogni quante ore di gioco si guarda se nasce qualcosa.
const CHECK_HOURS := 0.5
## Un ricordo conta come innesco per queste ore di gioco.
const FRESH_HOURS := 48.0
## Peso del ricordo che resta all'altro, per punto di about_mood (10 di umore = 40).
const ABOUT_WEIGHT := 4.0


## Da chiamare a ogni tick: fa nascere al massimo un obiettivo. Lo restituisce, o null.
static func spawn(mind: NpcMind, ctx: WorldContext) -> Goal:
	var book := mind.goals
	var now := ctx.total_hours()
	if now < book.next_trigger_check:
		return null
	book.next_trigger_check = now + CHECK_HOURS
	SocialIntentions.update(mind, ctx)
	if book.open_goals().size() >= GoalBook.MAX_OPEN:
		return null
	for def: GoalDefinition in book.definitions.values():
		if not def.auto or book.find(def.id) != null or not _rested(def, book, ctx.day):
			continue
		var about: Variant = _conditions(def, mind, ctx)
		if about == null:
			continue
		if def.daily_chance < 1.0:
			if int(book.rolled.get(def.id, 0)) == ctx.day:
				continue  # oggi ha già tirato: non gli è venuto in mente
			book.rolled[def.id] = ctx.day
			if ctx.rng.randf() > def.daily_chance:
				continue
		var g := book.start(def.id, ctx.day)
		if g != null:
			g.about = about
			return g
	return null


## Non l'ha appena fatto (cooldown_days) e, se è da una volta sola, non l'ha mai avuto.
static func _rested(def: GoalDefinition, book: GoalBook, day: int) -> bool:
	if not book.last_born.has(def.id):
		return true
	return not def.once and day - int(book.last_born[def.id]) >= maxi(def.cooldown_days, 1)


## Null se le condizioni non valgono; altrimenti di chi parla l'obiettivo (&"" = di nessuno).
static func _conditions(def: GoalDefinition, mind: NpcMind, ctx: WorldContext) -> Variant:
	if not def.seasons.is_empty() and not def.seasons.has(GameTime.season_of_day(ctx.day)):
		return null
	if def.min_trait != &"" and (mind.personality == null or mind.personality.get_axis(def.min_trait) < def.min_trait_value):
		return null
	var about := &""
	if def.remembers_verb != &"":
		var m := _fresh_memory(def, mind, ctx.total_hours())
		if m == null:
			return null
		if m.subject != mind.npc_id:
			about = m.subject
	if def.resents_below < 0.0:
		var people: Array[StringName] = []
		people.assign(ctx.npc_places.keys())
		about = MindMemory.most_resented(mind, people, def.resents_below)
		if about == &"":
			return null
	if def.intention != &"":
		# solo verso gli abitanti: il giocatore non ha una casa dove andare a cercarlo
		about = SocialIntentions.target(mind, def.intention, ctx.npc_places.keys())
		if about == &"":
			return null
	if def.sees_sad_below > 0.0:
		about = _sad_neighbour(def, mind, ctx)
		if about == &"":
			return null
	return about


static func _fresh_memory(def: GoalDefinition, mind: NpcMind, now: float) -> Memory:
	for m in mind.memory.memories:
		if m.verb == def.remembers_verb and now - m.game_time <= FRESH_HOURS \
				and (def.remembers_object == &"" or m.object == def.remembers_object) \
				and (not def.remembers_me or (m.object == mind.npc_id and m.subject != mind.npc_id)):
			return m
	return null


## Chi, nello stesso luogo, ha l'umore sotto la soglia (il più giù), tra quelli a cui
## non vuole male. L'umore degli altri si vede in faccia: arriva da ctx.moods.
static func _sad_neighbour(def: GoalDefinition, mind: NpcMind, ctx: WorldContext) -> StringName:
	var worst := &""
	var lowest := def.sees_sad_below
	for other in ctx.others_at_same_place(mind.npc_id):
		var mood := float(ctx.moods.get(other, 100.0))
		if mood < lowest and mind.affection_for(other) >= 0.0:
			lowest = mood
			worst = other
	return worst


## Un obiettivo riuscito che riguardava qualcuno gli lascia il segno: umore, affetto e
## il ricordo (def.about_verb: gli sono stati vicino, o gliene hanno dette quattro). Lo chiama chi ha in mano tutte le menti (WorldState).
static func comfort(def: GoalDefinition, goal: Goal, doer: StringName, other: NpcMind, now: float) -> void:
	if other == null or def == null or def.about_mood == 0.0 or goal.about == &"":
		return
	other.agent.add_mood(def.about_mood)
	other.relationship_with(doer).affection = minf(other.relationship_with(doer).affection + def.about_mood * 0.5, 100.0)
	var m := Memory.new()
	m.id = StringName("%s_%s_%s_%d" % [doer, def.about_verb, other.npc_id, int(now / 24.0) + 1])
	m.subject = doer
	m.verb = def.about_verb
	m.object = other.npc_id
	m.game_time = now
	m.emotional_weight = def.about_mood * ABOUT_WEIGHT
	other.memory.add(m)
