class_name SaveCodec
extends RefCounted
## Piccoli attrezzi per scrivere e rileggere i salvataggi (regole in docs/schede/04_salvataggio.md):
## in JSON non esistono StringName, Vector3 e chiavi numeriche, e gli interi tornano decimali.


## Rende "piatto" un valore per JSON: StringName -> stringa, Vector3 -> [x, y, z],
## dentro array e dizionari (le chiavi diventano stringhe).
static func plain(v: Variant) -> Variant:
	match typeof(v):
		TYPE_STRING_NAME:
			return String(v)
		TYPE_VECTOR3:
			var p: Vector3 = v
			return [p.x, p.y, p.z]
		TYPE_DICTIONARY:
			var out := {}
			for k: Variant in v:
				out[str(k)] = plain(v[k])
			return out
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			var arr: Array = []
			for x: Variant in v:
				arr.append(plain(x))
			return arr
	return v


static func vec3(v: Variant, fallback := Vector3.ZERO) -> Vector3:
	if v is Array and (v as Array).size() == 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	if v is Vector3:
		return v
	return fallback


## Un angolo (radianti) arrotondato al millesimo, scritto sempre allo stesso modo. Mezzo
## giro arrotondato fa 3,142, più di PI: al ricaricamento Godot lo rilegge come -3,141 e lo
## stesso oggetto risulterebbe girato dall'altra parte. Qui mezzo giro è sempre 3,141.
static func angle(a: float) -> float:
	var r := snappedf(wrapf(a, -PI, PI), 0.001)
	return 3.141 if absf(r) > 3.1405 else r


static func angles(v: Vector3) -> Vector3:
	return Vector3(angle(v.x), angle(v.y), angle(v.z))


## Dizionario con chiavi id (StringName) e valori decimali.
static func floats_by_id(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k: Variant in d:
			out[StringName(k)] = float(d[k])
	return out


## Dizionario con chiavi id (StringName) e valori interi (giorni).
static func ints_by_id(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k: Variant in d:
			out[StringName(k)] = int(d[k])
	return out


## Dizionario con chiavi numeriche (uid degli oggetti): JSON le rende stringhe.
static func by_uid(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k: Variant in d:
			out[int(k)] = d[k]
	return out


static func names(a: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if a is Array:
		for x: Variant in a:
			out.append(StringName(x))
	return out
