class_name NatureStyle
extends Node
## Veste il paese con lo stile "cartoon low-poly" della natura: il verde brillante dei prati
## sul terreno e le chiome a grumi sugli alberi messi a mano (tigli della piazza, larici e
## abeti dell'arredo). Bosco e sottobosco si vestono da soli (`world/pineta.gd`,
## `world/sottobosco.gd`), il prato è in `world/nature/prato.gd`.

const TERRAIN_SHADER := preload("res://world/nature/terreno_cartoon.gdshader")
const GRASS_MARKS := preload("res://world/nature/segni_erba.png")
## Nodi il cui terreno prende il verde nuovo.
const GROUND_ROOTS: Array[StringName] = [&"Terreno", &"Montagne"]
## Pezzi di strada in terreno.glb (tools/modelli/strade.py): rasoterra, niente ombra propria;
## sassi e ciuffi lungo i bordi spariscono da lontano (metri).
const ROAD_PREFIX := "Strade"
const ROAD_DETAIL_PREFIX := "SassiStrada"
## Letto del torrente e suoi massi (tools/modelli/fiume.py): il letto non fa ombra, i massi sì.
const BED_PREFIX := "Greto"
const BED_DETAIL_PREFIX := "SassiGreto"
const BED_DETAIL_END := 160.0
## La striscia azzurra di terreno.glb, sostituita in gioco dall'acqua che scorre (StreamWater).
const OLD_WATER := "Torrente"
const ROAD_DETAIL_END := 130.0
## Cartella dei modelli di alberi: un nodo che viene da lì prende la chioma nuova.
const TREE_MODELS := "res://assets/modelli/paesaggio/"
const TREE_SPECIES: Array[String] = ["tiglio", "larice", "abete_alto", "abete_medio", "abete_basso", "betulla", "faggio", "castagno", "quercia", "pioppo"]


func _ready() -> void:
	var scene := get_parent()
	if not scene.is_node_ready():
		await scene.ready
	_ground(scene)
	_trees(scene)
	_water(scene)


func _ground(scene: Node) -> void:
	for root_name in GROUND_ROOTS:
		var root := scene.find_child(String(root_name), true, false)
		if root == null:
			continue
		var list := root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			list.append(root)
		for m in list:
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			if mi.name.begins_with(ROAD_PREFIX) or mi.name.begins_with(ROAD_DETAIL_PREFIX) or mi.name.begins_with(BED_PREFIX):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.name.begins_with(ROAD_DETAIL_PREFIX):
				mi.visibility_range_end = ROAD_DETAIL_END
			elif mi.name.begins_with(BED_DETAIL_PREFIX):
				mi.visibility_range_end = BED_DETAIL_END
			for s in mi.mesh.get_surface_count():
				var old := mi.get_active_material(s) as StandardMaterial3D
				if old == null or old.albedo_texture == null:
					continue
				var sm := ShaderMaterial.new()
				sm.shader = TERRAIN_SHADER
				sm.set_shader_parameter(&"pal", old.albedo_texture)
				sm.set_shader_parameter(&"segni", GRASS_MARKS)
				mi.set_surface_override_material(s, sm)



func _water(scene: Node) -> void:
	var old := scene.find_child(OLD_WATER, true, false) as MeshInstance3D
	if old == null:
		return
	old.visible = false
	var water := StreamWater.new()
	water.name = "AcquaTorrente"
	old.get_parent().add_child(water)


## Gli alberi messi a mano nella scena (istanze dei glb del paesaggio) cambiano forma:
## il modello vecchio si nasconde e al suo posto va la forma di `NatureShapes`, alta uguale.
func _trees(scene: Node) -> void:
	var count := 0
	for n in scene.find_children("*", "Node3D", true, false):
		var path := String(n.scene_file_path)
		if not path.begins_with(TREE_MODELS):
			continue
		var species := path.get_file().get_basename()
		if species not in TREE_SPECIES:
			continue
		var height := 1.0
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var old := m as MeshInstance3D
			height = maxf(old.get_aabb().end.y, height)
			old.visible = false
		var mi := MeshInstance3D.new()
		mi.name = "Chioma"
		mi.mesh = NatureShapes.tree(species, count % NatureShapes.VARIANTS, height)
		n.add_child(mi)
		count += 1
