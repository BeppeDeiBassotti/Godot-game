extends TestCase
## Il torrente (data/terreno/torrente.json, da tools/modelli/fiume.py): l'acqua scende sempre
## a valle, le due rive non si incrociano, e la superficie che ne nasce guarda in su.
## Se fallisce: rigenera con terreno_glb() in tools/modelli/genera_paesaggio.py.


func test_water_never_flows_uphill() -> void:
	var rows := StreamSurface.rows()
	assert_true(rows.size() > 500, "il torrente attraversa tutta la valle")
	var uphill := 0
	var crossed := 0
	for k in range(1, rows.size()):
		if float(rows[k][4]) > float(rows[k - 1][4]) + 0.001:
			uphill += 1
		if float(rows[k][2]) - float(rows[k][0]) < 2.0:
			crossed += 1
	assert_eq(uphill, 0, "righe in cui l'acqua sale")
	assert_eq(crossed, 0, "righe in cui il torrente è più stretto di due metri")


func test_surface_faces_up_and_joins_the_next_piece() -> void:
	var rows := StreamSurface.rows()
	var arrays := StreamSurface.piece(rows, 0, 4).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert_eq(verts.size(), 5 * (StreamSurface.ACROSS + 1))
	var down := 0
	for i in range(0, index.size(), 3):
		var a := verts[index[i]]
		# in Godot la faccia davanti ha i vertici in senso orario
		if (verts[index[i + 2]] - a).cross(verts[index[i + 1]] - a).y <= 0.0:
			down += 1
	assert_eq(down, 0, "triangoli girati in giù")
	var next: PackedVector3Array = StreamSurface.piece(rows, 4, 6).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_almost(verts[-1].distance_to(next[StreamSurface.ACROSS]), 0.0)


func test_sound_sits_at_the_nearest_point() -> void:
	var course := PackedVector3Array([Vector3(0, 0, -10), Vector3(1, 0, 0), Vector3(0, 0, 10)])
	assert_eq(StreamSurface.nearest(course, Vector3(5, 1, 2)), Vector3(1, 0, 0))
