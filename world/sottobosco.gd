class_name Sottobosco
extends Node3D
## Arbusti del sottobosco (noccioli, rovi, felci, ginepri, rododendri, sambuchi, ciuffi d'erba).
## Le posizioni sono in `data/terreno/valle.json` (chiave "shrubs", scritte da tools/modelli/valle.py):
## [x, y, z, indice in shrub_scenes, scala, rotazione].
## Ogni arbusto si appoggia sul terreno vero con un raggio verso il basso (la quota del JSON
## è quella del terreno ideale, i triangoli possono stare un po' sopra o sotto).
## Solo decorazione: niente collisioni (ci si cammina attraverso) e fuori da Navigazione, così
## non cambiano la navmesh. Per non disegnarli tutti, il terreno è diviso in quadrati di
## TILE metri, uno per tipo di arbusto, che spariscono oltre `view_distance`.

## Modelli degli arbusti, nello stesso ordine di "shrub_kinds" nel JSON.
@export var shrub_scenes: Array[PackedScene] = []
@export_file("*.json") var layout_json := "res://data/terreno/valle.json"
## Oltre questa distanza (metri) un quadrato di arbusti non si disegna più.
@export var view_distance := 160.0
## Ciuffi d'erba e felci (i più piccoli) spariscono prima.
@export var small_view_distance := 70.0
## Fino a questa distanza (dal centro del quadrato) si vede la forma rifinita, poi quella leggera.
## Dev'essere più della mezza diagonale del quadrato (23 m), se no si vede leggera anche da vicino.
@export var near_distance := 42.0
@export var small_near_distance := 34.0

const TILE := 32.0
## Indici dei modelli piccoli (felce, ciuffo): spariscono prima e non fanno ombra.
const SMALL := [2, 6]


## Il raggio accetta solo un punto entro questa distanza dalla quota del JSON: così non
## si appoggia sulla cima di un tronco o su un tetto.
const SNAP := 5.0
## Nome del corpo con i tronchi degli alberi (world/pineta.gd): il raggio lo attraversa.
const TRUNKS := "Tronchi"


func _ready() -> void:
	# il terreno deve essere già nel mondo fisico prima di lanciare i raggi
	await get_tree().physics_frame
	await get_tree().physics_frame
	build()


func build() -> void:
	for child in get_children():
		child.queue_free()
	if shrub_scenes.is_empty():
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_json))
	if not data is Dictionary:
		push_error("Sottobosco: non riesco a leggere %s" % layout_json)
		return
	# le forme vengono da NatureShapes; i glb danno il nome della specie e l'altezza
	var meshes: Array[Mesh] = []
	var far_meshes: Array[Mesh] = []
	for scene in shrub_scenes:
		var species := scene.resource_path.get_file().get_basename()
		var size := maxf(_first_mesh(scene.instantiate()).get_aabb().size.y, 0.4)
		meshes.append(NatureShapes.shrub(species, size))
		far_meshes.append(NatureShapes.shrub(species, size, true))
	# (indice del modello, quadrato) -> trasformazioni
	var groups: Dictionary = {}
	for s: Array in data.get("shrubs", []):
		var kind := int(s[3])
		if kind < 0 or kind >= meshes.size():
			continue
		var pos := _ground(Vector3(s[0], s[1], s[2]))
		var sc := float(s[4])
		var key := Vector3i(kind, floori(pos.x / TILE), floori(pos.z / TILE))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(Transform3D(Basis(Vector3.UP, float(s[5])).scaled(Vector3(sc, sc, sc)), pos))
	for key: Vector3i in groups:
		_add_tile(meshes[key.x], far_meshes[key.x], key, groups[key])


## Un quadrato di arbusti: la forma rifinita fino a `near_distance`, poi quella leggera
## (stesse posizioni, senza ombra) fino alla distanza di vista.
func _add_tile(mesh: Mesh, far_mesh: Mesh, key: Vector3i, transforms: Array) -> void:
	# il nodo sta al centro del quadrato: la distanza di vista si misura da lì
	var mean_y := 0.0
	for t: Transform3D in transforms:
		mean_y += t.origin.y / transforms.size()
	var center := Vector3((key.y + 0.5) * TILE, mean_y, (key.z + 0.5) * TILE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	var far_mm := MultiMesh.new()
	far_mm.transform_format = MultiMesh.TRANSFORM_3D
	far_mm.mesh = far_mesh
	far_mm.instance_count = transforms.size()
	for j in transforms.size():
		var t: Transform3D = transforms[j]
		var local := Transform3D(t.basis, t.origin - center)
		mm.set_instance_transform(j, local)
		far_mm.set_instance_transform(j, local)
	var small := key.x in SMALL
	# aggiungo mezza diagonale del quadrato
	var end := (small_view_distance if small else view_distance) + TILE * 0.71
	var split := small_near_distance if small else near_distance
	var inst := MultiMeshInstance3D.new()
	inst.position = center
	inst.name = "Arbusti_%d_%d_%d" % [key.x, key.y, key.z]
	inst.multimesh = mm
	inst.visibility_range_end = split
	if small:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	var far := MultiMeshInstance3D.new()
	far.position = center
	far.name = "ArbustiLontani_%d_%d_%d" % [key.x, key.y, key.z]
	far.multimesh = far_mm
	far.visibility_range_begin = split
	far.visibility_range_end = end
	far.visibility_range_end_margin = 10.0
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)


func _ground(pos: Vector3) -> Vector3:
	if not is_inside_tree():
		return pos
	var from := global_transform * (pos + Vector3.UP * SNAP)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * SNAP * 2.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	# i tronchi della pineta sono cilindri alti 4 m: un arbusto ai piedi di un albero
	# finirebbe appoggiato in cima al tronco, sospeso a mezz'aria. Li salto.
	while not hit.is_empty() and String((hit.collider as Node).name) == TRUNKS:
		query.exclude = query.exclude + [hit.rid]
		hit = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return pos
	# un filo sotto: la base del cespuglio non resta sospesa sul pendio
	return global_transform.affine_inverse() * (hit.position as Vector3) - Vector3(0, 0.08, 0)


func _first_mesh(node: Node) -> Mesh:
	var found: Mesh = null
	if node is MeshInstance3D:
		found = (node as MeshInstance3D).mesh
	else:
		for child in node.get_children():
			found = _first_mesh(child)
			if found:
				break
	if node.get_parent() == null:
		node.queue_free()
	return found
