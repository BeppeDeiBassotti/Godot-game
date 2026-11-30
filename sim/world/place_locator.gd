class_name PlaceLocator
extends RefCounted
## In quale luogo si trova un personaggio, ricavato dalla POSIZIONE (R9) e non
## da dove vuole andare. Logica pura: la usa WorldState.place_at() per gli NPC
## e in futuro per il giocatore.

## Oltre questo dislivello (metri) un luogo è su un altro piano e non conta.
const MAX_HEIGHT_GAP := 2.0


## Il luogo in cui si trova chi sta in `pos`, &"" se non è in nessun luogo.
## `preferred` è il luogo dove sta andando: se è entro `radius` vince sugli
## altri (in una casa letto e tavolo sono vicini: chi va a letto è "a letto").
## Altrimenti vale il luogo più vicino entro `radius`. Le distanze sono in
## pianta; un `preferred` che non è tra i `places` non conta.
static func place_at(pos: Vector3, places: Dictionary, radius: float, preferred: StringName = &"") -> StringName:
	var wanted: PlaceInfo = places.get(preferred)
	if wanted != null and _flat_distance(pos, wanted.position) <= radius:
		return preferred
	var best: StringName = &""
	var best_dist := radius
	for p: PlaceInfo in places.values():
		if absf(p.position.y - pos.y) > MAX_HEIGHT_GAP:
			continue
		var d := _flat_distance(pos, p.position)
		if d <= best_dist:
			best_dist = d
			best = p.id
	return best


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
