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
	_register_buildings()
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
	_make_player_avoidable()
	print("Navmesh del paese pronta: %d poligoni" % navigation_mesh.get_polygon_count())


## Gli NPC girano attorno anche al giocatore, non solo tra loro (vedi NpcNavigation).
func _make_player_avoidable() -> void:
	for node in get_tree().get_nodes_in_group(&"player"):
		if node is Node3D and node.get_node_or_null(^"OstacoloNpc") == null:
			var obstacle := NavigationObstacle3D.new()
			obstacle.name = "OstacoloNpc"
			obstacle.radius = 0.45
			obstacle.height = 1.8
			obstacle.avoidance_enabled = true
			node.add_child(obstacle)


## Dice a WorldState dove finiscono i muri di ogni edificio (BuildingZones): la scatola
## del modello, nelle coordinate dell'edificio. Così "in casa" lo è solo chi è tra i muri.
func _register_buildings() -> void:
	var houses := get_node_or_null(^"Case")
	if houses == null:
		return
	WorldState.rooms.load_file(RoomMap.FILE)
	for house in houses.get_children():
		if not house is Node3D:
			continue
		WorldState.rooms.set_frame(StringName(house.name), (house as Node3D).global_transform)
		var into_house := (house as Node3D).global_transform.affine_inverse()
		var box := AABB()
		var found := false
		for mesh: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
			var part := (into_house * mesh.global_transform) * mesh.get_aabb()
			box = box.merge(part) if found else part
			found = true
		if not found:
			continue
		# la pianta dei muri, se il generatore l'ha scritta (metadata "muri"): il modello
		# comprende anche l'orto, la legnaia e la scala fuori, che non sono "in casa"
		var walls: Variant = house.get_meta(&"muri") if house.has_meta(&"muri") else null
		if walls is Vector2:
			var half := Vector3((walls as Vector2).x * 0.5, 0.0, (walls as Vector2).y * 0.5)
			box = AABB(Vector3(-half.x, box.position.y, -half.z), Vector3(half.x * 2.0, box.size.y, half.z * 2.0))
		WorldState.buildings.add(StringName(house.name), (house as Node3D).global_transform, box, walls is Vector2)
