extends "res://tools/foto/foto_resa.gd"
## Foto del torrente ad altezza d'occhi (stessi modi di foto_resa.gd): autoload per una
## volta, poi out=/percorso [ora=10] [solo=riva,...].

const VALLE := "res://data/terreno/valle.json"


func _plan() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VALLE))
	var river: Array = data["river"]
	for s: Array in [
		# nome, z di dove si sta, di lato dal centro, altezza degli occhi, z guardata, di lato, sotto l'orizzonte
		["riva", 4.0, -5.5, 1.65, -14.0, 0.5, 0.6],
		["riva_valle", -6.0, -6.0, 1.65, 16.0, 0.5, 0.6],
		["acqua_vicino", 0.0, -4.0, 1.2, -5.0, 1.0, 0.0],
		["dal_prato", 10.0, -16.0, 1.65, -6.0, 0.0, 0.5],
		["nord", -90.0, -5.5, 1.65, -112.0, 0.5, 0.6],
		["guado", -152.0, -5.0, 2.2, -168.0, 0.5, 0.0],
		["in_mezzo", 40.0, 0.0, 1.65, 10.0, 0.0, 0.6],
	]:
		var a := _at(river, s[1], s[2])
		var b := _at(river, s[4], s[5])
		a.y = _ground_y(a) + float(s[3])
		b.y += float(s[6])
		_shots.append([s[0], a, b])
	for n in get_tree().root.find_children("*", "Node", true, false):
		if n is DebugSphere:
			for part in n.find_children("*", "Node3D", true, false):
				(part as Node3D).visible = false
	var meadow := get_tree().current_scene.find_child("Prato", true, false)
	if meadow is Meadow:
		(meadow as Meadow).tiles_per_frame = 16
	if not _keep.is_empty():
		_shots = _shots.filter(func(s: Array) -> bool: return Array(_keep).has(s[0]))


## Il punto del torrente alla quota dell'acqua, spostato di lato (− = verso il paese).
func _at(river: Array, z: float, side: float) -> Vector3:
	for k in river.size() - 1:
		if z <= float(river[k + 1][2]):
			var t := inverse_lerp(float(river[k][2]), float(river[k + 1][2]), z)
			return Vector3(lerpf(river[k][0], river[k + 1][0], t) + side, lerpf(river[k][1], river[k + 1][1], t), z)
	return Vector3.ZERO
