class_name HandsEffects
extends RefCounted
## Pezzi "da vedere" delle mani in prima persona, tolti da hands.gd per tenerlo
## leggibile: il modello dell'oggetto impugnato, i segni degli impatti e il lampo
## dello sparo. Nessuna regola di gioco qui.

## Quanti segni di impatto restano al massimo nel mondo.
const MAX_MARKS := 60

var _marks: Array[Node3D] = []


## Una copia nuova del modello .glb di un oggetto del mondo (`sample` è la sua
## scena istanziata), senza la fisica. null se la scena non ha un "Modello".
static func model_of(sample: Node) -> Node3D:
	var holder := sample.get_node_or_null("Modello") as Node3D
	var model_path := holder.scene_file_path if holder != null else ""
	if model_path == "":
		return null
	return (load(model_path) as PackedScene).instantiate() as Node3D


## Il nodo da mettere davanti alla camera: `model` nella posa data, senza ombre.
static func make_view(view_name: String, pose: Transform3D, model: Node3D) -> Node3D:
	var view := Node3D.new()
	view.name = view_name
	view.transform = pose
	view.add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view


## Il pugno in prima persona: avambraccio e mano low-poly, color pelle, in basso a destra.
static func make_fist() -> Node3D:
	var fist := Node3D.new()
	fist.name = "Pugno"
	fist.position = Vector3(0.22, -0.26, -0.34)
	fist.rotation = Vector3(0.15, 0.25, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.87, 0.69, 0.56)
	for part: Array in [[Vector3(0.085, 0.09, 0.11), Vector3.ZERO], [Vector3(0.075, 0.07, 0.3), Vector3(0.0, -0.01, 0.2)]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.position = part[1]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fist.add_child(mi)
	return fist


## Il braccio che regge l'oggetto impugnato: mano e avambraccio low-poly che dal punto
## di presa escono verso il basso a destra dello schermo. `item_basis` è la rotazione
## dell'oggetto in mano: il braccio la annulla per restare allineato alla camera, e siccome
## è figlio dell'oggetto (`grip` = dove lo regge, nel suo sistema) ne segue fendenti, rinculo e ricarica.
static func make_arm(item_basis: Basis, grip: Vector3 = Vector3.ZERO) -> Node3D:
	var arm := Node3D.new()
	arm.name = "Braccio"
	arm.transform = Transform3D(item_basis.inverse(), grip)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.87, 0.69, 0.56)
	# solo mano e un breve avambraccio: una manica lunga, nei fendenti, finirebbe davanti alla camera
	for part: Array in [
		[Vector3(0.08, 0.075, 0.09), Vector3(0.0, 0.0, 0.0), skin],
		[Vector3(0.065, 0.06, 0.1), Vector3(0.02, -0.03, 0.09), skin],
	]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mi.mesh = box
		mi.position = part[1]
		mi.rotation = Vector3(0.0, 0.0, -0.08)
		mi.material_override = part[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.add_child(mi)
	return arm


## Dove si impugna l'oggetto (nel sistema del modello): in fondo al manico per attrezzi e lame,
## sotto la sagoma per il cibo, in basso e dietro per le armi da fuoco (dove sta l'impugnatura).
static func grip_of(model: Node3D, category: StringName) -> Vector3:
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var b := (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return Vector3.ZERO
	var c := box.get_center()
	match category:
		&"arma_da_fuoco":
			return Vector3(c.x, box.position.y + box.size.y * 0.05, box.end.z - maxf(0.04, box.size.z * 0.22))
		&"cibo", &"munizioni", &"esplosivo":
			return Vector3(c.x, box.position.y - 0.03, c.z + 0.02)
		_:
			return Vector3(c.x, box.position.y + 0.06, c.z)


## La bocca della canna: il punto più avanti (−Z) del modello.
static func find_muzzle(model: Node3D) -> Vector3:
	var front := 0.0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var aabb := (mi as MeshInstance3D).get_aabb()
		front = minf(front, aabb.position.z)
	return Vector3(0.0, 0.02, front - 0.03)


## Il punto più indietro (+Z) del modello: il calcio di un fucile.
static func find_back(model: Node3D) -> float:
	var back := 0.0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var aabb := (mi as MeshInstance3D).get_aabb()
		back = maxf(back, aabb.end.z)
	return back


## Il caricatore che si vede durante la ricarica: una scatoletta scura sotto l'arma, a
## metà tra il centro e la bocca (dove sta il caricatore di un AK o di una pistola).
## Lo muove HandsWeapons.reload(); `model` è il modello dell'arma impugnata.
static func make_magazine(model: Node3D) -> MeshInstance3D:
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var a := (mi as MeshInstance3D).get_aabb()
		box = a if first else box.merge(a)
		first = false
	var length := box.size.z
	var mag := MeshInstance3D.new()
	mag.name = "Caricatore"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(clampf(box.size.x * 0.6, 0.02, 0.04), clampf(length * 0.18, 0.06, 0.14), clampf(length * 0.08, 0.03, 0.06))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.12, 0.11)
	mat.roughness = 0.6
	mesh.material = mat
	mag.mesh = mesh
	mag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# sotto il fondo dell'arma, un po' avanti rispetto al centro
	mag.position = Vector3(box.get_center().x, box.position.y + box.size.y * 0.25 - mesh.size.y / 2.0, box.get_center().z - length * 0.12)
	mag.rotation.x = 0.25
	return mag


## Segno dell'impatto: un bozzo scuro mezzo affondato nella superficie colpita, un solido
## vero (niente quadratini piatti che volano davanti al muro)
## (`hit` è il risultato del raggio). Se il bersaglio non è un Node3D va in `fallback_parent`.
func mark(hit: Dictionary, fallback_parent: Node) -> void:
	var node := MeshInstance3D.new()
	var dent := CylinderMesh.new()
	dent.top_radius = 0.012
	dent.bottom_radius = 0.024
	dent.height = 0.012
	dent.radial_segments = 6
	dent.rings = 0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.05, 0.05)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dent.material = mat
	node.mesh = dent
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var parent: Node = hit.collider if hit.collider is Node3D else fallback_parent
	parent.add_child(node)
	var n: Vector3 = hit.normal
	var up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	node.global_transform = Transform3D(Basis.looking_at(-n, up) * Basis(Vector3.RIGHT, PI / 2.0), hit.position)
	_marks.append(node)
	while _marks.size() > MAX_MARKS:
		var old: Node3D = _marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## Lampo dello sparo: una luce e una scintilla alla bocca della canna, per un attimo.
func flash(view: Node3D, muzzle: Vector3, tree: SceneTree) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.45)
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position = muzzle
	var spark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.016
	mesh.height = 0.032
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	spark.mesh = mesh
	spark.position = muzzle
	view.add_child(light)
	view.add_child(spark)
	tree.create_timer(0.05).timeout.connect(func() -> void:
		light.queue_free()
		spark.queue_free())
