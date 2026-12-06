class_name ArenaLever
extends StaticBody3D
## La leva dell'arena degli zombie: un palo con un braccio di ferro. Tirarla (E) non
## decide niente: avverte l'arena (world/arena_zombie.gd) col segnale `pulled`, e il
## braccio va giù e torna su. Il suggerimento sotto il mirino lo scrive l'arena in `hint`.

signal pulled(by: Node)

## "E: tira la leva (…)": cosa succede adesso se la tiri.
var hint := "E: tira la leva"

var _arm: Node3D
var _swing := 0.0


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.25, 0.15)
	wood.roughness = 0.95
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.22, 0.22, 0.24)
	iron.roughness = 0.6
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.7, 0.1, 0.08)
	_part(self, Vector3(0.35, 1.0, 0.35), Vector3(0.0, 0.5, 0.0), wood)
	_part(self, Vector3(0.45, 0.08, 0.45), Vector3(0.0, 1.04, 0.0), iron)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 1.9, 0.5)
	shape.shape = box
	shape.position = Vector3(0.0, 0.95, 0.0)
	add_child(shape)
	_arm = Node3D.new()
	_arm.name = "Braccio"
	_arm.position = Vector3(0.0, 1.05, 0.0)
	add_child(_arm)
	_part(_arm, Vector3(0.07, 0.75, 0.07), Vector3(0.0, 0.37, 0.0), iron)
	_part(_arm, Vector3(0.16, 0.16, 0.16), Vector3(0.0, 0.78, 0.0), red)
	_arm.rotation.x = deg_to_rad(-35.0)


func interaction_hint() -> String:
	return hint


func interact(by: Node) -> void:
	_swing = 1.0
	pulled.emit(by)


func _process(delta: float) -> void:
	if _swing <= 0.0:
		return
	_swing = maxf(_swing - delta * 1.6, 0.0)
	# giù di colpo, poi torna su piano
	_arm.rotation.x = deg_to_rad(lerpf(-35.0, 40.0, sin(_swing * PI)))


static func _part(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.material_override = material
	m.position = at
	parent.add_child(m)
