extends SceneTree
## Pianta di una casa in caratteri, per capire dove si resta incastrati: sulla scena vera
## guarda le collisioni dentro e intorno all'edificio (coordinate della casa, passo 10 cm) a
## tre altezze. `#` = muro o mobile (dei corpi concavi si vedono solo le facce), `D` = porta
## o finestra, `@` = un personaggio. Va usata insieme a zone_raggiungibili.gd.
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/mappa_casa.gd -- casa=casa_ernesto mezzo=3.6
var _f := 0
func _initialize() -> void:
	change_scene_to_file("res://world/test_scene.tscn")
func _physics_process(_d: float) -> bool:
	if current_scene == null:
		return false
	_f += 1
	if _f < 30:
		return false
	var house_name := "casa_ernesto"
	var half := 3.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("casa="):
			house_name = a.substr(5)
		elif a.begins_with("mezzo="):
			half = float(a.substr(6))
	var house: Node3D = current_scene.get_node("Paese/Navigazione/Case/" + house_name)
	var space := house.get_world_3d().direct_space_state
	var sh := SphereShape3D.new()
	sh.radius = 0.05
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	for y: float in [0.3, 1.0, 1.7]:
		print("--- y=%.1f  (righe = z, colonne = x da %.1f a %.1f, passo 0.1)" % [y, -half, half])
		var z := -half
		while z <= half:
			var row := "%5.1f " % z
			var x := -half
			while x <= half:
				q.transform = Transform3D(Basis(), house.to_global(Vector3(x, y, z)))
				var hits := space.intersect_shape(q, 4)
				var c := "."
				for h in hits:
					var n: Node = h.collider
					if n is CharacterBody3D:
						c = "@"
					elif n is AnimatableBody3D:
						c = "D"
					else:
						c = "#"
				row += c
				x += 0.1
			print(row)
			z += 0.1
	return true
