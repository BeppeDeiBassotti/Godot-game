class_name Habitat
extends RefCounted
## Com'è un punto del mondo per chi ci deve nascere: quota, alberi vicini,
## distanza dal torrente, pascolo. Lo costruisce il mondo (da TerrainZones)
## e lo legge ForageLogic. Dato puro: i test lo costruiscono a mano.

## Metri sul livello del mare.
var altitude: float = 800.0
## Metri dal torrente (INF = lontanissimo / non si sa).
var river_distance: float = INF
## Alberi entro qualche metro: StringName -> quanti.
var trees: Dictionary = {}
var pasture: bool = false
## Fascia del terreno (TerrainZones.zone_at), solo informativa.
var zone: StringName = &""


static func make(p_altitude: float, p_trees: Array = [], p_river: float = INF, p_pasture: bool = false) -> Habitat:
	var h := Habitat.new()
	h.altitude = p_altitude
	h.river_distance = p_river
	h.pasture = p_pasture
	for t: Variant in p_trees:
		h.add_tree(StringName(t))
	return h


func add_tree(species: StringName, count: int = 1) -> void:
	trees[species] = int(trees.get(species, 0)) + count


func has_any_tree(species: Array[StringName]) -> bool:
	for s in species:
		if trees.has(s):
			return true
	return false


func describe() -> String:
	var t := ", ".join(trees.keys().map(func(k: StringName) -> String: return String(k)))
	return "%d m s.l.m.%s%s%s" % [
		roundi(altitude),
		"" if river_distance == INF else ", torrente a %d m" % roundi(river_distance),
		", pascolo" if pasture else "",
		", alberi: " + t if t != "" else ", nessun albero"]
