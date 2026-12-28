class_name SceneFacts
extends RefCounted
## I VALORI che le condizioni delle scene leggono (SceneGate.holds): li raccoglie dalla
## simulazione così com'è nel momento in cui si parla. È l'unico punto dove le scene
## scritte a mano toccano il resto: una condizione nuova si aggiunge qui e in SceneGate.
## Logica pura (scheda 19, P4): la chiamano la colla delle scene (WorldScenes) e i test.


## Tutto quello che una scena può chiedere su `mind` e sul giocatore, adesso.
## `here` = il luogo dove si parla; `book` = il registro delle scene; `catalog` = i segreti.
static func collect(mind: NpcMind, ctx: WorldContext, knowledge: PlayerKnowledge, player: AgentState, here: StringName = &"", book: SceneBook = null, catalog: SecretCatalog = null, debts: DebtBook = null) -> Dictionary:
	var values := {}
	if mind == null:
		return values
	var me := AgentState.PLAYER_ID
	var r: Relationship = mind.relationships.get(me)
	values[SceneGate.REGARD] = mind.regard_for(me)
	values[SceneGate.TRUST] = mind.trust_for(me)
	values[SceneGate.RAPPORT] = LineGrammar.rapport(mind)
	values[SceneGate.SUSPICION] = r.suspicion if r != null else 0.0
	values[SceneGate.MOOD] = mind.satisfaction
	values[SceneGate.ROLE] = mind.role
	values[SceneGate.PLACE] = here
	values[SceneGate.REMEMBERS] = _remembered(mind)
	values[SceneGate.BOND] = _bonds(mind)
	if ctx != null:
		values[SceneGate.HOUR] = ctx.hour
		values[SceneGate.DAY] = ctx.day
		values[SceneGate.PRESENT] = ctx.people_at(here, mind.npc_id) if here != &"" else ([] as Array[StringName])
		values[SceneGate.MONTH_DAY] = GameTime.day_of_month_of(ctx.day)
	_about_player(values, knowledge, player, book, catalog)
	var states: Array[StringName] = []
	if player != null and ArmedRules.carried(player) != null:
		states.append(&"armato")
	if not (values.get(SceneGate.PRESENT, []) as Array).any(func(id: StringName) -> bool: return id != me):
		states.append(&"solo")
	values[SceneGate.STATE] = states
	if debts != null:
		var owed := {}
		for d in debts.of_debtor(me):
			owed[d.creditor] = debts.owed(me, d.creditor)
		values[SceneGate.DEBT] = owed
	return values


## I valori che non dipendono da un abitante: cosa sa il giocatore, cosa ha addosso, le
## scene vissute, il giorno e l'ora. Li leggono le missioni (QuestFacts) per i passi, che
## si controllano anche quando non si sta parlando con nessuno.
static func without_mind(ctx: WorldContext, knowledge: PlayerKnowledge, player: AgentState, book: SceneBook = null, catalog: SecretCatalog = null) -> Dictionary:
	var values := {}
	if ctx != null:
		values[SceneGate.HOUR] = ctx.hour
		values[SceneGate.DAY] = ctx.day
		values[SceneGate.MONTH_DAY] = GameTime.day_of_month_of(ctx.day)
	_about_player(values, knowledge, player, book, catalog)
	return values


static func _about_player(values: Dictionary, knowledge: PlayerKnowledge, player: AgentState, book: SceneBook, catalog: SecretCatalog) -> void:
	var carried := SecretRules.carried_ids(player)
	values[SceneGate.ITEM] = carried
	values[SceneGate.MONEY] = player.money if player != null else 0
	if knowledge != null:
		values[SceneGate.KNOWS] = knowledge.facts.keys()
		values[SceneGate.CLUE] = knowledge.clues.keys()
		# senza un catalogo passato a mano vale quello del giocatore, cioè quello del gioco
		var known := catalog if catalog != null else knowledge.secrets_catalog()
		var levels := {}
		for s in known.all():
			var level := int(SecretRules.level(knowledge, s, carried))
			if level > 0:
				levels[s.id] = level
		values[SceneGate.SECRET] = levels
	if book != null:
		book.add_to(values)


## I verbi di quello che l'abitante ricorda che il giocatore ha fatto a lui o davanti a lui.
static func _remembered(mind: NpcMind) -> Array[StringName]:
	var verbs: Array[StringName] = []
	for m in mind.memory.about(AgentState.PLAYER_ID):
		if not verbs.has(m.verb):
			verbs.append(m.verb)
	return verbs


## La stima dell'abitante per ognuno di quelli con cui ha un rapporto.
static func _bonds(mind: NpcMind) -> Dictionary:
	var out := {}
	for id: Variant in mind.relationships:
		var who := StringName(id)
		if who != AgentState.PLAYER_ID:
			out[who] = mind.regard_for(who)
	return out
