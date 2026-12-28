extends "res://tools/foto/foto_resa.gd"
## Foto di strada, sentieri, piazza e terreno (stessi modi di foto_resa.gd):
## autoload per una volta, poi out=/percorso [ora=10] [solo=strada_sud,...].


func _plan() -> void:
	for s: Array in [
		# nome, da (x, z), altezza degli occhi, verso (x, z), quanto in alto guarda
		["strada_sud", Vector2(0.6, 6.0), 1.65, Vector2(0.0, 30.0), 0.2],
		["strada_arrivo", Vector2(0.8, 52.0), 1.65, Vector2(0.0, 12.0), 1.0],
		["strada_bordo", Vector2(2.3, 21.0), 1.2, Vector2(-0.6, 15.0), 0.0],
		["strada_nord", Vector2(-9.0, -78.0), 1.65, Vector2(-26.0, -112.0), 0.5],
		["sentiero", Vector2(-35.0, -6.5), 1.65, Vector2(-60.0, -10.0), 0.5],
		["piazza", Vector2(-6.0, 9.0), 1.65, Vector2(3.0, -4.0), 0.0],
		["pendio", Vector2(14.0, 40.0), 1.65, Vector2(80.0, 30.0), 6.0],
		["dall_alto", Vector2(3.0, 34.0), 13.0, Vector2(0.0, 8.0), 0.0],
	]:
		var a: Vector2 = s[1]
		var b: Vector2 = s[3]
		var from := Vector3(a.x, 0.0, a.y)
		var to := Vector3(b.x, 0.0, b.y)
		from.y = _ground_y(from) + float(s[2])
		to.y = _ground_y(to) + float(s[4])
		_shots.append([s[0], from, to])
	for n in get_tree().root.find_children("*", "Node", true, false):
		if n is DebugSphere:
			for part in n.find_children("*", "Node3D", true, false):
				(part as Node3D).visible = false
	var meadow := get_tree().current_scene.find_child("Prato", true, false)
	if meadow is Meadow:
		(meadow as Meadow).tiles_per_frame = 16
	if not _keep.is_empty():
		_shots = _shots.filter(func(s: Array) -> bool: return Array(_keep).has(s[0]))
