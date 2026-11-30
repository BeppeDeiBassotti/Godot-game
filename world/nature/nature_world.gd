class_name NatureWorld
extends RefCounted
## Il ponte tra il mondo (terreno, orologio) e la logica della natura in sim/nature/.
## Costruisce l'Habitat di un punto leggendo TerrainZones (zone del terreno,
## alberi, torrente, pascoli) e dà il mese corrente.

## Raggio (m) in cui un albero conta come "ospite" di un fungo.
const TREE_RADIUS := 9.0
## Quota della piazza e scala del dislivello, se TerrainZones non c'è.
const VILLAGE_ALTITUDE := 800.0
const ALTITUDE_SCALE := 4.0

static var _terrain: Object
static var _terrain_checked := false


## L'istanza condivisa di TerrainZones (sim/world/terrain_zones.gd), o null se
## nel progetto non c'è ancora. Cercata per nome per non dipendere dal file.
static func terrain() -> Object:
	if not _terrain_checked:
		_terrain_checked = true
		for c in ProjectSettings.get_global_class_list():
			if c["class"] == "TerrainZones":
				var script := load(c["path"]) as Script
				if script != null and script.has_method("shared"):
					_terrain = script.call("shared")
	return _terrain


static func habitat_at(pos: Vector3) -> Habitat:
	var h := Habitat.new()
	var t := terrain()
	if t == null:
		_fallback(h, pos)
		return h
	h.altitude = float(t.call("altitude_slm", pos))
	h.river_distance = float(t.call("distance_to_river", pos))
	h.pasture = bool(t.call("is_pasture", pos))
	h.zone = StringName(t.call("zone_at", pos))
	for tree: Variant in t.call("trees_near", pos, TREE_RADIUS):
		h.add_tree(StringName(tree["species"]))
	return h


## Senza TerrainZones: alberi tipici della fascia di quota, niente torrente.
static func _fallback(h: Habitat, pos: Vector3) -> void:
	h.altitude = VILLAGE_ALTITUDE + pos.y * ALTITUDE_SCALE
	var band: Array
	if h.altitude < 880.0:
		band = [&"castagno", &"quercia", &"faggio", &"betulla"]
	elif h.altitude < 1040.0:
		band = [&"faggio", &"abete_bianco", &"betulla"]
	elif h.altitude < 1560.0:
		band = [&"abete_rosso", &"larice", &"abete_bianco"]
	else:
		band = []
	for tree: Variant in band:
		h.add_tree(tree)


static func clock() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(^"GameClock") if tree != null else null


static func now() -> float:
	var c := clock()
	return c.time.total_hours if c != null else 0.0


static func hour() -> float:
	var c := clock()
	return c.time.hour() if c != null else 12.0


static func month() -> int:
	var c := clock()
	return NatureCalendar.month_of(c.time if c != null else null)


## Punto del terreno sotto `pos` (o null).
static func ground_at(node: Node3D, pos: Vector3, exclude: Array[RID] = []) -> Variant:
	var space := node.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 3.0, pos + Vector3.DOWN * 30.0)
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	return null if hit.is_empty() else hit.position
