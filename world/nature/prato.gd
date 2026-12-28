class_name Meadow
extends Node3D
## Il prato: ciuffi d'erba a "cornetto", fiori a chiazze, sassi col muschio e cespugli sparsi.
## Nasce a quadrati attorno a chi guarda (la camera) e sparisce dietro: così c'è erba ovunque
## si vada senza disegnarla tutta. Le regole (dove, quanti, che fiori) sono in
## `sim/world/meadow_rules.gd`; qui c'è il corpo: l'erba cresce solo dove il terreno è prato
## (colore verde della tavolozza), mai su strade e sentieri, sotto mobili e oggetti bassi,
## dentro le case, nel torrente, sopra i sassi. Solo decorazione: niente collisioni, niente
## navmesh, niente da salvare.

## Attorno a questo punto (il centro della piazza) non cresce niente entro `core_radius` metri.
@export var core_center := Vector3.ZERO
@export var core_radius := 11.4
## Quanti quadrati d'erba al massimo si costruiscono per fotogramma.
@export var tiles_per_frame := 2
## Sassi e cespugli sparsi si vedono fino a questa distanza.
@export var big_view_distance := 90.0

## Un prato fatto da una scena e non dal terreno: ci sta dentro il suo corpo fisico e ogni
## piano d'erba (MeshInstance3D). L'erba cresce lì come sul terreno.
const LAWN_GROUP := &"prato_piano"
## Lato delle caselle degli indici (metri).
const CELL := 4.0
## Il terreno fine attorno al paese e i quadrati in cui se ne cercano i triangoli.
const NEAR_PREFIX := "TerrenoVicino"
const NEAR_CELL := 1.0
const THIN_EVERY := 0.2
## Quale delle cose sparse è il cespuglio, e fino a dove (dal centro del quadrato) ha le foglie.
const BUSH_KIND := 3
const BUSH_NEAR := 36.0
## Altezza del ciuffo più basso dei quattro e differenza tra uno e il successivo (metri): erba
## da prato, alla caviglia.
const GRASS_SIZE := 0.24
const GRASS_STEP := 0.04

var _zones: TerrainZones
var _ready_to_grow := false
## Il suolo fine attorno al paese: per ogni casella, i suoi triangoli, e quali sono prato.
var _near := {}
var _near_tris := PackedVector2Array()
var _near_green := PackedByteArray()
## Per ogni casella del terreno, i suoi due triangoli: è prato? e dov'è il centro di ognuno.
var _green := PackedByteArray()
var _tri_center := PackedVector2Array()
var _grid_n := 0
var _grid_origin := 0.0
## Cose basse appoggiate a terra, per casella: [inversa, scatola, fondo, cima, scala].
var _low: Dictionary = {}
## Quadrati d'erba vivi: tile -> { "nodes": Array[Node], "far": MultiMesh, "count": int, "center": Vector3 }
var _tiles: Dictionary = {}
## Quadrati grandi (sassi e cespugli): tile -> Array[Node]; e i loro ingombri per casella.
var _big: Dictionary = {}
var _blockers: Dictionary = {}
var _near_tufts: Array[Mesh] = []
var _far_tufts: Array[Mesh] = []
var _flowers: Array[Mesh] = []
var _big_meshes: Array[Mesh] = []
var _far_bush: Mesh
var _lawns: Array[Array] = []  # [trasformata inversa, scatola] di ogni prato piano
var _thin_timer := 0.0


func _ready() -> void:
	# il terreno e i mobili devono essere già nel mondo fisico prima di lanciare i raggi
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	_zones = TerrainZones.shared()
	for v in 4:
		_near_tufts.append(NatureShapes.grass_tuft(900 + v, GRASS_SIZE + v * GRASS_STEP, 0))
		_far_tufts.append(NatureShapes.grass_tuft(900 + v, GRASS_SIZE + v * GRASS_STEP, 1))
	var sizes: Array[float] = [0.32, 0.28, 0.3, 0.3]
	for k in MeadowRules.FLOWER_COLORS.size():
		_flowers.append(NatureShapes.flowers(950 + k, sizes[k], MeadowRules.FLOWER_COLORS[k]))
	_big_meshes = [NatureShapes.rock(960, 0.5), NatureShapes.rock(961, 0.9), NatureShapes.rock(962, 0.32),
		BushShapes.bush("prato", 970, 1.0)]
	_far_bush = BushShapes.bush("prato", 970, 1.0, true)
	var scene := get_tree().current_scene if get_tree().current_scene != null else get_parent()
	_index_terrain(scene)
	_index_lawns()
	_index_low_things(scene)
	_ready_to_grow = _grid_n > 0


func _process(delta: float) -> void:
	if not _ready_to_grow:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	_grow(eye)
	_thin_timer -= delta
	if _thin_timer <= 0.0:
		_thin_timer = THIN_EVERY
		_thin_and_prune(eye)


## Costruisce i quadrati che mancano attorno a `eye`, i più vicini per primi.
func _grow(eye: Vector3) -> void:
	var here := MeadowRules.tile_of(eye)
	var reach := ceili((MeadowRules.END + MeadowRules.TILE) / MeadowRules.TILE)
	var limit := MeadowRules.END + MeadowRules.TILE
	var missing: Array[Vector2i] = []
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			var tile := here + Vector2i(dx, dz)
			if _tiles.has(tile):
				continue
			if MeadowRules.tile_center(tile).distance_to(Vector2(eye.x, eye.z)) < limit:
				missing.append(tile)
	if not missing.is_empty():
		var eye2 := Vector2(eye.x, eye.z)
		missing.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return MeadowRules.tile_center(a).distance_squared_to(eye2) < MeadowRules.tile_center(b).distance_squared_to(eye2))
		for i in mini(tiles_per_frame, missing.size()):
			_build_tile(missing[i])
		return
	# niente erba da fare: un quadrato di sassi e cespugli più lontano, uno per fotogramma
	var big_here := Vector2i(floori(eye.x / MeadowRules.BIG_TILE), floori(eye.z / MeadowRules.BIG_TILE))
	var big_reach := ceili(big_view_distance / MeadowRules.BIG_TILE)
	for dx in range(-big_reach, big_reach + 1):
		for dz in range(-big_reach, big_reach + 1):
			var tile := big_here + Vector2i(dx, dz)
			if not _big.has(tile):
				_build_big(tile)
				return


## Dirada i ciuffi lontani e butta i quadrati rimasti indietro.
func _thin_and_prune(eye: Vector3) -> void:
	# in pianta, come in `_grow`: con la distanza in 3D, da molto in alto i quadrati appena
	# fatti erano già "lontani" e si buttavano e rifacevano senza fine
	var drop := MeadowRules.END + MeadowRules.TILE * 3.0
	for tile: Vector2i in _tiles.keys():
		var e: Dictionary = _tiles[tile]
		var dist := (e["center"] as Vector3).distance_to(eye)
		if MeadowRules.tile_center(tile).distance_to(Vector2(eye.x, eye.z)) > drop:
			for n: Node in e["nodes"]:
				n.queue_free()
			_tiles.erase(tile)
			continue
		var far: MultiMesh = e["far"]
		if far != null and dist > MeadowRules.NEAR - 2.0:
			far.visible_instance_count = ceili(int(e["count"]) * MeadowRules.keep_fraction(dist))
	var big_drop := big_view_distance + MeadowRules.BIG_TILE * 3.0
	for tile: Vector2i in _big.keys():
		var c := Vector2((tile.x + 0.5) * MeadowRules.BIG_TILE, (tile.y + 0.5) * MeadowRules.BIG_TILE)
		if c.distance_to(Vector2(eye.x, eye.z)) > big_drop:
			for n: Node in _big[tile]:
				n.queue_free()
			_big.erase(tile)
			_blockers.erase(tile)


func _build_tile(tile: Vector2i) -> void:
	var space := get_world_3d().direct_space_state
	# sassi e cespugli attorno devono esserci già: l'erba li evita
	var c2 := MeadowRules.tile_center(tile)
	for ox: float in [-1.0, 1.0]:
		for oz: float in [-1.0, 1.0]:
			var corner := c2 + Vector2(ox, oz) * (MeadowRules.TILE * 0.5 + 2.5)
			var big_tile := Vector2i(floori(corner.x / MeadowRules.BIG_TILE), floori(corner.y / MeadowRules.BIG_TILE))
			if not _big.has(big_tile):
				_build_big(big_tile)
	var grass: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	for c in MeadowRules.candidates(tile):
		var hp: Variant = _meadow_point(space, float(c["x"]), float(c["z"]), 0.4)
		if hp == null:
			continue
		var pos: Vector3 = hp
		if _blocked(pos, 0.12):
			continue
		var s: float = c["scale"]
		var t := Transform3D(Basis(Vector3.UP, float(c["yaw"])).scaled(Vector3(s, s * float(c["stretch"]), s)), pos)
		if bool(c["flower"]):
			blooms.append(t)
		else:
			grass.append(t)
	var entry := {"nodes": [] as Array[Node], "far": null, "count": 0, "center": Vector3(c2.x, _zones.altitude_at(Vector3(c2.x, 0.0, c2.y)), c2.y)}
	var center: Vector3 = entry["center"]
	var nodes: Array[Node] = entry["nodes"]
	if not grass.is_empty():
		center.y = grass[0].origin.y
		entry["center"] = center
		var v := MeadowRules.tuft_variant(tile)
		var near := _instance(_near_tufts[v], grass, center)
		near.visibility_range_end = MeadowRules.NEAR
		var far := _instance(_far_tufts[v], grass, center)
		far.visibility_range_begin = MeadowRules.NEAR
		far.visibility_range_end = MeadowRules.END
		nodes.append(near)
		nodes.append(far)
		entry["far"] = far.multimesh
		entry["count"] = grass.size()
	if not blooms.is_empty():
		var inst := _instance(_flowers[MeadowRules.flower_kind(tile)], blooms, center)
		inst.visibility_range_end = MeadowRules.END
		nodes.append(inst)
	for n in nodes:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	_tiles[tile] = entry


func _build_big(tile: Vector2i) -> void:
	var space := get_world_3d().direct_space_state
	var placed: Array[Vector3] = []
	var groups: Array = [[], [], [], []]
	for c in MeadowRules.big_candidates(tile):
		var hp: Variant = _meadow_point(space, float(c["x"]), float(c["z"]), 0.9)
		if hp == null:
			continue
		var pos: Vector3 = hp
		var kind: int = c["kind"]
		var s: float = c["scale"]
		var radius := MeadowRules.BIG_RADIUS[kind] * s
		var free := true
		for b in placed:
			if Vector2(b.x - pos.x, b.y - pos.z).length() < b.z + radius:
				free = false
				break
		if not free:
			continue
		placed.append(Vector3(pos.x, pos.z, radius))
		(groups[kind] as Array).append(Transform3D(Basis(Vector3.UP, float(c["yaw"])).scaled(Vector3(s, s, s)), pos))
	var nodes: Array[Node] = []
	var center := Vector3((tile.x + 0.5) * MeadowRules.BIG_TILE, 0.0, (tile.y + 0.5) * MeadowRules.BIG_TILE)
	for kind in groups.size():
		var list: Array[Transform3D] = []
		list.assign(groups[kind])
		if list.is_empty():
			continue
		center.y = list[0].origin.y
		var inst := _instance(_big_meshes[kind], list, center)
		nodes.append(inst)
		if kind == BUSH_KIND:
			# le foglie si vedono solo da vicino, poi basta la sagoma
			inst.visibility_range_end = BUSH_NEAR
			inst = _instance(_far_bush, list, center)
			inst.visibility_range_begin = BUSH_NEAR
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodes.append(inst)
		inst.visibility_range_end = big_view_distance
		inst.visibility_range_end_margin = 10.0
	for n in nodes:
		add_child(n)
	_big[tile] = nodes
	_blockers[tile] = placed


## C'è un sasso o un cespuglio del prato entro `margin` da qui?
func _blocked(pos: Vector3, margin: float) -> bool:
	var base := Vector2i(floori(pos.x / MeadowRules.BIG_TILE), floori(pos.z / MeadowRules.BIG_TILE))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var list: Array = _blockers.get(base + Vector2i(dx, dz), [])
			for b: Vector3 in list:
				if Vector2(b.x - pos.x, b.y - pos.z).length() < b.z + margin:
					return true
	return false


func _instance(mesh: Mesh, transforms: Array[Transform3D], center: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for j in transforms.size():
		mm.set_instance_transform(j, Transform3D(transforms[j].basis, transforms[j].origin - center))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.position = center
	return inst


# --- dove può crescere l'erba ------------------------------------------------

## Legge il terreno una volta: per ogni triangolo, dal colore della tavolozza, se è prato.
## Quello lontano è a quadrati di CELL metri; attorno al paese (nodi TerrenoVicino…, da
## tools/modelli/suolo.py) i triangoli sono piccoli e si tengono tutti.
func _index_terrain(scene: Node) -> void:
	for m in scene.find_children("Terreno", "MeshInstance3D", true, false):
		_index_far(m as MeshInstance3D)
		break
	for m in scene.find_children(NEAR_PREFIX + "*", "MeshInstance3D", true, false):
		_index_near(m as MeshInstance3D)


## La tavolozza del terreno, come immagine da leggere.
func _palette_of(mi: MeshInstance3D) -> Image:
	var img: Image = null
	var mat := mi.get_active_material(0)
	if mat is ShaderMaterial:
		var tex := (mat as ShaderMaterial).get_shader_parameter(&"pal") as Texture2D
		img = tex.get_image() if tex != null else null
	elif mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
		img = (mat as StandardMaterial3D).albedo_texture.get_image()
	if img != null and img.is_compressed():
		img.decompress()
	return img


## Il colore è prato? `by_uv` ricorda le caselle della tavolozza già guardate.
func _is_green(img: Image, uv: Vector2, by_uv: Dictionary) -> int:
	var w := img.get_width()
	var h := img.get_height()
	var px := Vector2i(clampi(int(uv.x * w), 0, w - 1), clampi(int(uv.y * h), 0, h - 1))
	if not by_uv.has(px):
		by_uv[px] = 1 if MeadowRules.is_meadow_color(img.get_pixelv(px)) else 0
	return by_uv[px]


func _index_near(mi: MeshInstance3D) -> void:
	var img := _palette_of(mi) if mi.mesh != null else null
	if img == null:
		return
	var arr := mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var xf := mi.global_transform
	var by_uv: Dictionary = {}
	for f in range(0, idx.size(), 3):
		var a := xf * vs[idx[f]]
		var b := xf * vs[idx[f + 1]]
		var c := xf * vs[idx[f + 2]]
		var first := _near_tris.size()
		_near_tris.append_array(PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)]))
		_near_green.append(_is_green(img, uvs[idx[f]], by_uv))
		for gx in range(floori(minf(a.x, minf(b.x, c.x)) / NEAR_CELL), floori(maxf(a.x, maxf(b.x, c.x)) / NEAR_CELL) + 1):
			for gz in range(floori(minf(a.z, minf(b.z, c.z)) / NEAR_CELL), floori(maxf(a.z, maxf(b.z, c.z)) / NEAR_CELL) + 1):
				var key := Vector2i(gx, gz)
				if not _near.has(key):
					_near[key] = []
				(_near[key] as Array).append(first)


func _index_far(mi: MeshInstance3D) -> void:
	var img := _palette_of(mi) if mi.mesh != null else null
	if img == null:
		return
	var arr := mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var xf := mi.global_transform
	_grid_n = ceili(_zones.size / CELL)
	_grid_origin = -_zones.size * 0.5
	_green.resize(_grid_n * _grid_n * 2)
	_green.fill(2)
	_tri_center.resize(_grid_n * _grid_n * 2)
	var by_uv: Dictionary = {}
	for f in floori(idx.size() / 3.0):
		var i0 := idx[f * 3]
		var c := xf * ((vs[i0] + vs[idx[f * 3 + 1]] + vs[idx[f * 3 + 2]]) / 3.0)
		var gx := floori((c.x - _grid_origin) / CELL)
		var gz := floori((c.z - _grid_origin) / CELL)
		if gx < 0 or gz < 0 or gx >= _grid_n or gz >= _grid_n:
			continue
		var slot := (gz * _grid_n + gx) * 2
		if _green[slot] != 2:
			slot += 1
		_green[slot] = _is_green(img, uvs[i0], by_uv)
		_tri_center[slot] = Vector2(c.x, c.z)


## I prati piani fatti a parte dal terreno (gruppo LAWN_GROUP: attorno alla fossa dell'arena).
func _index_lawns() -> void:
	for n in get_tree().get_nodes_in_group(LAWN_GROUP):
		var mi := n as MeshInstance3D
		if mi != null and mi.mesh != null:
			_lawns.append([mi.global_transform.affine_inverse(), mi.mesh.get_aabb()])


func _on_lawn(x: float, z: float) -> bool:
	for l: Array in _lawns:
		var p := (l[0] as Transform3D) * Vector3(x, 0.0, z)
		var b: AABB = l[1]
		if p.x >= b.position.x and p.x <= b.end.x and p.z >= b.position.z and p.z <= b.end.z:
			return true
	return false


func _meadow_at(x: float, z: float) -> bool:
	if _on_lawn(x, z):
		return true
	var p := Vector2(x, z)
	for first: int in _near.get(Vector2i(floori(x / NEAR_CELL), floori(z / NEAR_CELL)), []):
		if Geometry2D.point_is_inside_triangle(p, _near_tris[first], _near_tris[first + 1], _near_tris[first + 2]):
			return _near_green[floori(first / 3.0)] == 1
	var gx := floori((x - _grid_origin) / CELL)
	var gz := floori((z - _grid_origin) / CELL)
	if gx < 0 or gz < 0 or gx >= _grid_n or gz >= _grid_n:
		return false
	var slot := (gz * _grid_n + gx) * 2
	if _green[slot + 1] != 2 and _tri_center[slot + 1].distance_squared_to(p) < _tri_center[slot].distance_squared_to(p):
		slot += 1
	return _green[slot] == 1


## Segna le cose basse appoggiate a terra (pietre, lastre, gradini, balle, vasi): niente erba
## sopra. Ai muri e ai mobili con una collisione pensano i raggi.
func _index_low_things(scene: Node) -> void:
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var skip := false
		var p: Node = mi
		while p != null and p != scene:
			if p is CharacterBody3D or p is RigidBody3D or p is Camera3D or p == self or p.name in [&"Pineta", &"Sottobosco", &"Montagne"]:
				skip = true
				break
			p = p.get_parent()
		if skip:
			continue
		var box := mi.mesh.get_aabb()
		var g := mi.global_transform * box
		if g.size.x > 9.0 or g.size.z > 9.0 or g.size.y > 2.6:
			continue
		var e := [mi.global_transform.affine_inverse(), box, g.position.y, g.end.y, mi.global_transform.basis.get_scale()]
		for x in range(floori((g.position.x - 0.5) / CELL), floori((g.end.x + 0.5) / CELL) + 1):
			for z in range(floori((g.position.z - 0.5) / CELL), floori((g.end.z + 0.5) / CELL) + 1):
				var key := Vector2i(x, z)
				if not _low.has(key):
					_low[key] = []
				(_low[key] as Array).append(e)


func _thing_at(pos: Vector3, margin: float) -> bool:
	var list: Array = _low.get(Vector2i(floori(pos.x / CELL), floori(pos.z / CELL)), [])
	for e: Array in list:
		if float(e[2]) > pos.y + 1.2 or float(e[3]) < pos.y - 0.05:
			continue
		var l: Vector3 = (e[0] as Transform3D) * pos
		var b: AABB = e[1]
		var sc: Vector3 = e[4]
		var mx := margin / maxf(absf(sc.x), 0.01)
		var mz := margin / maxf(absf(sc.z), 0.01)
		if l.x > b.position.x - mx and l.x < b.end.x + mx and l.z > b.position.z - mz and l.z < b.end.z + mz:
			return true
	return false


## Raggio verso il basso che salta chi si muove (persone, bestie, oggetti sciolti, i tronchi del
## bosco) e, con `through_all`, tutto quello che non è terreno (tetti, rami). Torna il colpo
## sul terreno, o {} se sotto c'è una strada o un'altra cosa.
func _down(space: PhysicsDirectSpaceState3D, from: Vector3, depth: float, through_all: bool) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * depth)
	for i in 10:
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return {}
		var col := hit["collider"] as Node
		var path := String(col.get_path())
		if path.contains("Strade") or path.contains("Greto"):
			return {}
		if path.contains("Terreno"):
			return hit
		if col.is_in_group(LAWN_GROUP):
			# lo stesso corpo fa anche il fondo della fossa e la rampa: lì niente erba
			var at: Vector3 = hit["position"]
			return hit if _on_lawn(at.x, at.z) else {}
		if not through_all and not (col is CharacterBody3D or col is RigidBody3D or col.name == &"Tronchi"):
			return {}
		q.exclude = q.exclude + [hit["rid"]]
	return {}


## Punto del prato sotto (x, z), oppure null se lì l'erba non ci va.
func _meadow_point(space: PhysicsDirectSpaceState3D, x: float, z: float, margin: float) -> Variant:
	if Vector2(x - core_center.x, z - core_center.z).length() < core_radius:
		return null
	if not _meadow_at(x, z):
		return null
	for o: Vector2 in [Vector2(margin, 0), Vector2(-margin, 0), Vector2(0, margin), Vector2(0, -margin)]:
		if not _meadow_at(x + o.x, z + o.y):
			return null
	# il terreno sotto, anche se sopra c'è una gronda o una chioma
	var top := _zones.altitude_at(Vector3(x, 0.0, z)) + 40.0
	var hit := _down(space, Vector3(x, top, z), 80.0, true)
	if hit.is_empty():
		return null
	if (hit["normal"] as Vector3).y < 0.8:
		return null
	var pos: Vector3 = hit["position"]
	# qui e tutt'attorno, da un metro in su, deve esserci terreno libero: niente erba dentro
	# le case, sotto i mobili o a filo di strade e muri
	for o: Vector2 in [Vector2.ZERO, Vector2(margin, margin), Vector2(-margin, margin), Vector2(margin, -margin), Vector2(-margin, -margin)]:
		if _down(space, Vector3(x + o.x, pos.y + 1.2, z + o.y), 2.0, false).is_empty():
			return null
	if _thing_at(pos, margin):
		return null
	return pos
