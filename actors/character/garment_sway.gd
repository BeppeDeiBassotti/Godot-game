class_name GarmentSway
extends Node3D
## Molla finta per i capi che pendono (gonne, tonache, grembiuli): l'orlo è un punto che
## insegue il punto di riposo con una molla smorzata e un po' di pendolo verso il basso.
## Quando il corpo accelera, gira o si piega, l'orlo resta indietro e poi ritorna con un
## paio di oscillazioni. Lo spostamento passa a `garment_sway.gdshader`, che sposta i
## vertici più in basso più di quelli vicini alla cintura. Il pezzo resta un solido
## intero (nessun piano senza spessore) e costa un vettore per capo a fotogramma.
## Non decide niente: guarda solo come si muovono i nodi del modello.

const SHADER := preload("res://actors/character/garment_sway.gdshader")
## Passo massimo della molla (secondi): più grande è instabile.
const STEP := 1.0 / 90.0

## Spento = il capo resta rigido (confronti, personaggi lontani).
var enabled := true
var _entries: Array[Dictionary] = []


## Appende al modello un capo che oscilla. `mi` è il pezzo già creato; `hem` è il punto
## dell'orlo e `top` quello di attacco, nel sistema del pezzo. Ritorna il gestore.
static func attach(model: Node3D, mi: MeshInstance3D, color: Color, hem: Vector3, top: Vector3, settings: Dictionary = {}) -> GarmentSway:
	if model == null or mi == null:
		return null
	var driver := model.get_node_or_null(^"Oscillazione") as GarmentSway
	if driver == null:
		driver = GarmentSway.new()
		driver.name = "Oscillazione"
		driver.set_meta(&"outfit", true)  # CharacterOutfit.clear() lo toglie
		model.add_child(driver)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"albedo", color)
	mat.set_shader_parameter(&"top_y", top.y)
	mat.set_shader_parameter(&"hem_y", hem.y)
	mi.material_override = mat
	driver._entries.append({
		"mi": mi, "mat": mat, "hem": hem, "top": top,
		"k": settings.get("k", 140.0), "c": settings.get("c", 8.0),
		"hang": settings.get("hang", 0.35), "max": settings.get("max", 0.14),
		"ripple": settings.get("ripple", 0.05),
		"p": Vector3.ZERO, "v": Vector3.ZERO, "init": false,
	})
	return driver


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var left := minf(delta, 0.1)
	while left > 0.0:
		var h := minf(left, STEP)
		for e in _entries:
			_step(e, h)
		left -= h
	for e in _entries:
		_push(e)


func _step(e: Dictionary, h: float) -> void:
	var mi: MeshInstance3D = e["mi"]
	if not is_instance_valid(mi) or not mi.is_inside_tree():
		return
	var gt := mi.global_transform
	var rest: Vector3 = gt * (e["hem"] as Vector3)
	if not enabled:
		e["p"] = rest
		e["v"] = Vector3.ZERO
		e["init"] = true
		return
	if not e["init"]:
		e["p"] = rest
		e["init"] = true
	# bersaglio: tra il punto di riposo e quello in cui l'orlo penderebbe dritto verso il basso
	var top: Vector3 = gt * (e["top"] as Vector3)
	var length := (rest - top).length()
	var hanging := top + Vector3.DOWN * length
	var target := rest.lerp(hanging, e["hang"])
	var p: Vector3 = e["p"]
	var v: Vector3 = e["v"]
	v += ((target - p) * float(e["k"]) - v * float(e["c"])) * h
	p += v * h
	var off := p - rest
	var lim: float = e["max"]
	if off.length() > lim:
		p = rest + off.normalized() * lim
		v *= 0.5
	e["p"] = p
	e["v"] = v


func _push(e: Dictionary) -> void:
	var mi: MeshInstance3D = e["mi"]
	if not is_instance_valid(mi) or not mi.is_inside_tree():
		return
	var gt := mi.global_transform
	var rest: Vector3 = gt * (e["hem"] as Vector3)
	var d: Vector3 = gt.basis.inverse() * ((e["p"] as Vector3) - rest)
	d.y *= 0.4  # l'orlo non si alza: oscilla di lato
	(e["mat"] as ShaderMaterial).set_shader_parameter(&"sway", d)
	(e["mat"] as ShaderMaterial).set_shader_parameter(&"ripple", clampf(d.length() / float(e["max"]), 0.0, 1.0) * float(e["ripple"]))
