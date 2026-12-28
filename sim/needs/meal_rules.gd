class_name MealRules
extends RefCounted
## I pasti seguono la fame, non solo l'orologio: chi è sazio non mangia, nemmeno se è
## l'ora del pranzo, e saltare un pasto da sazi non pesa. Due pasti (a casa e poi
## all'osteria) contano come la stessa cosa appena fatta (RepeatRules).
## Diario del 28/12/2026: un pasto su quattro cominciava con la fame sopra 80.

## Con la fame (0 = affamato, 100 = sazio) da qui in su non si mette a tavola.
const FULL := 80.0
## Sotto questo valore, saltare il pasto pesa come ogni impegno saltato.
const HUNGRY := 60.0
## La chiave comune dei pasti tra le cose appena fatte (NpcMind.done_at).
const MEAL_KEY := &"_pasto"


## È un pasto: toglie davvero la fame.
static func is_meal(action: NpcAction) -> bool:
	return action != null and NpcMind.really_satisfies(action, &"fame")


## Troppo sazio per questa azione adesso.
static func too_full(mind: NpcMind, action: NpcAction) -> bool:
	if not is_meal(action):
		return false
	var hunger: Need = mind.needs.get(&"fame")
	return hunger != null and hunger.value >= FULL


## Un impegno saltato che era un pasto, e lui non ha fame: non è una mancanza.
static func skipped_gladly(mind: NpcMind, entry: Dictionary) -> bool:
	if entry.get("outcome", "") != "MISSED":
		return false
	var hunger: Need = mind.needs.get(&"fame")
	if hunger == null or hunger.value < HUNGRY:
		return false
	var ids: Array = entry.get("actions", [])
	if ids.is_empty():
		return false
	for a: NpcAction in mind.actions:
		if String(a.id) == String(ids[0]):
			return is_meal(a)
	return false
