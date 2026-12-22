extends TestCase
## Le forme della natura (world/nature/nature_shapes.gd) devono essere solidi col davanti in fuori.


## Per Godot il davanti di un triangolo è quello in senso orario: la normale scritta nei vertici
## deve stare da quella parte, se no si vede il solido da dentro (tronchi che bucano le chiome).
func _assert_faces_out(mesh: ArrayMesh, what: String) -> void:
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var wrong := 0
	for f in floori(idx.size() / 3.0):
		var a := vs[idx[f * 3]]
		var front := (vs[idx[f * 3 + 2]] - a).cross(vs[idx[f * 3 + 1]] - a)
		if front.dot(ns[idx[f * 3]] + ns[idx[f * 3 + 1]] + ns[idx[f * 3 + 2]]) < 0.0:
			wrong += 1
	assert_eq(wrong, 0, what + ": facce girate al contrario")


## Volume con segno: positivo solo se le facce guardano in fuori.
func _volume(mesh: ArrayMesh) -> float:
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var total := 0.0
	for f in floori(idx.size() / 3.0):
		total += vs[idx[f * 3]].dot(vs[idx[f * 3 + 2]].cross(vs[idx[f * 3 + 1]])) / 6.0
	return total


func test_every_shape_faces_out() -> void:
	var shapes := {
		"abete": NatureShapes.tree("abete_alto", 0, 10.0),
		"quercia": NatureShapes.tree("quercia", 0, 10.0),
		"betulla": NatureShapes.tree("betulla", 0, 10.0),
		"pioppo": NatureShapes.tree("pioppo", 0, 10.0),
		"cespuglio": NatureShapes.shrub("arbusto_rovo", 1.0),
		"sasso": NatureShapes.rock(1, 1.0),
		"fiori": NatureShapes.flowers(1, 0.4, Color.WHITE),
		"erba": NatureShapes.grass_tuft(1, 0.5),
	}
	for what: String in shapes:
		_assert_faces_out(shapes[what], what)
		assert_true(_volume(shapes[what]) > 0.0, what + ": il volume deve essere positivo")
