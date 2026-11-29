extends Node3D
## Sparge tanti alberi attorno al paese, in modo deterministico (stesso seme = stesso bosco).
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


func _ready() -> void:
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
		var kind := _pick(rng)
		var s := rng.randf_range(min_scale, max_scale)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s))
		transforms[kind].append(Transform3D(basis, pos))
		var shape := CollisionShape3D.new()
		shape.shape = trunk
		shape.position = pos + Vector3(0, 2.0, 0)
		body.add_child(shape)
		placed += 1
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
