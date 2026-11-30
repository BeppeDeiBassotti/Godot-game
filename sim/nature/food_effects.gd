class_name FoodEffects
extends RefCounted
## Cosa succede quando un agente mangia un oggetto. L'effetto sta nei dati
## (NatureSpecies: effect, onset_hours, duration_hours, damage), non nel codice
## di chi mangia: le mani del giocatore e, in futuro, gli NPC chiamano solo eat().


## Applica all'agente l'effetto del cibo `item_id` mangiato all'ora `now`.
## Restituisce la specie (null se non è un cibo della natura).
static func eat(condition: AgentCondition, item_id: StringName, now: float) -> NatureSpecies:
	var s := NatureSpecies.for_item(item_id)
	apply(condition, s, now)
	return s


static func apply(condition: AgentCondition, s: NatureSpecies, now: float) -> void:
	if condition == null or s == null or s.effect == &"":
		return
	condition.add_effect(s.effect, now, s.onset_hours, s.duration_hours, s.damage, s.item_id)
	# TODO(milestone 3): il cibo commestibile toglie fame (quando il giocatore avrà i bisogni, D1).
