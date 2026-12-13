class_name WorldClothes
extends RefCounted
## Colla dei vestiti (ClothingRules) con il paese: il baule di casa di ognuno e la prima
## vestizione. Sottile: le regole stanno in sim/clothing/.

## Contenitori dove si tengono i vestiti, in ordine di preferenza (id che cominciano così).
const WARDROBES: Array[String] = ["baule", "comodino", "credenza"]
## Caselle libere che il baule tiene sempre per i vestiti di chi ci abita.
const SPARE_SLOTS := 6


## WorldState e GameClock presi dall'albero: questo file si compila anche dagli script di
## prova, che partono prima degli autoload.
static func _node(name: String) -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null(NodePath(name))


## Il baule di casa di `npc_id` (un contenitore di uno di casa sua), o null (Bill).
static func wardrobe_of(npc_id: StringName) -> Inventory:
	var world := _node("WorldState")
	if world == null:
		return null
	var containers: Dictionary = world.get(&"containers")
	var h := Household.of(npc_id, world.get(&"households"))
	var members: Array[StringName] = [npc_id]
	if h != null:
		members.assign(h.members)
	var best: Inventory = null
	var best_rank := WARDROBES.size()
	for id: StringName in containers:
		var row: Dictionary = containers[id]
		if not members.has(StringName(row["owner"])) or String(id).ends_with("_2"):
			continue
		for i in WARDROBES.size():
			if i < best_rank and String(id).begins_with(WARDROBES[i]):
				best_rank = i
				best = row["inventory"]
	if best != null:
		# il baule ha posto per i vestiti di casa, anche dopo un caricamento
		best.base_slots = maxi(best.base_slots, best.used_slots() + SPARE_SLOTS)
		best.base_weight = maxf(best.base_weight, best.total_weight() + 10.0)
	return best


## La prima volta che serve: crea il guardaroba di `npc_id` (scheda `def`), suo.
static func dress(npc_id: StringName, def: NpcDefinition, agent: AgentState) -> void:
	if agent == null or agent.dressed or def == null or def.clothes.is_empty():
		return
	agent.dressed = true
	var world := _node("WorldState")
	var clock := _node("GameClock")
	if world == null or clock == null:
		return
	var time: GameTime = clock.get(&"time")
	var trunk := wardrobe_of(npc_id)
	if trunk != null:
		# posto per tutto il guardaroba nuovo (in una casa di tre, tre guardaroba)
		var n := ClothingRules.all_items(def).size()
		trunk.base_slots += n
		trunk.base_weight += n * 1.0
	ClothingRules.dress_first_time(def, npc_id, agent.worn, trunk, world.get(&"items"), time.total_hours)
