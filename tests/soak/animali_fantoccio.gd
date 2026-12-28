extends SceneTree
## Le bestie sulla scena vera del paese: tutte hanno il passo sullo scheletro e, uccise,
## cadono come fantocci che restano interi, sul terreno e dove il corpo le segue.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/animali_fantoccio.gd

const FPS := 30
## Il tronco di una bestia a terra sta a meno di tanto dal suolo (m).
const GROUND_METERS := 1.2

var _f := 0
var _dead: Array[Node3D] = []
var _from: Array[Vector3] = []
var _problems: Array[String] = []


func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	_f += 1
	if _f == FPS * 3:
		for node in get_nodes_in_group(&"animal"):
			var a := node as Node3D
			if not a.visible:
				continue
			_dead.append(a)
			_from.append(a.global_position)
			a.call(&"take_hit", 10000.0, a.global_position + Vector3.UP * a.get(&"definition").body_size.y * 0.6, -a.global_basis.x, &"fucile")
			if a.get(&"ragdoll") == null:
				_problems.append("%s: morto senza fantoccio" % a.get(&"definition").id)
			else:
				print("  ok  %s cade (%d pezzi)" % [a.get(&"definition").id, a.get(&"ragdoll").piece_count()])
	if _f < FPS * 9:
		return false
	for i in _dead.size():
		var a := _dead[i]
		if not is_instance_valid(a) or a.get(&"ragdoll") == null:
			continue
		var at: Vector3 = a.get(&"ragdoll").torso_position()
		# in pendenza il corpo può rotolare giù: conta che stia sul terreno, non la quota
		var space := root.world_3d.direct_space_state
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * GROUND_METERS, 1)
		if space.intersect_ray(ray).is_empty():
			_problems.append("%s: il corpo non è appoggiato a niente (%s, era in %s)" % [a.get(&"definition").id, at, _from[i]])
		if Vector2(at.x - _from[i].x, at.z - _from[i].z).length() > 6.0:
			_problems.append("%s: il corpo è finito lontano (%s, era in %s)" % [a.get(&"definition").id, at, _from[i]])
		if Vector2(at.x - a.global_position.x, at.z - a.global_position.z).length() > 0.2:
			_problems.append("%s: il nodo non segue il corpo" % a.get(&"definition").id)
	for p in _problems:
		print("  NO  ", p)
	if _dead.size() < 8:
		print("  NO  bestie in scena: %d" % _dead.size())
	print("=== Fantocci delle bestie: %d uccise, %d problemi" % [_dead.size(), _problems.size()])
	quit(0 if _problems.is_empty() and _dead.size() >= 8 else 1)
	return true
