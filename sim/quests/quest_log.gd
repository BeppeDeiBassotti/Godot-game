class_name QuestLog
extends RefCounted
## Il registro delle missioni del giocatore: quali ha preso, quali ha finito e quando.
## Sta in WorldState.quests e si salva nella sezione `missioni`. I modelli delle
## missioni (QuestDefinition) non hanno stato: li carica QuestRules.load_all().

## Una missione è stata presa o finita (per gli avvisi a schermo).
signal changed(quest_id: StringName, state: int)

## Una missione si è chiusa con il finale `ending_id` parlando con `npc_id` (&"" = da
## sola): il paese esegue le conseguenze (WorldQuests).
signal ended(quest_id: StringName, ending_id: StringName, npc_id: StringName)

enum State { NONE, ACTIVE, DONE }

## Il finale di una missione che non si può più chiudere: chi doveva sentirla non c'è più.
const LOST := &"persa"

## id missione -> {"state": State, "taken": ore, "done": ore, "ending": finale o &""}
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
	entries[quest_id] = {"state": State.ACTIVE, "taken": now, "done": -1.0, "ending": &""}
	changed.emit(quest_id, State.ACTIVE)
	return true


## Chiude la missione. `ending_id` = come (per le missioni con i finali), `npc_id` = con
## chi si stava parlando.
func finish(quest_id: StringName, now: float, ending_id: StringName = &"", npc_id: StringName = &"") -> bool:
	if state(quest_id) != State.ACTIVE:
		return false
	(entries[quest_id] as Dictionary)["state"] = State.DONE
	(entries[quest_id] as Dictionary)["done"] = now
	(entries[quest_id] as Dictionary)["ending"] = ending_id
	changed.emit(quest_id, State.DONE)
	if ending_id != &"":
		ended.emit(quest_id, ending_id, npc_id)
	return true


## Com'è finita (&"" = non finita, o una missione senza finali).
func ending_of(quest_id: StringName) -> StringName:
	return StringName((entries.get(quest_id, {}) as Dictionary).get("ending", &""))


## Quando è stata presa (o finita): ore di gioco totali, -1 se mai.
func taken_at(quest_id: StringName) -> float:
	return float((entries.get(quest_id, {}) as Dictionary).get("taken", -1.0))


func done_at(quest_id: StringName) -> float:
	return float((entries.get(quest_id, {}) as Dictionary).get("done", -1.0))


## Per F3: "porcini_toni in corso, ..." o "nessuna".
func describe() -> String:
	var parts: PackedStringArray = []
	for id: StringName in entries:
		var how := ending_of(id)
		parts.append("%s %s" % [id, "in corso" if is_active(id) else ("finita" if how == &"" else "finita (%s)" % how)])
	return ", ".join(parts) if not parts.is_empty() else "nessuna"


## Gli stati si scrivono per nome, così un salvataggio resta leggibile se l'enum cambia.
func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in entries:
		var e: Dictionary = entries[id]
		out[String(id)] = {"state": State.keys()[int(e["state"])], "taken": float(e["taken"]), "done": float(e["done"]),
			"ending": String(e.get("ending", &""))}
	return out


func load_dict(d: Dictionary) -> void:
	entries.clear()
	for key: Variant in d:
		var e: Dictionary = d[key]
		var name := String(e.get("state", "NONE"))
		if not State.has(name):
			continue
		entries[StringName(String(key))] = {"state": State[name], "taken": float(e.get("taken", -1.0)), "done": float(e.get("done", -1.0)),
			"ending": StringName(String(e.get("ending", "")))}
