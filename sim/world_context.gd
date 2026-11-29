class_name WorldContext
extends RefCounted
## Fotografia del mondo passata alla mente di un NPC a ogni tick cognitivo.
## La costruisce WorldState.make_context(); nei test si costruisce a mano.

var day: int = 1
var hour: float = 8.0            # 0..24, con frazioni
## npc_id -> luogo in cui si trova ora (&"" se in cammino).
var npc_places: Dictionary = {}
var rng := RandomNumberGenerator.new()


func place_of(npc_id: StringName) -> StringName:
	return npc_places.get(npc_id, &"")


func is_at(npc_id: StringName, place: StringName) -> bool:
	return place == &"" or place_of(npc_id) == place


## Altri NPC nello stesso luogo di `npc_id`.
func others_at_same_place(npc_id: StringName) -> Array[StringName]:
	var here := place_of(npc_id)
	var result: Array[StringName] = []
	if here == &"":
		return result
	for other: StringName in npc_places:
		if other != npc_id and npc_places[other] == here:
			result.append(other)
	return result
