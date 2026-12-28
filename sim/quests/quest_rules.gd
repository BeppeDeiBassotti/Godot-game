class_name QuestRules
extends RefCounted
## Le regole delle missioni (logica pura): quando un abitante te ne propone una, a che
## punto sei con ogni passo, cosa succede quando la consegni. I dati sono in
## data/missioni/ (QuestDefinition), lo stato in QuestLog; il dialogo è QuestTalk, il
## menu (tasto M) è ui/quest_screen.gd. Vedi docs/sistemi/missioni.md.

const DIR := "res://data/missioni/"
## Verbo del ricordo di chi ha avuto il lavoro fatto.
const VERB_DONE := &"did_quest"


## Le missioni dei dati: id -> QuestDefinition.
static func load_all(dir: String = DIR) -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for file in DirAccess.get_files_at(dir):
		var path := dir + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var def := load(path) as QuestDefinition
			if def != null and def.id != &"":
				out[def.id] = def
	return out


## Le missioni che dà `giver` (nell'ordine dei dati).
static func given_by(defs: Dictionary, giver: StringName) -> Array[QuestDefinition]:
	var out: Array[QuestDefinition] = []
	for id: StringName in defs:
		var def: QuestDefinition = defs[id]
		if def.giver == giver:
			out.append(def)
	return out


## `mind` te la propone adesso? Ti deve conoscere, non dev'essere un bambino, gli devi
## piacere almeno quanto chiede la missione, e non l'hai già presa. `values` = i valori
## del dialogo (QuestFacts), per le condizioni in più della missione (`offer_when`).
static func can_offer(def: QuestDefinition, mind: NpcMind, book: QuestLog, knowledge: PlayerKnowledge, values: Dictionary = {}) -> bool:
	if def == null or mind == null or book == null or mind.npc_id != def.giver:
		return false
	if book.state(def.id) != QuestLog.State.NONE or Childhood.is_child(mind):
		return false
	if knowledge != null and not knowledge.has_met(mind.npc_id):
		return false
	if def.after != &"" and not book.is_done(def.after):
		return false
	if not SceneGate.all_hold(def.offer_when, values):
		return false
	# Se un finale che si chiude da solo vale già (la scena è già finita così, la denuncia
	# è già fatta), la cosa è già successa: accettando si verrebbe pagati per niente.
	if auto_ending(def, values) != null:
		return false
	return mind.affection_for(AgentState.PLAYER_ID) >= def.min_affection


## Quanti oggetti di uno dei tipi `ids` ha `inv`.
static func count_items(inv: Inventory, ids: Array[StringName]) -> int:
	if inv == null:
		return 0
	var n := 0
	for item in inv.items:
		if item != null and ids.has(item.item_id):
			n += 1
	return n


## Gli oggetti "sbagliati" di un passo: hanno il tag esca ma non sono tra quelli chiesti.
static func decoys(inv: Inventory, obj: QuestObjective) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if inv == null or obj == null or obj.decoy_tag == &"":
		return out
	for item in inv.items:
		if item != null and item.definition != null and item.definition.has_tag(obj.decoy_tag) and not obj.item_ids.has(item.item_id):
			out.append(item)
	return out


## Il passo `obj` è fatto? DELIVER e DECIDE non sono mai fatti da soli: li chiude la
## consegna, o uno dei finali. `values` = i valori di QuestFacts, per i passi WHEN.
static func is_done(obj: QuestObjective, player: AgentState, knowledge: PlayerKnowledge, ordinances: OrdinanceBook, now: float, values: Dictionary = {}) -> bool:
	match obj.kind:
		QuestObjective.Kind.WHEN:
			return SceneGate.all_hold(obj.when, values)
		QuestObjective.Kind.KNOW_FACT:
			return knowledge != null and knowledge.knows(obj.fact_id)
		QuestObjective.Kind.HAVE_ITEMS:
			return player != null and count_items(player.inventory, obj.item_ids) >= obj.count
		QuestObjective.Kind.HAVE_PERMIT:
			return ordinances != null and ordinances.has_permit(AgentState.PLAYER_ID, now)
	return false


## Si può consegnare: tutti i passi obbligatori (tranne la consegna) sono fatti.
static func ready(def: QuestDefinition, player: AgentState, knowledge: PlayerKnowledge, ordinances: OrdinanceBook, now: float, values: Dictionary = {}) -> bool:
	for obj in def.objectives:
		if obj.optional or obj.kind == QuestObjective.Kind.DELIVER or obj.kind == QuestObjective.Kind.DECIDE:
			continue
		if not is_done(obj, player, knowledge, ordinances, now, values):
			return false
	return true


## Le righe del menu: una per passo, {text, hint, done, optional, have, count}. Con la
## missione finita tutti i passi sono fatti.
static func progress(def: QuestDefinition, book: QuestLog, player: AgentState, knowledge: PlayerKnowledge, ordinances: OrdinanceBook, now: float, values: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var finished := book != null and book.is_done(def.id)
	for obj in def.objectives:
		var done := finished or is_done(obj, player, knowledge, ordinances, now, values)
		var text := obj.text
		if obj.kind == QuestObjective.Kind.HAVE_ITEMS and not finished:
			text += " (%d di %d)" % [mini(count_items(player.inventory if player != null else null, obj.item_ids), obj.count), obj.count]
		out.append({"text": text, "hint": obj.hint if not done else "", "done": done, "optional": obj.optional})
	return out


## I finali che si possono scegliere adesso parlando con `npc_id`: le loro condizioni
## valgono con i valori di quel dialogo. Nell'ordine dei dati.
static func open_endings(def: QuestDefinition, npc_id: StringName, values: Dictionary) -> Array[QuestEnding]:
	var out: Array[QuestEnding] = []
	for e in def.endings:
		if e != null and e.npc == npc_id and npc_id != &"" and e.is_open(values):
			out.append(e)
	return out


## Il finale che chiude la missione da sola, adesso (il primo dei dati le cui condizioni
## valgono), o null.
static func auto_ending(def: QuestDefinition, values: Dictionary) -> QuestEnding:
	for e in def.endings:
		if e != null and e.npc == &"" and e.is_open(values):
			return e
	return null


## Gli abitanti che servono ancora per chiudere `def`: chi l'ha data e quelli dei finali.
## Se non c'è più nessuno di loro (morti, partiti) la missione è persa.
static func closers(def: QuestDefinition) -> Array[StringName]:
	var out: Array[StringName] = [def.giver]
	for e in def.endings:
		if e != null and e.npc != &"" and not out.has(e.npc):
			out.append(e.npc)
	return out


## Consegna: gli oggetti chiesti passano a chi ha dato la missione (`giver`), il
## giocatore riceve la ricompensa, la missione è finita. Restituisce false (e non cambia
## niente) se non è pronta o se la ricompensa non entra nello zaino.
static func deliver(def: QuestDefinition, book: QuestLog, player: AgentState, giver: AgentState, items: ItemRegistry, knowledge: PlayerKnowledge, ordinances: OrdinanceBook, now: float) -> bool:
	if not book.is_active(def.id) or player == null or items == null or not ready(def, player, knowledge, ordinances, now):
		return false
	var rewards: Array[ItemDefinition] = []
	for id: Variant in def.reward_items:
		var item_def := ItemDefinition.find(StringName(String(id)))
		if item_def == null:
			continue
		for i in int(def.reward_items[id]):
			rewards.append(item_def)
	var wanted := def.items_objective()
	var handed: Array[ItemInstance] = []
	if wanted != null:
		for item in player.inventory.items:
			if handed.size() >= wanted.count:
				break
			if item != null and wanted.item_ids.has(item.item_id):
				handed.append(item)
	for item in handed:
		Inventory.transfer(item, player.inventory, giver.inventory if giver != null else null, AgentState.PLAYER_ID, now)
		if giver != null and (item.owner_id == &"" or item.owner_id == AgentState.PLAYER_ID):
			item.owner_id = giver.id
	if not _fits(player.inventory, rewards):
		# niente posto: si torna indietro, i porcini restano al giocatore
		for item in handed:
			Inventory.transfer(item, giver.inventory if giver != null else null, player.inventory, AgentState.PLAYER_ID, now)
			item.owner_id = AgentState.PLAYER_ID
		return false
	for item_def in rewards:
		Inventory.transfer(items.create(item_def, AgentState.PLAYER_ID), null, player.inventory, giver.id if giver != null else &"", now)
	if def.reward_money > 0:
		Money.pay(giver if giver != null and giver.money >= def.reward_money else null, player, def.reward_money)
	return book.finish(def.id, now)


## La ricompensa entra? Ogni tipo deve avere posto (le ricompense sono poche cose).
static func _fits(inv: Inventory, defs: Array[ItemDefinition]) -> bool:
	var weight := 0.0
	for d in defs:
		weight += d.weight
		if not inv.has_room_for(d, AgentState.PLAYER_ID):
			return false
	return inv.total_weight() + weight <= inv.max_weight + 0.0001
