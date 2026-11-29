class_name TestPlaces
extends RefCounted
## Luoghi finti per i test, con le stesse posizioni della scena del paese (world/paese.tscn).


static func village() -> Dictionary:
	var list: Array[PlaceInfo] = [
		PlaceInfo.create(&"casa_ernesto", Vector3(-16.3, 0, 11.5), [&"acqua", &"casa"]),
		PlaceInfo.create(&"piazzetta", Vector3(0, 0, 2.8), [&"acqua"]),
		PlaceInfo.create(&"osteria", Vector3(20.2, 0, -3.3), [&"acqua"], 11.0, 24.0),
		PlaceInfo.create(&"bosco", Vector3(-29.7, 0, -26.8)),
	]
	var d := {}
	for p in list:
		d[p.id] = p
	return d


static func position_of(places: Dictionary, place_id: StringName) -> Vector3:
	var p: PlaceInfo = places.get(place_id)
	return p.position if p != null else Vector3.ZERO
