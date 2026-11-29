class_name PlaceInfo
extends RefCounted
## Un luogo del paese visto dalla simulazione: posizione, tag e orari.
## Lo crea WorldState a partire dai PlaceMarker della scena.

var id: StringName
var position: Vector3
## Cosa offre il luogo: &"acqua", &"casa", &"cibo", ...
var tags: Array[StringName] = []
## Orario di apertura (0..24). Se close < open scavalca la mezzanotte.
var open_hour: float = 0.0
var close_hour: float = 24.0
## Di chi è (&"" = pubblico). Il letto di Rosa è suo, la fontana è di tutti.
var owner_id: StringName = &""


static func create(place_id: StringName, pos: Vector3, place_tags: Array[StringName] = [], open_h := 0.0, close_h := 24.0, owner := &"") -> PlaceInfo:
	var p := PlaceInfo.new()
	p.id = place_id
	p.position = pos
	p.tags = place_tags
	p.open_hour = open_h
	p.close_hour = close_h
	p.owner_id = owner
	return p


func has_tag(tag: StringName) -> bool:
	return tag in tags


func is_open(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	if open_hour <= close_hour:
		return h >= open_hour and h < close_hour
	return h >= open_hour or h < close_hour
