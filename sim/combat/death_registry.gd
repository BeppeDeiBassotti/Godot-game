class_name DeathRegistry
extends RefCounted
## Chi è morto in paese, quando, di cosa e per mano di chi (WorldState.deaths).
## La morte è per sempre: una voce non si toglie (scheda 2, C4). Si salva.

## id -> {cause, killer, time, place}
var dead: Dictionary = {}


func record(id: StringName, cause: StringName, killer: StringName, now: float, place: StringName) -> bool:
	if id == &"" or dead.has(id):
		return false
	dead[id] = {"cause": String(cause), "killer": String(killer), "time": now, "place": String(place)}
	return true


func is_dead(id: StringName) -> bool:
	return dead.has(id)


func killer_of(id: StringName) -> StringName:
	return StringName((dead.get(id, {}) as Dictionary).get("killer", ""))


func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in dead:
		out[String(id)] = (dead[id] as Dictionary).duplicate()
	return out


func load_dict(d: Dictionary) -> void:
	dead.clear()
	for key: Variant in d:
		dead[StringName(key)] = (d[key] as Dictionary).duplicate()
