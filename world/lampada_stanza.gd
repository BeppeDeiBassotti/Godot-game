class_name RoomLamp
extends StaticBody3D
## La lampada di una stanza: paralume di smalto appeso al soffitto con la lampadina, o (nei
## bagni) solo la luce della lampada a muro che sta già nel modello. Accesa o spenta lo dice
## WorldState.lights; con E la si accende o spegne. La crea world/luci_stanze.gd.

const LIGHT_COLOR := Color(1.0, 0.87, 0.69)
const SHADE_COLOR := Color(0.16, 0.3, 0.25)
const CORD_COLOR := Color(0.12, 0.11, 0.1)
const SHADE_RADIUS := 0.2
const SHADE_HEIGHT := 0.13

var room_id: StringName
var light: OmniLight3D
var _bulb: MeshInstance3D

static var _shade_mesh: ArrayMesh
static var _bulb_mesh: ArrayMesh
static var _shade_material: StandardMaterial3D
static var _cord_material: StandardMaterial3D
static var _bulb_off: StandardMaterial3D
static var _bulb_on: StandardMaterial3D


## `reach`: fin dove arriva la luce. `cord`: quanto è lungo il filo (0 = lampada a muro).
static func make(room: StringName, reach: float, energy: float, cord: float) -> RoomLamp:
	var lamp := RoomLamp.new()
	lamp.room_id = room
	lamp.collision_layer = Pickup.ITEM_LAYER  # il mirino la vede, chi cammina no
	lamp.collision_mask = 0
	lamp.light = OmniLight3D.new()
	lamp.light.light_color = LIGHT_COLOR
	lamp.light.light_energy = energy
	lamp.light.omni_range = reach
	lamp.light.omni_attenuation = 0.9
	lamp.light.light_specular = 0.2
	lamp.light.shadow_bias = 0.04
	lamp.light.shadow_normal_bias = 1.0
	lamp.light.position = Vector3(0.0, -0.22, 0.0)
	lamp.light.visible = false
	lamp.add_child(lamp.light)
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.24
	shape.shape = ball
	lamp.add_child(shape)
	if cord > 0.0:
		lamp._build(cord)
	return lamp


func _build(cord: float) -> void:
	_prepare_meshes()
	# il paralume non fa ombra: disegnava un ottagono scuro sul soffitto
	_part(_shade_mesh, _shade_material, Vector3(0.0, SHADE_HEIGHT * 0.5, 0.0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bulb = _part(_bulb_mesh, _bulb_off, Vector3(0.0, -0.02, 0.0))
	_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var line := CylinderMesh.new()
	line.top_radius = 0.012
	line.bottom_radius = 0.012
	line.height = cord
	line.radial_segments = 5
	line.rings = 1
	var wire := _part(line, _cord_material, Vector3(0.0, SHADE_HEIGHT + cord * 0.5, 0.0))
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _part(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.visibility_range_end = 45.0
	add_child(part)
	return part


## `near`: la lampada è tra le più vicine a chi guarda, quindi fa le ombre (così non passa i
## muri); le altre si vedono solo dalle finestre.
func show_state(on: bool, near: bool) -> void:
	light.visible = on
	light.shadow_enabled = near
	if _bulb != null:
		_bulb.material_override = _bulb_on if on else _bulb_off


func interaction_hint() -> String:
	return "E: spegni la luce" if WorldState.lights.is_lit(room_id) else "E: accendi la luce"


func interact(_by: Node) -> void:
	WorldState.lights.toggle(room_id, GameClock.time.total_hours)


static func _prepare_meshes() -> void:
	if _shade_mesh != null:
		return
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = SHADE_RADIUS
	cone.height = SHADE_HEIGHT
	cone.radial_segments = 10
	cone.rings = 1
	_shade_mesh = _faceted(cone)
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	ball.radial_segments = 8
	ball.rings = 4
	_bulb_mesh = _faceted(ball)
	_shade_material = _plain(SHADE_COLOR)
	_cord_material = _plain(CORD_COLOR)
	_bulb_off = _plain(Color(0.8, 0.78, 0.7))
	_bulb_on = _plain(Color(1.0, 0.88, 0.62))
	_bulb_on.emission_enabled = true
	_bulb_on.emission = Color(1.0, 0.8, 0.5)
	_bulb_on.emission_energy_multiplier = 3.0


static func _plain(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


## La stessa forma a facce piatte, come tutti i modelli del gioco.
static func _faceted(source: Mesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.create_from(source, 0)
	st.deindex()
	var flat := SurfaceTool.new()
	flat.begin(Mesh.PRIMITIVE_TRIANGLES)
	flat.set_smooth_group(-1)
	for v: Vector3 in st.commit_to_arrays()[Mesh.ARRAY_VERTEX]:
		flat.add_vertex(v)
	flat.generate_normals()
	return flat.commit()
