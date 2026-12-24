class_name SceneApply
extends RefCounted
## Esegue le conseguenze di una scena scritta a mano (le richieste di SceneRun.requests)
## passando dalle porte che ci sono già (R6): rapporti con Relationship.adjust_lasting(),
## oggetti con Inventory.transfer(), soldi con Money.pay(), conoscenze con
## PlayerKnowledge. Quello che ha bisogno del paese vivo (un ricordo che deve girare
## come voce, un patto, un'intenzione) NON lo fa: lo restituisce a chi chiama, che lo
## porta alla porta giusta (WorldScenes). Logica pura (scheda 19, P4).

## Le richieste che questa classe lascia al paese.
const FOR_THE_WORLD: Array[StringName] = [SceneEffect.REMEMBER, SceneEffect.PACT, SceneEffect.INTENT,
	SceneEffect.FACT, SceneEffect.REVEAL, SceneEffect.BETWEEN, SceneEffect.PAUSE, SceneEffect.DENY, SceneEffect.SETTLE,
	SceneEffect.DEPART, SceneEffect.LATER]


## Le richieste che possono valere per un altro abitante (`subject`).
const PERSONAL: Array[StringName] = [SceneEffect.REGARD, SceneEffect.TRUST, SceneEffect.SUSPICION, SceneEffect.MOOD]


## Esegue `requests` nell'ordine. Restituisce quelle che non ha potuto fare qui: quelle
## di FOR_THE_WORLD e quelle fallite (oggetto che non c'è, soldi che mancano), queste
## con "failed" = true, così chi chiama lo vede in F3 invece di perderle in silenzio.
static func apply(requests: Array, mind: NpcMind, knowledge: PlayerKnowledge, player: AgentState, items: ItemRegistry, now: float, day: int, minds: Dictionary = {}) -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	for request: Variant in requests:
		var q: Dictionary = request
		var kind := StringName(q.get("kind", &""))
		if FOR_THE_WORLD.has(kind):
			left.append(q)
		elif not _one(kind, q, mind, knowledge, player, items, now, day, minds):
			var failed := q.duplicate()
			failed["failed"] = true
			left.append(failed)
	return left


static func _one(kind: StringName, q: Dictionary, mind: NpcMind, knowledge: PlayerKnowledge, player: AgentState, items: ItemRegistry, now: float, day: int, minds: Dictionary) -> bool:
	var key := StringName(q.get("key", &""))
	var amount := float(q.get("amount", 0.0))
	var me := AgentState.PLAYER_ID
	# "stima +15 don_livio": vale per quell'abitante (se c'è ancora), non per chi parla
	var whose := mind
	if PERSONAL.has(kind) and StringName(q.get("subject", &"")) != &"":
		whose = minds.get(StringName(q["subject"]))
		if whose == null:
			return false
	match kind:
		SceneEffect.REGARD:
			whose.relationship_with(me).adjust_lasting(amount, 0.0)
		SceneEffect.TRUST:
			whose.relationship_with(me).adjust_lasting(0.0, amount)
		SceneEffect.SUSPICION:
			whose.relationship_with(me).add_suspicion(amount)
		SceneEffect.MOOD:
			whose.agent.add_mood(amount)
		SceneEffect.LEARN:
			return knowledge != null and (knowledge.knows(key) or knowledge.learn(key, mind.npc_id, now))
		SceneEffect.CLUE:
			return knowledge != null and (knowledge.has_clue(key) or knowledge.find_clue(key, now, "scena"))
		SceneEffect.FLAG:
			pass  # i segni li tiene SceneRun e li scrive SceneBook.record()
		SceneEffect.GIVE:
			return player != null and _hand_over(key, mind.agent.inventory, player.inventory, mind.npc_id, items, now)
		SceneEffect.TAKE:
			return player != null and _hand_over(key, player.inventory, mind.agent.inventory, me, null, now)
		SceneEffect.PAY:
			var euros := int(absf(amount))
			if euros == 0 or player == null:
				return euros == 0
			if amount < 0.0:
				return Money.pay(player, mind.agent, euros)
			# quello che non ha in tasca lo tira fuori dal cassetto: la scena non si inceppa
			var pocket := mini(mind.agent.money, euros)
			if pocket > 0:
				Money.pay(mind.agent, player, pocket)
			return pocket == euros or Money.pay(null, player, euros - pocket)
		SceneEffect.GOAL:
			return mind.goals.find(key) != null or mind.goals.start(key, day) != null
		SceneEffect.RUMOR:
			if knowledge == null:
				return false
			var fact := Memory.new()
			fact.subject = StringName(q.get("subject", &""))
			fact.verb = key
			fact.object = StringName(q.get("object", &""))
			fact.id = StringName("scena_%s_%s_%s" % [fact.subject, fact.verb, fact.object])
			fact.game_time = now
			fact.emotional_weight = amount
			fact.origin = mind.npc_id
			knowledge.rumors.add(fact)
		_:
			return false
	return true


## Un oggetto del tipo `item_id` passa di mano. Se chi dà non ce l'ha e c'è il registro,
## nasce in quel momento (l'abitante "lo tira fuori"): una scena non resta a metà perché
## nel frattempo l'oggetto è stato venduto.
static func _hand_over(item_id: StringName, from: Inventory, to: Inventory, by: StringName, items: ItemRegistry, now: float) -> bool:
	if to == null:
		return false
	var item: ItemInstance = from.find(item_id) if from != null else null
	if item != null:
		return Inventory.transfer(item, from, to, by, now)
	if items == null:
		return false
	var def := ItemDefinition.find(item_id)
	if def == null or not to.has_room_for(def, to.owner_id):
		return false
	return Inventory.transfer(items.create(def, to.owner_id), null, to, by, now)
