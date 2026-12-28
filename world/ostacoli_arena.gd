class_name ArenaObstacles
extends RefCounted
## Gli ostacoli nella fossa dell'arena (world/arena_zombie.gd): il masso al centro, i
## pilastri di pietra, le palizzate alte e le barricate basse di tronchi. Ci si ripara
## dietro e si spara da sopra le barricate. Costruisce anche la navmesh della fossa, su una
## mappa sua (quella del paese non cambia): gli zombie ci girano attorno (Zombie.nav_map).
##
## Per spostarne uno si cambia la sua riga qui sotto: posizioni (x, z) dal centro della
## fossa, giro in gradi. Regole: libere le tane (almeno 3 m davanti), la rampa e la leva; o
## troppo alto per salirci saltando (da 1,6 m) o stretto (meno di un metro), così chi ci sta
## sopra non è mai fuori dalla portata di un morso; lontano dai muri, o da lì si esce.

const PILLARS := [Vector2(-4.8, 4.2), Vector2(5.4, 3.0), Vector2(-5.6, -5.2), Vector2(4.6, -6.0)]
## Palizzate alte: [posto, giro].
const PALISADES := [[Vector2(-8.6, -0.4), 78.0], [Vector2(9.0, -0.8), 102.0]]
## Barricate basse: [posto, giro].
const BARRICADES := [[Vector2(-8.0, 7.6), 38.0], [Vector2(8.6, 7.0), -42.0], [Vector2(0.0, 5.4), 4.0], [Vector2(-0.6, -7.2), -7.0]]

const PILLAR_SIZE := Vector3(1.3, 2.7, 1.3)
const PALISADE_LENGTH := 3.6
const PALISADE_HEIGHT := 2.2
const LOG_RADIUS := 0.2
const BARRICADE_LENGTH := 3.4
const BARRICADE_HEIGHT := 0.95
const BARRICADE_THICK := 0.6
## Il masso: giro e grandezza della forma, poi stirata in alto perché non ci si salga.
const ROCK_SIZE := 1.7
const ROCK_STRETCH := Vector3(1.0, 1.9, 1.0)

const STONE := Color(0.5, 0.49, 0.47)
const WOOD := Color(0.42, 0.29, 0.17)

const NAV_CELL := 0.2
const NAV_RADIUS := 0.4

var _arena: Node3D
var _body: StaticBody3D
var _floor := 0.0
var _rng := RandomNumberGenerator.new()
var _map := RID()
var _region := RID()


## Mette gli ostacoli in `arena`; le collisioni vanno in `body`, il fondo è a `floor_y`.
func build(arena: Node3D, body: StaticBody3D, floor_y: float) -> void:
	_arena = arena
	_body = body
	_floor = floor_y
	_rng.seed = 73
	_rock()
	for p: Vector2 in PILLARS:
		_pillar(p)
	for e: Array in PALISADES:
		_palisade(e[0], deg_to_rad(e[1]))
	for e: Array in BARRICADES:
		_barricade(e[0], deg_to_rad(e[1]))


## La navmesh della fossa e della rampa, dalle collisioni di `body`. Va chiamata quando
## l'arena è già al suo posto nel mondo.
func bake(area: AABB) -> RID:
	var source := NavigationMeshSourceGeometryData3D.new()
	for c: Node in _body.get_children():
		var shape := c as CollisionShape3D
		if shape != null:
			source.add_faces(_faces(shape.shape), shape.transform)
	var nav := NavigationMesh.new()
	nav.cell_size = NAV_CELL
	nav.cell_height = NAV_CELL
	nav.agent_radius = NAV_RADIUS
	nav.agent_height = 1.8
	nav.agent_max_climb = NAV_CELL
	nav.filter_baking_aabb = area
	NavigationServer3D.bake_from_source_geometry_data(nav, source)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, NAV_CELL)
	NavigationServer3D.map_set_cell_height(_map, NAV_CELL)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_transform(_region, _arena.global_transform)
	NavigationServer3D.region_set_navigation_mesh(_region, nav)
	NavigationServer3D.region_set_map(_region, _map)
	return _map


func free_map() -> void:
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_region = RID()
	_map = RID()


static func _faces(shape: Shape3D) -> PackedVector3Array:
	var box := shape as BoxShape3D
	if box != null:
		var mesh := BoxMesh.new()
		mesh.size = box.size
		return mesh.get_faces()
	return _hull_faces(shape as ConvexPolygonShape3D)


## Le facce di una forma convessa: basta il suo ingombro in pianta (un prisma attorno).
static func _hull_faces(hull: ConvexPolygonShape3D) -> PackedVector3Array:
	var flat: PackedVector2Array = []
	var top := -INF
	for p: Vector3 in hull.points:
		flat.append(Vector2(p.x, p.z))
		top = maxf(top, p.y)
	var ring := Geometry2D.convex_hull(flat)
	var faces: PackedVector3Array = []
	for i in ring.size() - 1:
		var a := Vector3(ring[i].x, -0.5, ring[i].y)
		var b := Vector3(ring[i + 1].x, -0.5, ring[i + 1].y)
		var up := Vector3.UP * (top + 0.5)
		faces.append_array([a, b, b + up, a, b + up, a + up])
	return faces


# --- le forme ----------------------------------------------------------------

func _rock() -> void:
	var base := NatureShapes.rock(412, ROCK_SIZE, false)
	var points: PackedVector3Array = []
	for v: Vector3 in base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		points.append(v * ROCK_STRETCH)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var at := Vector3(0.0, _floor, -0.6)
	_collide(hull, at, 0.0)
	var m := _show(base, at, 0.0, null)
	m.scale = ROCK_STRETCH


## Un pilastro: conci di pietra impilati, ognuno un filo girato.
func _pillar(p: Vector2) -> void:
	var courses := 5
	var h := PILLAR_SIZE.y / courses
	for i in courses:
		var mesh := BoxMesh.new()
		var shrink := _rng.randf_range(0.0, 0.14)
		mesh.size = Vector3(PILLAR_SIZE.x - shrink, h, PILLAR_SIZE.z - shrink)
		_show(mesh, Vector3(p.x, _floor + h * (i + 0.5), p.y), _rng.randf_range(-0.09, 0.09), _paint(STONE))
	var box := BoxShape3D.new()
	box.size = PILLAR_SIZE
	_collide(box, Vector3(p.x, _floor + PILLAR_SIZE.y / 2.0, p.y), 0.0)


## Una palizzata: tronchi piantati in fila, con la cima piatta.
func _palisade(p: Vector2, yaw: float) -> void:
	var n := roundi(PALISADE_LENGTH / (LOG_RADIUS * 2.0))
	var along := Vector3(cos(yaw), 0.0, -sin(yaw))
	for i in n:
		var h := PALISADE_HEIGHT + _rng.randf_range(0.0, 0.25)
		var off := along * ((i + 0.5) * LOG_RADIUS * 2.0 - PALISADE_LENGTH / 2.0)
		_show(log_mesh(h), Vector3(p.x, _floor + h / 2.0, p.y) + off, _rng.randf() * TAU, _paint(WOOD))
	var box := BoxShape3D.new()
	box.size = Vector3(PALISADE_LENGTH, PALISADE_HEIGHT, LOG_RADIUS * 2.0)
	_collide(box, Vector3(p.x, _floor + PALISADE_HEIGHT / 2.0, p.y), yaw)


## Una barricata: tre tronchi sdraiati uno sull'altro tra quattro paletti. Ci si spara sopra.
func _barricade(p: Vector2, yaw: float) -> void:
	var r := BARRICADE_HEIGHT / 6.0
	var at := Vector3(p.x, _floor, p.y)
	for i in 3:
		var m := _show(log_mesh(BARRICADE_LENGTH + _rng.randf_range(-0.15, 0.15), r * 1.04), at + Vector3.UP * r * (2 * i + 1), 0.0, _paint(WOOD))
		m.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, _rng.randf() * TAU)
	var turn := Basis(Vector3.UP, yaw)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var off := turn * Vector3(sx * BARRICADE_LENGTH * 0.36, 0.0, sz * (r + 0.07))
			_show(log_mesh(BARRICADE_HEIGHT, 0.08), at + off + Vector3.UP * BARRICADE_HEIGHT / 2.0, yaw, _paint(WOOD.darkened(0.2)))
	var box := BoxShape3D.new()
	box.size = Vector3(BARRICADE_LENGTH, BARRICADE_HEIGHT, BARRICADE_THICK)
	_collide(box, at + Vector3.UP * BARRICADE_HEIGHT / 2.0, yaw)


## Un tronco sfaccettato (anche per il cancello, ArenaGate).
static func log_mesh(length: float, radius := LOG_RADIUS) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.94
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 7
	mesh.rings = 0
	return mesh


## Una tinta un filo diversa per ogni pezzo: si leggono i tronchi e i conci.
func _paint(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color.lightened(_rng.randf_range(0.0, 0.14))
	mat.roughness = 0.95
	return mat


func _show(mesh: Mesh, at: Vector3, yaw: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation.y = yaw
	_arena.add_child(m)
	return m


func _collide(shape: Shape3D, at: Vector3, yaw: float) -> void:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.position = at
	c.rotation.y = yaw
	c.add_to_group(&"ostacolo_arena")
	_body.add_child(c)
