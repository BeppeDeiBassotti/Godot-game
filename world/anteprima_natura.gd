extends Node3D
## Anteprima della natura (F6 su world/anteprima_natura.tscn): tutti i funghi,
## fiori e frutti in fila con il loro nome, e gli animali dietro.

const SPACING := 0.42


func _ready() -> void:
	var species := NatureSpecies.all()
	species.sort_custom(func(a: NatureSpecies, b: NatureSpecies) -> bool:
		return [a.kind, a.edibility, a.item_id] < [b.kind, b.edibility, b.item_id])
	var cols := 9
	for i in species.size():
		var s := species[i]
		var def := ItemDefinition.find(s.item_id)
		if def == null:
			continue
		var p := (load(def.scene_path) as PackedScene).instantiate() as RigidBody3D
		p.freeze = true
		var pos := Vector3((i % cols - cols / 2.0) * SPACING, 0.12, floorf(float(i) / cols) * SPACING * 1.4)
		p.position = pos
		p.scale = Vector3.ONE * (2.0 if s.kind != &"fungo" else 1.6)
		add_child(p)
		var l := Label3D.new()
		l.text = "%s\n%s" % [s.scientific_name, s.common_name]
		l.font_size = 18
		l.pixel_size = 0.0012
		l.outline_size = 4
		l.modulate = {&"mortale": Color(1, 0.3, 0.3), &"tossico": Color(1, 0.7, 0.3),
			&"psicoattivo": Color(0.8, 0.5, 1), &"non_commestibile": Color(0.85, 0.85, 0.85)}.get(s.edibility, Color(0.6, 1, 0.6))
		l.position = pos + Vector3(0, -0.05, 0.16)
		l.rotation.x = -PI / 3
		add_child(l)
	var x := -4.0
	for file in DirAccess.get_files_at("res://data/animali/"):
		var d := load("res://data/animali/" + file.trim_suffix(".remap")) as AnimalDefinition
		if d == null:
			continue
		var m := (load(d.model_path) as PackedScene).instantiate() as Node3D
		m.position = Vector3(x + d.body_size.x, 0, -2.5)
		m.rotation.y = PI * 0.75
		add_child(m)
		x += d.body_size.z + 0.6
