class_name TestPlaces
extends RefCounted
## Luoghi finti per i test, con le stesse posizioni della scena di prova.


static func village() -> Dictionary:
	var list: Array[PlaceInfo] = [
		PlaceInfo.create(&"casa_ernesto", Vector3(-10, 0, 8), [&"acqua", &"casa"]),
		PlaceInfo.create(&"piazzetta", Vector3(2, 0, 2), [&"acqua"]),
		PlaceInfo.create(&"osteria", Vector3(12, 0, 0.5), [&"acqua"], 11.0, 24.0),
		PlaceInfo.create(&"bosco", Vector3(-29, 0, -25)),
	]
	var d := {}
	for p in list:
		d[p.id] = p
	return d


static func position_of(places: Dictionary, place_id: StringName) -> Vector3:
	var p: PlaceInfo = places.get(place_id)
	return p.position if p != null else Vector3.ZERO
