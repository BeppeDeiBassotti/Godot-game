class_name GarmentPickup
extends Pickup
## Un capo per terra (ItemDefinition con `wear_slot`): una sola scena per tutti i vestiti,
## il modello lo fa `shape_for()` dal tipo: camicia o maglia piegata, pantaloni piegati, un
## paio di scarpe, un cappello. Solo volumi veri, smussati (regola d'arte dell'utente).

const BEVEL := 0.25


func _ready() -> void:
	super._ready()
	if definition != null and get_node_or_null(^"Forma") == null:
		shape_for(definition)


## Costruisce il modello del capo `def` come figlio "Forma" (lo usano anche le icone).
func shape_for(def: ItemDefinition) -> void:
	if def == null:
		return
	var form := Node3D.new()
	form.name = "Forma"
	add_child(form)
	var c := def.wear_color
	var a := def.wear_accent
	match def.wear_slot:
		ClothingRules.HEAD:
			_piece(form, Vector3(0.2, 0.09, 0.22), Vector3(0.0, 0.055, 0.0), a)
			_piece(form, Vector3(0.27, 0.02, 0.29), Vector3(0.0, 0.01, -0.02), a.darkened(0.12))
		ClothingRules.LEGS:
			_piece(form, Vector3(0.24, 0.06, 0.34), Vector3(0.0, 0.03, 0.0), c)
			if def.wear_parts.has(&"gonna"):
				_piece(form, Vector3(0.26, 0.03, 0.2), Vector3(0.0, 0.075, 0.04), a)
		ClothingRules.FEET:
			for x: float in [-0.06, 0.06]:
				_piece(form, Vector3(0.09, 0.07, 0.24), Vector3(x, 0.035, 0.0), c)
				var tall := def.wear_parts.has(&"stivali")
				_piece(form, Vector3(0.085, 0.16 if tall else 0.05, 0.09), Vector3(x, 0.07 + (0.08 if tall else 0.025), 0.07), c.darkened(0.08))
		_:
			_piece(form, Vector3(0.32, 0.06, 0.26), Vector3(0.0, 0.03, 0.0), c)
			if not def.wear_parts.is_empty():
				_piece(form, Vector3(0.3, 0.025, 0.11), Vector3(0.0, 0.07, 0.05), a)
	var shape := get_node_or_null(^"Collisione") as CollisionShape3D
	if shape != null and shape.shape is BoxShape3D:
		var box := (shape.shape as BoxShape3D).duplicate() as BoxShape3D
		box.size = Vector3(0.3, 0.1, 0.3)
		shape.shape = box
		shape.position = Vector3(0.0, 0.05, 0.0)


func _piece(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var tris: Array = []
	BodyMesh.block(tris, size, Vector3.ZERO, BEVEL)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	var mi := MeshInstance3D.new()
	mi.mesh = BodyMesh.to_mesh(tris, mat)
	mi.position = pos
	parent.add_child(mi)
