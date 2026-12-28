class_name StreamSurface
extends RefCounted
## Il torrente come dati: le righe di data/terreno/torrente.json (tools/modelli/fiume.py) e la
## superficie dell'acqua che ne nasce. Il corpo, con shader e rumore, è StreamWater
## (world/nature/torrente.gd).

const DATA := "res://data/terreno/torrente.json"
## Quadretti di traverso.
const ACROSS := 7


## Righe da nord a sud: [x e z della riva ovest, x e z della riva est, quota, schiuma].
static func rows() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return (data as Dictionary).get("righe", []) if data is Dictionary else []


## Il centro dell'acqua, riga per riga.
static func course(from_rows: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for r: Array in from_rows:
		out.append(Vector3((float(r[0]) + float(r[2])) * 0.5, float(r[4]), (float(r[1]) + float(r[3])) * 0.5))
	return out


## Il punto del corso d'acqua più vicino a `from`.
static func nearest(points: PackedVector3Array, from: Vector3) -> Vector3:
	var best := points[0]
	for p in points:
		if p.distance_squared_to(from) < best.distance_squared_to(from):
			best = p
	return best


## La superficie tra due righe di dati (comprese): UV in metri, COLOR.r = quanto è un salto.
static func piece(from_rows: Array, first: int, last: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for k in range(first, last + 1):
		var r: Array = from_rows[k]
		var west := Vector3(r[0], r[4], r[1])
		var east := Vector3(r[2], r[4], r[3])
		var width := west.distance_to(east)
		for c in ACROSS + 1:
			var t := float(c) / ACROSS
			verts.append(west.lerp(east, t))
			uvs.append(Vector2((t - 0.5) * width, (west.z + east.z) * 0.5))
			colors.append(Color(float(r[5]), 0.0, 0.0))
			normals.append(Vector3.UP)
	var w := ACROSS + 1
	for k in last - first:
		for c in ACROSS:
			var a := k * w + c
			# diagonali alternate: sfaccettature senza una direzione sola
			if (k + first + c) % 2 == 0:
				index.append_array(PackedInt32Array([a, a + 1, a + w + 1, a, a + w + 1, a + w]))
			else:
				index.append_array(PackedInt32Array([a, a + 1, a + w, a + 1, a + w + 1, a + w]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
