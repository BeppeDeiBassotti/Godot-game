class_name RoomLampsView
extends Node3D
## Le lampade di tutte le stanze del paese (RoomMap) e i vetri che brillano da fuori, stanza
## per stanza. Accese e spente le decide WorldState.lights (RoomLights); qui si creano i corpi
## all'avvio e si sceglie quali fanno le ombre: solo le più vicine a chi guarda, perché ogni
## luce con le ombre costa. Di giorno, nell'edificio in cui si è, una luce tenue entra dalle
## finestre: senza, i muri sono tutti dello stesso grigio.
## Messo da tools/modelli/genera_paese.py.

## Le lampade a muro già disegnate nei bagni (nel mondo): lì non se ne appende un'altra.
@export var wall_lamps: Array[Vector3] = []

const CHECK_SECONDS := 0.25
## Quante lampade fanno le ombre, e fin dove.
const SHADOW_LAMPS := 2
const SHADOW_DISTANCE := 18.0
## Stando dentro un edificio la luce dei lampioni passerebbe i muri, e farle fare le ombre
## raddoppia il lavoro della scheda video (tutti gli alberi attorno): quelli che arrivano fin
## dentro la stanza smettono di illuminare finché non si esce. La lanterna resta accesa.
const STREET_REACH := 14.0
## Oltre questa distanza la luce dentro la stanza non si disegna: bastano i vetri.
const LIGHT_FADE_BEGIN := 45.0
## Altezza della lampadina da terra e distanza minima dal soffitto.
const LAMP_HEIGHT := 2.15
const MIN_CORD := 0.2
## Una lampada ogni tanti metri nelle stanze lunghe (osteria, chiesa, corridoi).
const LAMP_STEP := 6.5
const ENERGY := 1.5
const WALL_ENERGY := 0.8
const DAYLIGHT_ENERGY := 0.7
const DAYLIGHT_COLOR := Color(1.0, 0.96, 0.88)

var _lamps: Array[RoomLamp] = []
## stanza -> Array[MeshInstance3D] dei vetri che brillano.
var _panes: Dictionary = {}
## stanza -> [somma delle posizioni dei vetri, quanti] nel mondo.
var _windows: Dictionary = {}
## Le luci del giorno: poche, riusate per l'edificio in cui si è (liberare una luce appena
## spostata fa scrivere un errore al motore).
var _daylights: Array[OmniLight3D] = []
var _daylights_used := 0
var _daylight_building: StringName = &""
var _check := 0.0
var _ready_to_show := false
var _glow: ShaderMaterial


func _ready() -> void:
	_glow = ShaderMaterial.new()
	_glow.shader = preload("res://world/vetri_accesi.gdshader")
	# le stanze le registra la navigazione; i soffitti si cercano con la fisica già pronta
	await get_tree().physics_frame
	await get_tree().physics_frame
	for room: RoomInfo in WorldState.rooms.rooms.values():
		if not room.outdoor:
			_hang(room)
	_find_windows()
	_ready_to_show = true


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or not _ready_to_show:
		return
	_check = CHECK_SECONDS
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var here := WorldState.rooms.room_at(eye, 0.0)
	var lit: Array[RoomLamp] = []
	for lamp in _lamps:
		if WorldState.lights.is_lit(lamp.room_id):
			lit.append(lamp)
		else:
			lamp.show_state(false, false)
	lit.sort_custom(func(a: RoomLamp, b: RoomLamp) -> bool:
		return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	for i in lit.size():
		lit[i].show_state(true, i < SHADOW_LAMPS and lit[i].global_position.distance_to(eye) < SHADOW_DISTANCE)
	for room_id: StringName in _panes:
		var on := WorldState.lights.is_lit(room_id)
		for pane: MeshInstance3D in _panes[room_id]:
			pane.visible = on
	_update_daylight(here)
	_update_street(eye, here != null)
	# il rimbalzo della lampada su muri e pavimento, per chi è nella stanza accesa
	get_tree().set_group(&"sole", &"lamp_glow", 1.0 if here != null and WorldState.lights.is_lit(here.id) else 0.0)


func _update_street(eye: Vector3, indoors: bool) -> void:
	for street: OmniLight3D in get_tree().get_nodes_in_group(&"lampioni"):
		var close := indoors and street.global_position.distance_to(eye) < STREET_REACH
		street.light_cull_mask = 0 if close else 0xFFFFF


func _frame_of(room: RoomInfo) -> Transform3D:
	return (WorldState.rooms.frames.get(room.building, Transform3D.IDENTITY) as Transform3D).affine_inverse()


func _hang(room: RoomInfo) -> void:
	var frame := _frame_of(room)
	for at in wall_lamps:
		if room.has_local_point(frame.affine_inverse() * at):
			_add_lamp(RoomLamp.make(room.id, 4.0, WALL_ENERGY, 0.0), at)
			return
	var size := room.box.size
	var along_x := size.x >= size.z
	var length := maxf(size.x, size.z)
	var count := maxi(1, ceili(length / LAMP_STEP - 0.25))
	var part := length / count
	var reach := clampf(Vector2(part, minf(size.x, size.z)).length() * 0.5 + 2.4, 3.5, 7.5)
	for i in count:
		var local := room.box.get_center()
		local.y = room.box.position.y
		var shift := -length * 0.5 + part * (i + 0.5)
		if along_x:
			local.x += shift
		else:
			local.z += shift
		var floor_at := frame * local
		var ceiling := _ceiling_above(floor_at, minf(size.y, 3.0))
		var height := minf(LAMP_HEIGHT, ceiling - MIN_CORD - RoomLamp.SHADE_HEIGHT)
		# in uno sgabuzzino la luce è più debole: è a un palmo dai muri
		var energy := ENERGY * clampf(reach / 5.5, 0.55, 1.15)
		_add_lamp(RoomLamp.make(room.id, reach, energy, ceiling - height - RoomLamp.SHADE_HEIGHT), floor_at + Vector3.UP * height)


func _add_lamp(lamp: RoomLamp, at: Vector3) -> void:
	lamp.name = "Lampada_%s_%d" % [lamp.room_id, _lamps.size()]
	lamp.light.distance_fade_enabled = true
	lamp.light.distance_fade_begin = LIGHT_FADE_BEGIN
	lamp.light.distance_fade_length = 10.0
	add_child(lamp)
	lamp.global_position = at
	_lamps.append(lamp)


## Quanto è alto il soffitto sopra `floor_at`; `fallback` se il raggio non trova niente.
func _ceiling_above(floor_at: Vector3, fallback: float) -> float:
	var from := floor_at + Vector3.UP * 1.9
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 6.0, 1)
	query.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y - floor_at.y if not hit.is_empty() else fallback


## I vetri fissi (nodo "Vetri" di ogni edificio) e le finestre che si aprono, divisi tra le
## stanze: di ogni lastra conta solo la faccia che guarda fuori.
func _find_windows() -> void:
	var village := get_parent()
	for building: StringName in WorldState.rooms.by_building:
		var house := village.get_node_or_null(NodePath("Navigazione/Case/%s" % building))
		if house == null:
			continue
		# "Vetri", e nella casa della zia quelli che si montano con i lavori: il riquadro acceso
		# è figlio del vetro, quindi finché il vetro non c'è non si vede
		for glass: MeshInstance3D in house.find_children("*Vetri", "MeshInstance3D", true, false):
			_split(glass, building, false)
	for leaf: Node in village.find_children("*", "", true, false):
		if leaf is HouseWindow:
			for mesh: MeshInstance3D in leaf.find_children("*", "MeshInstance3D", true, false):
				_split(mesh, String((leaf as Node).name).trim_prefix("finestra_"), true)


func _split(source: MeshInstance3D, building: StringName, only_glass: bool) -> void:
	if not WorldState.rooms.by_building.has(building):
		return
	var into_house: Transform3D = (WorldState.rooms.frames[building] as Transform3D) * source.global_transform
	var faces: Dictionary = {}  # stanza -> SurfaceTool
	for s in source.mesh.get_surface_count():
		if only_glass and not _is_glass(source.mesh.surface_get_material(s)):
			continue
		var tool := SurfaceTool.new()
		tool.create_from(source.mesh, s)
		tool.deindex()
		var arrays := tool.commit_to_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in range(0, points.size() - 2, 3):
			var middle := into_house * ((points[i] + points[i + 1] + points[i + 2]) / 3.0)
			var room := _nearest_room(building, middle)
			if room == null:
				continue
			var normal := (into_house.basis * normals[i]).normalized()
			# le lastre sono sottili: i bordi guardano di lato, la faccia di dentro la stanza
			var toward := _closest(room.box, middle) - middle
			toward.y = 0.0
			if toward.length() < 0.001 or normal.dot(toward.normalized()) > -0.7:
				continue
			if not faces.has(room.id):
				faces[room.id] = SurfaceTool.new()
				(faces[room.id] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			for k in 3:
				(faces[room.id] as SurfaceTool).add_vertex(points[i + k] + normals[i] * 0.006)
			var sum: Array = _windows.get(room.id, [Vector3.ZERO, 0])
			_windows[room.id] = [sum[0] + source.global_transform * ((points[i] + points[i + 1] + points[i + 2]) / 3.0), int(sum[1]) + 1]
	for room_id: StringName in faces:
		var pane := MeshInstance3D.new()
		pane.name = "Acceso_%s" % room_id
		pane.mesh = (faces[room_id] as SurfaceTool).commit()
		pane.material_override = _glow
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.visible = false
		source.add_child(pane)
		if not _panes.has(room_id):
			_panes[room_id] = []
		(_panes[room_id] as Array).append(pane)


static func _is_glass(material: Material) -> bool:
	var m := material as BaseMaterial3D
	return m != null and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


func _nearest_room(building: StringName, point: Vector3) -> RoomInfo:
	var best: RoomInfo = null
	var best_distance := 1.2
	for room in WorldState.rooms.rooms_of(building):
		if room.outdoor:
			continue
		var distance := _closest(room.box, point).distance_to(point)
		if distance < best_distance:
			best_distance = distance
			best = room
	return best


static func _closest(box: AABB, point: Vector3) -> Vector3:
	return point.clamp(box.position, box.end)


## La luce del giorno che entra: una per stanza con finestre, solo dove si trova chi guarda.
func _update_daylight(here: RoomInfo) -> void:
	var building := here.building if here != null else &""
	if building != _daylight_building:
		_daylight_building = building
		_daylights_used = 0
		if building != &"":
			for room in WorldState.rooms.rooms_of(building):
				if _windows.has(room.id):
					_place_daylight(room)
	var energy := DAYLIGHT_ENERGY * smoothstep(0.1, 1.0, PerceptionRules.daylight(GameClock.time.hour()))
	for i in _daylights.size():
		_daylights[i].light_energy = energy
		_daylights[i].visible = i < _daylights_used and energy > 0.01


func _place_daylight(room: RoomInfo) -> void:
	var frame := _frame_of(room)
	var center := frame * room.box.get_center()
	center.y = (frame * room.box.position).y + 1.7
	var sum: Array = _windows[room.id]
	var window: Vector3 = (sum[0] as Vector3) / float(sum[1])
	if _daylights_used == _daylights.size():
		var added := OmniLight3D.new()
		added.light_color = DAYLIGHT_COLOR
		added.light_specular = 0.0
		added.omni_attenuation = 0.7
		add_child(added)
		_daylights.append(added)
	var light := _daylights[_daylights_used]
	_daylights_used += 1
	light.omni_range = Vector2(room.box.size.x, room.box.size.z).length() * 0.75 + 1.0
	light.global_position = center.lerp(Vector3(window.x, center.y, window.z), 0.45)
