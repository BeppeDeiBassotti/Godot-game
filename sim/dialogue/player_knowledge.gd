class_name PlayerKnowledge
extends RefCounted
## Quello che il giocatore sa: fatti imparati parlando (sblocchi degli
## argomenti, DialogueTopic.requires_knowledge), oggetti trovati e voci
## sentite, che può raccontare ad altri. È la base del futuro taccuino.
## Sta in WorldState.player_knowledge; logica pura, salvabile (R8).

## id del fatto -> {"from": chi l'ha detto, "hour": ore di gioco totali}
var facts: Dictionary = {}
## Voci sentite dagli NPC, da poter raccontare (vedi DialogueSession).
var rumors := MemoryStore.new()


func knows(fact_id: StringName) -> bool:
	return facts.has(fact_id)


func knows_all(ids: Array[StringName]) -> bool:
	for id in ids:
		if not facts.has(id):
			return false
	return true


func knows_any(ids: Array[StringName]) -> bool:
	for id in ids:
		if facts.has(id):
			return true
	return false


## Impara un fatto. Restituisce true se è nuovo.
func learn(fact_id: StringName, from: StringName, hour: float) -> bool:
	if facts.has(fact_id):
		return false
	facts[fact_id] = {"from": from, "hour": hour}
	return true


## Il giocatore trova o raccoglie un oggetto: impara "oggetto_<id>".
func found_item(item_id: StringName, hour: float) -> bool:
	return learn(StringName("oggetto_%s" % item_id), AgentState.PLAYER_ID, hour)


func hear(m: Memory) -> void:
	rumors.add(m)


func to_dict() -> Dictionary:
	var out := {}
	for k: StringName in facts:
		out[String(k)] = facts[k].duplicate()
	return {"facts": out}


static func from_dict(data: Dictionary) -> PlayerKnowledge:
	var pk := PlayerKnowledge.new()
	var f: Dictionary = data.get("facts", {})
	for k: Variant in f:
		pk.facts[StringName(k)] = (f[k] as Dictionary).duplicate()
	# TODO(milestone 5): salvare anche le voci sentite (serve Memory.to_dict()).
	return pk
