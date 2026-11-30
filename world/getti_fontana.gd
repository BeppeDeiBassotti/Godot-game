extends Node3D
## Cubetti d'acqua che cadono dalle quattro cannelle della fontana fino alla vasca
## (stile low-poly). Figlio del nodo Fontana in world/paese.tscn, messo da
## tools/modelli/genera_paese.py; le misure vengono da fontana() in genera_case.py.

## Distanza della bocca delle cannelle dal centro, quota della bocca e dell'acqua.
@export var spout_radius := 0.63
@export var spout_height := 0.96
@export var water_height := 0.46
@export var cubes_per_second := 28.0


func _ready() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.04
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.78, 0.95, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.4, 0.55)
	mat.roughness = 0.2
	mesh.material = mat
	var fall := spout_height - water_height
	var gravity := 9.8
	var speed := 0.35  # spinta in fuori dalla bocca
	var lifetime := sqrt(2.0 * fall / gravity)
	for i in 4:
		var a := i * PI / 2.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var p := CPUParticles3D.new()
		p.name = "Getto%d" % (i + 1)
		p.mesh = mesh
		p.amount = maxi(4, int(cubes_per_second * lifetime) + 2)
		p.lifetime = lifetime
		p.position = dir * spout_radius + Vector3.UP * spout_height
		p.direction = dir
		p.spread = 6.0
		p.initial_velocity_min = speed * 0.8
		p.initial_velocity_max = speed * 1.2
		p.gravity = Vector3(0.0, -gravity, 0.0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.012
		p.angular_velocity_min = -180.0
		p.angular_velocity_max = 180.0
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.2
		p.preprocess = lifetime
		p.local_coords = false
		add_child(p)
