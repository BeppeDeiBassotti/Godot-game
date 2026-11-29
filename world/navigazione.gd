extends NavigationRegion3D
## Navmesh del paese: all'avvio la "cuoce" dalle collisioni dei figli (terreno, case,
## mobili, arredo, tronchi della pineta), così gli NPC girano attorno ai muri ed entrano
## dalle porte. Finché la cottura non è finita gli NPC camminano in linea retta.
## I parametri (raggio dell'NPC, area cotta) sono nella NavigationMesh di questo nodo.

## Fotogrammi fisici da aspettare prima di cuocere: la pineta pianta gli alberi dopo due.
@export var wait_physics_frames := 4

## true quando la navmesh è cotta: prima gli NPC aspettano fermi (vedi npc.gd).
var baked := false


func _ready() -> void:
	if Engine.is_editor_hint() or navigation_mesh == null:
		return
	add_to_group(&"navigazione")
	for i in wait_physics_frames:
		await get_tree().physics_frame
	# la mappa di navigazione deve usare le stesse celle della navmesh
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, navigation_mesh.cell_size)
	NavigationServer3D.map_set_cell_height(map, navigation_mesh.cell_height)
	# poligoni su più piani (scale, solai): fusione dei bordi più precisa
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(map, 0.001)
	bake_finished.connect(_on_bake_finished, CONNECT_ONE_SHOT)
	bake_navigation_mesh(true)


func _on_bake_finished() -> void:
	baked = true
	print("Navmesh del paese pronta: %d poligoni" % navigation_mesh.get_polygon_count())
