extends Node3D
## Sparge tanti alberi attorno al paese, in modo deterministico (stesso seme = stesso bosco).
## Ogni albero viene appoggiato sul terreno con un raggio verso il basso: niente alberi
## sulle strade (corpi con "Strade" nel nome), sui pendii troppo ripidi o sopra il limite del bosco.
## Usa una MultiMesh per ogni tipo di albero (veloce da disegnare) e un solo
## StaticBody3D con un cilindro per tronco, così non si attraversano.

## Modelli degli alberi (glb generati da tools/modelli/genera_paesaggio.py).
@export var tree_scenes: Array[PackedScene] = []
## Peso di ciascun modello nella scelta casuale (stessa lunghezza di tree_scenes).
@export var weights: PackedFloat32Array = PackedFloat32Array()
@export var count := 600
## Gli alberi stanno in un anello tra questi due raggi (metri dal centro del nodo).
@export var inner_radius := 30.0
@export var outer_radius := 150.0
## Zone da lasciare libere: Vector3(x, z, raggio) in coordinate locali.
@export var clearings: Array[Vector3] = []
@export var min_scale := 0.7
@export var max_scale := 1.4
@export var random_seed := 1974
## Sopra questa quota non crescono alberi (metri).
@export var tree_line := 190.0
## Pendenza massima su cui crescono alberi (gradi).
@export var max_slope_deg := 38.0
## Distanza minima dalle strade (metri).
@export var road_margin := 5.0
## Se impostato, gli alberi non sono casuali: si leggono dal JSON di tools/modelli/valle.py
## (chiave "trees": [x, y, z, indice in tree_scenes, scala, rotazione]). Così la simulazione
## (TerrainZones) sa esattamente dove sono gli alberi.
@export_file("*.json") var layout_json := ""


func _ready() -> void:
	# il terreno deve essere già nel mondo fisico prima di lanciare i raggi
	await get_tree().physics_frame
	await get_tree().physics_frame
	build()


func build() -> void:
	for child in get_children():
		child.queue_free()
	if tree_scenes.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var meshes: Array[Mesh] = []
	for scene in tree_scenes:
		meshes.append(_first_mesh(scene.instantiate()))
	var transforms: Array = []
	for i in meshes.size():
		transforms.append([])
	var body := StaticBody3D.new()
	body.name = "Tronchi"
	add_child(body)
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.3
	trunk.height = 4.0
	if layout_json != "":
		_build_from_layout(body, trunk, transforms)
		_make_multimeshes(meshes, transforms)
		return
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 20:
		attempts += 1
		# più alberi verso l'esterno: distribuzione uniforme sull'area dell'anello
		var r := sqrt(rng.randf_range(inner_radius * inner_radius, outer_radius * outer_radius))
		var a := rng.randf() * TAU
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if _in_clearing(pos):
			continue
		var ground: Variant = _ground(pos)
		if ground == null:
			continue
		pos = ground
		var kind := _pick(rng)
		var s := rng.randf_range(min_scale, max_scale)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s))
		transforms[kind].append(Transform3D(basis, pos))
		var shape := CollisionShape3D.new()
		shape.shape = trunk
		shape.position = pos + Vector3(0, 2.0, 0)
		body.add_child(shape)
		placed += 1
	_make_multimeshes(meshes, transforms)


func _build_from_layout(body: StaticBody3D, trunk: Shape3D, transforms: Array) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_json))
	if not data is Dictionary:
		push_error("Pineta: non riesco a leggere %s" % layout_json)
		return
	for t: Array in data.get("trees", []):
		var kind := int(t[3])
		if kind < 0 or kind >= transforms.size():
			continue
		var pos := Vector3(t[0], t[1], t[2])
		var s := float(t[4])
		var basis := Basis(Vector3.UP, float(t[5])).scaled(Vector3(s, s, s))
		transforms[kind].append(Transform3D(basis, pos))
		var shape := CollisionShape3D.new()
		shape.shape = trunk
		shape.position = pos + Vector3(0, 2.0, 0)
		body.add_child(shape)


func _make_multimeshes(meshes: Array[Mesh], transforms: Array) -> void:
	for i in meshes.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[i]
		mm.instance_count = transforms[i].size()
		for j in transforms[i].size():
			mm.set_instance_transform(j, transforms[i][j])
		var inst := MultiMeshInstance3D.new()
		inst.name = "Alberi%d" % i
		inst.multimesh = mm
		add_child(inst)


## Punto del terreno sotto pos, o null se lì non va un albero.
func _ground(pos: Vector3) -> Variant:
	var origin := global_transform * Vector3(pos.x, 2000.0, pos.z)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 4000.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector3(pos.x, 0.0, pos.z)
	if String(hit.collider.name).contains("Strade"):
		return null
	# niente alberi a bordo strada: controllo anche quattro punti attorno
	for offset in [Vector3(road_margin, 0, 0), Vector3(-road_margin, 0, 0), Vector3(0, 0, road_margin), Vector3(0, 0, -road_margin)]:
		var q := PhysicsRayQueryParameters3D.create(origin + offset, origin + offset + Vector3.DOWN * 4000.0)
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty() and String(h.collider.name).contains("Strade"):
			return null
	if hit.normal.angle_to(Vector3.UP) > deg_to_rad(max_slope_deg):
		return null
	var local: Vector3 = global_transform.affine_inverse() * hit.position
	if local.y > tree_line:
		return null
	return local - Vector3(0, 0.3, 0)


func _in_clearing(pos: Vector3) -> bool:
	for c in clearings:
		if Vector2(pos.x - c.x, pos.z - c.y).length() < c.z:
			return true
	return false


func _pick(rng: RandomNumberGenerator) -> int:
	if weights.size() != tree_scenes.size():
		return rng.randi_range(0, tree_scenes.size() - 1)
	var total := 0.0
	for w in weights:
		total += w
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0:
			return i
	return weights.size() - 1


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
