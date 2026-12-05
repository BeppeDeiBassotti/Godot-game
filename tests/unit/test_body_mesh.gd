extends TestCase
## I solidi del corpo (BodyMesh): chiusi e con le facce girate verso fuori, così
## nessun pezzo dell'omino resta trasparente da un lato.


func test_block_is_closed_and_faces_outward() -> void:
	var tris: Array = []
	BodyMesh.block(tris, Vector3(0.2, 0.4, 0.1), Vector3(1.0, 2.0, 3.0))
	assert_eq(tris.size() % 3, 0, "tre punti per triangolo")
	# 8 lati × 2 triangoli + due tappi da 8
	assert_eq(tris.size(), 32 * 3, "un ottagono smussato chiuso")
	var center := Vector3(1.0, 2.0, 3.0)
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		var n := (b - a).cross(c - a)
		assert_true(n.dot((a + b + c) / 3.0 - center) > 0.0, "ogni faccia guarda fuori")


func test_mesh_has_flat_normals_matching_faces() -> void:
	var tris: Array = []
	BodyMesh.loft_y(tris, [[0.0, 0.1, 0.1], [0.2, 0.08, 0.08], [0.3, 0.05, 0.05]])
	var mesh := BodyMesh.to_mesh(tris)
	assert_eq(mesh.get_surface_count(), 1, "una superficie")
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	assert_eq(verts.size(), tris.size(), "un vertice per angolo: normali piatte")
	for i in range(0, verts.size(), 3):
		assert_true(normals[i].is_equal_approx(normals[i + 2]), "stessa normale su tutta la faccia")
