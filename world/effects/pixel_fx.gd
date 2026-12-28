class_name PixelFx
extends RefCounted
## Effetti particellari "a pixel": ogni particella è un quadratino pieno, sempre
## rivolto alla camera, senza luce, e i colori passano a scalini (gradiente a
## gradini) come in un gioco in pixel art. Solo cose da vedere, nessuna regola.
##
##   PixelFx.burst(genitore, posizione, normale, &"sangue")   uno sbuffo che finisce da solo
##   PixelFx.trail(genitore)                                     scia continua (razzo)
## I preimpostati sono in PRESETS: un effetto nuovo è una riga lì. Le particelle restano
## piccole: molte nascono a un passo dalla camera (lampo alla canna, colpi vicini).
## La dimensione sta nel quadratino stesso (un QuadMesh per misura): la scala delle
## particelle (scale_amount) con il billboard veniva ignorata e ogni quadratino
## usciva grande un metro. scale_amount fa solo la varietà tra min e max.

## nome -> [quante, durata (s), velocità min, velocità max, apertura (gradi),
##          gravità (m/s²), dimensione min, dimensione max, colori dal primo all'ultimo]
const PRESETS := {
	&"sangue": [14, 0.5, 1.2, 3.2, 40.0, -9.0, 0.018, 0.035, [Color(0.75, 0.05, 0.05), Color(0.5, 0.02, 0.03), Color(0.3, 0.0, 0.02)]],
	&"sangue_zombie": [16, 0.55, 1.2, 3.4, 45.0, -9.0, 0.018, 0.04, [Color(0.35, 0.5, 0.12), Color(0.22, 0.32, 0.08), Color(0.12, 0.16, 0.05)]],
	&"polvere": [10, 0.45, 0.6, 2.0, 50.0, -4.0, 0.018, 0.04, [Color(0.75, 0.7, 0.6), Color(0.55, 0.5, 0.42), Color(0.4, 0.36, 0.3)]],
	&"scintille": [8, 0.2, 2.5, 6.0, 55.0, -6.0, 0.012, 0.02, [Color(1.0, 0.95, 0.6), Color(1.0, 0.7, 0.2), Color(0.8, 0.3, 0.1)]],
	&"lampo": [5, 0.05, 0.3, 1.2, 25.0, 0.0, 0.012, 0.025, [Color(1.0, 1.0, 0.8), Color(1.0, 0.8, 0.3), Color(1.0, 0.45, 0.1)]],
	&"bossolo": [1, 0.6, 1.8, 2.4, 15.0, -9.8, 0.015, 0.015, [Color(0.9, 0.75, 0.3), Color(0.75, 0.6, 0.25)]],
	&"esplosione": [60, 0.7, 3.0, 11.0, 180.0, -3.0, 0.12, 0.3, [Color(1.0, 0.78, 0.25), Color(0.98, 0.5, 0.08), Color(0.85, 0.28, 0.05), Color(0.55, 0.12, 0.04), Color(0.22, 0.2, 0.19)]],
	&"fumo": [22, 2.0, 0.6, 2.2, 180.0, 0.9, 0.2, 0.42, [Color(0.4, 0.38, 0.36), Color(0.3, 0.29, 0.28), Color(0.2, 0.2, 0.2)]],
	&"detriti": [22, 1.1, 3.0, 9.0, 70.0, -12.0, 0.04, 0.08, [Color(0.35, 0.3, 0.25), Color(0.25, 0.22, 0.2), Color(0.15, 0.13, 0.12)]],
}

static var _material: StandardMaterial3D
## misura in millimetri -> quadratino di quella misura
static var _meshes: Dictionary = {}


## Uno sbuffo di particelle in `pos` (spazio del mondo) che parte verso `normal`.
## `local` = le particelle seguono il genitore (il lampo alla bocca della canna).
static func burst(parent: Node, pos: Vector3, normal: Vector3, preset: StringName, local := false, scale := 1.0) -> CPUParticles3D:
	if parent == null or not parent.is_inside_tree() or not PRESETS.has(preset):
		return null
	var p := _make(PRESETS[preset], scale)
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = local
	parent.add_child(p)
	if local:
		p.position = pos
	else:
		p.global_position = pos
	p.direction = _local_dir(p, normal)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## Scia continua di fumo e fiamma (il razzo): va tolta da chi la crea, oppure
## lasciata spegnere con stop_trail().
static func trail(parent: Node) -> CPUParticles3D:
	var p := _make([40, 0.9, 0.2, 0.8, 180.0, 0.6, 0.08, 0.2, [Color(1.0, 0.8, 0.3), Color(0.9, 0.45, 0.1), Color(0.45, 0.42, 0.4), Color(0.3, 0.3, 0.3)]], 1.0)
	p.local_coords = false
	parent.add_child(p)
	p.emitting = true
	return p


## Il filo di fumo di un camino: continuo, lento, sale dritto e si allarga. Si accende e si
## spegne con `emitting`.
static func chimney(parent: Node) -> CPUParticles3D:
	var p := _make([26, 4.5, 0.35, 0.7, 14.0, 0.22, 0.1, 0.26, [Color(0.78, 0.77, 0.75), Color(0.7, 0.69, 0.68), Color(0.6, 0.6, 0.6)]], 1.0)
	p.direction = Vector3.UP
	p.damping_min = 0.0
	p.damping_max = 0.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.local_coords = false
	p.emitting = false
	parent.add_child(p)
	return p


## Smette di emettere e se ne va quando l'ultima particella è sparita.
static func stop_trail(p: CPUParticles3D) -> void:
	if p == null or not is_instance_valid(p):
		return
	var pos := p.global_position
	var world := p.get_tree().current_scene
	p.reparent(world)
	p.global_position = pos
	p.emitting = false
	p.get_tree().create_timer(p.lifetime + 0.2).timeout.connect(p.queue_free)


static func _make(cfg: Array, scale: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = int(cfg[0])
	p.lifetime = float(cfg[1])
	p.initial_velocity_min = float(cfg[2]) * scale
	p.initial_velocity_max = float(cfg[3]) * scale
	p.spread = float(cfg[4])
	p.gravity = Vector3(0.0, float(cfg[5]), 0.0)
	var size_max := float(cfg[7]) * scale
	p.scale_amount_min = float(cfg[6]) / maxf(float(cfg[7]), 0.0001)
	p.scale_amount_max = 1.0
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.mesh = _quad(size_max)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ramp := Gradient.new()
	# colori a scalini: niente sfumature, come in pixel art
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var colors: Array = cfg[8]
	ramp.offsets = PackedFloat32Array()
	ramp.colors = PackedColorArray()
	for i in colors.size():
		ramp.add_point(float(i) / float(colors.size()), colors[i])
	p.color_ramp = ramp
	return p


## Il quadratino di lato `size` metri (uno per misura, al millimetro, condiviso).
static func _quad(size: float) -> QuadMesh:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_material.vertex_color_use_as_albedo = true
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var mm := maxi(1, roundi(size * 1000.0))
	if not _meshes.has(mm):
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE * (float(mm) / 1000.0)
		mesh.material = _material
		_meshes[mm] = mesh
	return _meshes[mm]


## La direzione `normal` (mondo) nello spazio del nodo delle particelle.
static func _local_dir(p: Node3D, normal: Vector3) -> Vector3:
	if normal.length() < 0.001:
		return Vector3.UP
	return (p.global_basis.inverse() * normal).normalized()


## La scia di un proiettile: una lineetta chiara dalla canna al punto colpito, per un attimo.
static func tracer(parent: Node, from: Vector3, to: Vector3, width := 0.012, life := 0.035, color := Color(1.0, 0.9, 0.55)) -> void:
	if parent == null or not parent.is_inside_tree() or from.distance_to(to) < 0.5:
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	var length := from.distance_to(to)
	box.size = Vector3(width, width, length)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	box.material = mat
	mi.mesh = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var mid := (from + to) / 2.0
	var dir := (to - from).normalized()
	mi.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD), mid)
	mi.get_tree().create_timer(life).timeout.connect(mi.queue_free)
