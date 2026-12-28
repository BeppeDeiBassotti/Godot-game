extends TestCase
## Le forme della natura (world/nature/nature_shapes.gd) devono essere solidi col davanti in fuori.


const TREES: Array[String] = ["abete_alto", "larice", "betulla", "faggio", "castagno", "quercia", "tiglio", "pioppo"]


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
		"sasso": NatureShapes.rock(1, 1.0),
		"fiori": NatureShapes.flowers(1, 0.4, Color.WHITE),
		"erba": NatureShapes.grass_tuft(1, 0.5),
	}
	for species: String in TREES:
		shapes[species] = NatureShapes.tree(species, 0, 10.0)
		shapes[species + " lontano"] = NatureShapes.tree(species, 0, 10.0, true)
	for species: String in ["nocciolo", "rovo", "sambuco", "rododendro", "ginepro", "felce", "ciuffo", "prato"]:
		shapes[species] = NatureShapes.shrub("arbusto_" + species, 1.0)
		shapes[species + " lontano"] = NatureShapes.shrub("arbusto_" + species, 1.0, true)
	for what: String in shapes:
		_assert_faces_out(shapes[what], what)
		assert_true(_volume(shapes[what]) > 0.0, what + ": il volume deve essere positivo")


## Da lontano la pianta deve costare molto meno e avere la stessa sagoma: se no si vede il cambio.
func test_far_bush_is_lighter_and_as_big() -> void:
	for species: String in ["nocciolo", "rovo", "sambuco", "rododendro", "ginepro", "prato"]:
		var near := BushShapes.bush(species, 7, 1.5)
		var far := BushShapes.bush(species, 7, 1.5, true)
		assert_true(NatureShapes.tris(far) * 1.5 < NatureShapes.tris(near), species + ": da lontano meno facce")
		var a := near.get_aabb().size.y
		var b := far.get_aabb().size.y
		assert_true(absf(a - b) < a * 0.3, "%s: stessa altezza (%.2f e %.2f)" % [species, a, b])


## La corteccia della betulla è quasi tutta chiara: i segni scuri sono pochi e piccoli.
func test_birch_bark_is_mostly_white() -> void:
	var arr := NatureShapes.birch(3, 10.0).surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var white := 0.0
	var dark := 0.0
	for f in floori(idx.size() / 3.0):
		var a := vs[idx[f * 3]]
		var b := vs[idx[f * 3 + 1]]
		var c := vs[idx[f * 3 + 2]]
		if minf(a.y, minf(b.y, c.y)) < 0.05 or maxf(a.y, maxf(b.y, c.y)) > 9.0 or absf(a.x) > 0.6:
			continue
		var area := (b - a).cross(c - a).length() * 0.5
		var col := cs[idx[f * 3]]
		if col.v > 0.8 and col.s < 0.2:
			white += area
		elif col.v < 0.25 and col.s < 0.3:
			dark += area
	assert_true(dark > 0.0, "qualche segno scuro c'è")
	assert_true(dark < white * 0.12, "ma il tronco è chiaro (scuro %.2f, chiaro %.2f m²)" % [dark, white])


## L'albero da vicino e quello da lontano hanno la stessa sagoma, e la chioma non costa troppo.
func test_far_tree_keeps_the_same_shape() -> void:
	for species in TREES:
		var near := NatureShapes.tree(species, 1, 10.0)
		var far := NatureShapes.tree(species, 1, 10.0, true)
		var a := near.get_aabb().size
		var b := far.get_aabb().size
		assert_true(absf(a.y - b.y) < 1.0, "%s: stessa altezza (%.1f e %.1f)" % [species, a.y, b.y])
		assert_true(absf(a.x - b.x) < a.x * 0.3, "%s: stessa larghezza (%.1f e %.1f)" % [species, a.x, b.x])
		assert_true(NatureShapes.tris(near) < 1800, "%s: %d facce da vicino" % [species, NatureShapes.tris(near)])
		assert_true(NatureShapes.tris(far) < 300, "%s: %d facce da lontano" % [species, NatureShapes.tris(far)])


## Col vento il piede della pianta sta fermo e la cima si muove, uguale da vicino e da lontano.
func test_wind_bends_the_top_not_the_foot() -> void:
	assert_almost(NatureShapes.bend_at(0.0, 10.0), 0.0, 0.001, "il piede sta fermo")
	assert_true(NatureShapes.bend_at(10.0, 10.0) > 0.99, "la cima di un albero alto si piega in pieno")
	assert_true(NatureShapes.bend_at(1.0, 1.0) < 0.3, "un cespuglio si muove meno di un albero")
	for species: String in TREES:
		for far: bool in [false, true]:
			var arr := NatureShapes.tree(species, 0, 10.0, far).surface_get_arrays(0)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var top := 0.0
			for i in vs.size():
				if vs[i].y < 0.5:
					assert_true(cs[i].a < 0.01, species + ": il piede del tronco si muove")
				top = maxf(top, cs[i].a)
			assert_true(top > 0.7, species + ": la cima deve muoversi")


## L'erba del prato: bassa, col piede sotto terra, e molto più leggera da lontano.
func test_meadow_grass_is_low_and_lighter_from_afar() -> void:
	var pairs := {
		"tappeto": [GrassShapes.carpet(1), GrassShapes.carpet(1, true)],
		"ciuffo": [GrassShapes.fan(1, 0.25), GrassShapes.fan(1, 0.25, true)],
	}
	for what: String in pairs:
		var near: ArrayMesh = pairs[what][0]
		var far: ArrayMesh = pairs[what][1]
		assert_true(near.get_aabb().end.y < 0.27, what + ": alla caviglia, non più su")
		assert_true(near.get_aabb().position.y < 0.0, what + ": il piede sta sotto terra")
		assert_true(NatureShapes.tris(far) * 3 < NatureShapes.tris(near), what + ": da lontano meno di un terzo delle facce")
		assert_true(absf(near.get_aabb().size.x - far.get_aabb().size.x) < 0.25, what + ": da lontano largo uguale")
