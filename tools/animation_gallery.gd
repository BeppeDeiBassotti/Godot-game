extends Node3D
## Galleria delle animazioni: un omino per ogni animazione, in fila, con il nome.
## Apri tools/animation_gallery.tscn nell'editor e premi F6 (esegui scena corrente).

const MODEL: PackedScene = preload("res://actors/character/character_model.tscn")
const SPACING := 1.6
const PER_ROW := 5

## Se >= 0, ferma tutte le animazioni a questa frazione della durata (per gli screenshot).
@export var freeze_at := -1.0


func _ready() -> void:
	var probe: CharacterModel = MODEL.instantiate()
	var names: PackedStringArray = (probe.get_node("AnimationPlayer") as AnimationPlayer).get_animation_list()
	probe.free()
	var rows := ceili(names.size() / float(PER_ROW))
	for i in names.size():
		var m: CharacterModel = MODEL.instantiate()
		add_child(m)
		var col: int = i % PER_ROW
		@warning_ignore("integer_division")
		var row: int = i / PER_ROW
		m.position = Vector3((col - (PER_ROW - 1) * 0.5) * SPACING, 0, row * 2.6)
		m.rotation.y = deg_to_rad(150)  # di tre quarti, verso la camera
		m.anim.play(names[i])
		if freeze_at >= 0.0:
			m.anim.seek(m.anim.current_animation_length * freeze_at, true)
			m.anim.pause()
		var label := Label3D.new()
		label.text = names[i]
		label.font_size = 40
		label.outline_size = 8
		label.position = m.position + Vector3(0, 2.1, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(label)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 3.0, (rows - 1) * 2.6 + 4.2)
	cam.rotation.x = deg_to_rad(-25)
	cam.fov = 70
	add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(30), 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.72, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(env)
