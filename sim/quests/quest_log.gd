class_name QuestLog
extends RefCounted
## Il registro delle missioni del giocatore: quali ha preso, quali ha finito e quando.
## Sta in WorldState.quests e si salva nella sezione `missioni`. I modelli delle
## missioni (QuestDefinition) non hanno stato: li carica QuestRules.load_all().

## Una missione è stata presa o finita (per gli avvisi a schermo).
signal changed(quest_id: StringName, state: int)

enum State { NONE, ACTIVE, DONE }

## id missione -> {"state": State, "taken": ore, "done": ore}
var entries: Dictionary = {}


func state(quest_id: StringName) -> State:
	return int((entries.get(quest_id, {}) as Dictionary).get("state", State.NONE)) as State


func is_active(quest_id: StringName) -> bool:
	return state(quest_id) == State.ACTIVE


func is_done(quest_id: StringName) -> bool:
	return state(quest_id) == State.DONE


func start(quest_id: StringName, now: float) -> bool:
	if state(quest_id) != State.NONE:
		return false
	entries[quest_id] = {"state": State.ACTIVE, "taken": now, "done": -1.0}
	changed.emit(quest_id, State.ACTIVE)
	return true


func finish(quest_id: StringName, now: float) -> bool:
	if state(quest_id) != State.ACTIVE:
		return false
	(entries[quest_id] as Dictionary)["state"] = State.DONE
	(entries[quest_id] as Dictionary)["done"] = now
	changed.emit(quest_id, State.DONE)
	return true


## Quando è stata presa (o finita): ore di gioco totali, -1 se mai.
func taken_at(quest_id: StringName) -> float:
	return float((entries.get(quest_id, {}) as Dictionary).get("taken", -1.0))


func done_at(quest_id: StringName) -> float:
	return float((entries.get(quest_id, {}) as Dictionary).get("done", -1.0))


## Per F3: "porcini_toni in corso, ..." o "nessuna".
func describe() -> String:
	var parts: PackedStringArray = []
	for id: StringName in entries:
		parts.append("%s %s" % [id, "in corso" if is_active(id) else "finita"])
	return ", ".join(parts) if not parts.is_empty() else "nessuna"


## Gli stati si scrivono per nome, così un salvataggio resta leggibile se l'enum cambia.
func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in entries:
		var e: Dictionary = entries[id]
		out[String(id)] = {"state": State.keys()[int(e["state"])], "taken": float(e["taken"]), "done": float(e["done"])}
	return out


func load_dict(d: Dictionary) -> void:
	entries.clear()
	for key: Variant in d:
		var e: Dictionary = d[key]
		var name := String(e.get("state", "NONE"))
		if not State.has(name):
			continue
		entries[StringName(String(key))] = {"state": State[name], "taken": float(e.get("taken", -1.0)), "done": float(e.get("done", -1.0))}
