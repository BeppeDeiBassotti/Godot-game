class_name CharacterOutfit
extends RefCounted
## Pettinature, copricapi e capi in più sopra l'omino low-poly (actors/character/
## character_model.tscn), così gli abitanti non si distinguono solo per il colore della
## maglia. Sono parallelepipedi appesi alle articolazioni dell'omino: seguono tutte le
## animazioni senza toccare la scena generata. Non decidono niente: leggono i campi
## `hair_style`, `headwear`, `outfit` e `accent_color` di NpcDefinition.
## Misure in metri nel sistema della testa (centro del cranio a y = 0,16, il davanti è -Z)
## e del busto (tools/build_character_model.gd).

const HAIR_STYLES: Array[StringName] = [&"", &"lunghi", &"crocchia", &"codino", &"calvo"]
const HEADWEAR: Array[StringName] = [&"", &"coppola", &"kepi", &"lana", &"cappello"]
const GARMENTS: Array[StringName] = [&"gonna", &"grembiule", &"gilet", &"sciarpa", &"tonaca", &"camice", &"fascia", &"occhiali", &"pancia", &"nasone", &"orecchie", &"gilet_v", &"colletto", &"contadino", &"bretelle", &"maniche_su", &"stivali", &"pigiama"]
## Quanto sporge la pancia davanti (metri): grembiule e fascia si spostano avanti.
const BELLY := 0.065

const HEAD := ^"Hips/Spine/Head"
const SPINE := ^"Hips/Spine"
const HIPS := ^"Hips"
const GLASSES := Color(0.1, 0.09, 0.08)
const SASH_GREEN := Color(0.2, 0.45, 0.28)
const SASH_RED := Color(0.62, 0.2, 0.2)
const BRASS := Color(0.78, 0.64, 0.3)

var _model: Node3D
var _mats: Dictionary = {}
## Colore di ogni pezzo quando i capi sono oggetti diversi (NpcDefinition.garment_colors).
var _colors: Dictionary = {}


## Aggiunge al modello quello che dice la scheda. Si può chiamare una volta per modello.
static func apply(model: Node3D, def: NpcDefinition) -> void:
	if model == null or def == null:
		return
	var o := CharacterOutfit.new()
	o._model = model
	o._hair(def.hair_style, def.hair_color)
	o._colors = def.garment_colors
	o._headwear(def.headwear, def.garment_colors.get(def.headwear, def.accent_color))
	if def.headwear != &"":
		o._hide_cap()
	for g: StringName in def.outfit:
		o._garment(g, def)


## Toglie tutti i capi messi da `apply` e rimette i capelli di base (per cambiare abito).
static func clear(model: Node3D) -> void:
	if model == null:
		return
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			if ch.has_meta(&"outfit"):
				ch.get_parent().remove_child(ch)
				ch.queue_free()
			else:
				stack.append(ch)
	CharacterOverride.restore(model)
	for nm: String in ["Capelli", "Nuca"]:
		var mi := model.get_node_or_null(NodePath(str(HEAD) + "/" + nm)) as Node3D
		if mi != null:
			mi.visible = true


func _mat(color: Color) -> StandardMaterial3D:
	if not _mats.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		_mats[color] = m
	return _mats[color]


## Un pezzo colorato appeso al nodo `at` del modello.
func _box(at: NodePath, label: String, size: Vector3, pos: Vector3, color: Color, rot_deg := Vector3.ZERO) -> void:
	var tris: Array = []
	BodyMesh.block(tris, size, Vector3.ZERO, 0.2)
	_add(at, label, tris, color, pos, rot_deg)


## Un solido già fatto (triangoli di BodyMesh) appeso al nodo `at` del modello.
func _add(at: NodePath, label: String, tris: Array, color: Color, pos := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var parent := _model.get_node_or_null(at) as Node3D
	if parent == null or tris.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = BodyMesh.to_mesh(tris)
	mi.material_override = _mat(color)
	mi.set_meta(&"part", &"face")  # CharacterModel.apply_appearance() non lo ricolora
	mi.set_meta(&"outfit", true)  # CharacterOutfit.clear() lo toglie
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


## Solido lungo Y appeso al nodo `at` (sezioni come BodyMesh.loft_y).
func _loft(at: NodePath, label: String, sections: Array, color: Color, bevel := BodyMesh.BEVEL) -> MeshInstance3D:
	var tris: Array = []
	BodyMesh.loft_y(tris, sections, bevel)
	return _add(at, label, tris, color)


## Come `_loft`, ma il capo pende e oscilla (GarmentSway): `hem` è il punto dell'orlo.
func _loft_sway(at: NodePath, label: String, sections: Array, color: Color, hem: Vector3, top: Vector3, bevel := BodyMesh.BEVEL, settings: Dictionary = {}) -> void:
	var mi := _loft(at, label, sections, color, bevel)
	GarmentSway.attach(_model, mi, color, hem, top, settings)


func _hide_hair() -> void:
	for n: String in ["Capelli", "Nuca"]:
		var mi := _model.get_node_or_null(NodePath(str(HEAD) + "/" + n)) as Node3D
		if mi != null:
			mi.visible = false


## Sotto un cappello la calotta dei capelli sparisce (spunterebbe dai lati); la nuca resta.
func _hide_cap() -> void:
	var mi := _model.get_node_or_null(NodePath(str(HEAD) + "/Capelli")) as Node3D
	if mi != null:
		mi.visible = false


func _hair(style: StringName, c: Color) -> void:
	match style:
		&"lunghi":
			# chioma che scende dietro fino alle spalle e due ciocche sui lati
			_loft(HEAD, "Chioma", [[0.27, 0.232, 0.1, 0.075], [0.12, 0.236, 0.09, 0.09], [-0.06, 0.22, 0.07, 0.1], [-0.1, 0.18, 0.05, 0.1]], c, 0.3)
			for s: float in [-1.0, 1.0]:
				_loft(HEAD, "Ciocca", [[0.27, 0.035, 0.2, 0.005, s * 0.112], [0.1, 0.035, 0.17, 0.02, s * 0.117], [0.0, 0.03, 0.12, 0.04, s * 0.115]], c, 0.3)
		&"crocchia":
			_loft(HEAD, "Crocchia", [[0.27, 0.08, 0.07, 0.14], [0.3, 0.12, 0.11, 0.15], [0.35, 0.11, 0.1, 0.14], [0.375, 0.06, 0.055, 0.13]], c, 0.3)
		&"codino":
			var tail: Array = []
			BodyMesh.loft_between(tail, Vector3(0, 0.27, 0.12), Vector3(0, 0.03, 0.17), [[0.0, 0.07, 0.07], [0.3, 0.06, 0.06], [1.0, 0.03, 0.03]], 0.3)
			_add(HEAD, "Codino", tail, c)
			_box(HEAD, "Laccio", Vector3(0.075, 0.03, 0.075), Vector3(0, 0.25, 0.128), c.darkened(0.3))
		&"calvo":
			_hide_hair()
			# corona di capelli attorno alla nuca e sopra le orecchie, la cima nuda
			_loft(HEAD, "Corona", [[0.1, 0.2, 0.11, 0.065], [0.15, 0.226, 0.13, 0.058], [0.215, 0.228, 0.135, 0.056], [0.235, 0.2, 0.12, 0.06]], c, 0.25)


func _headwear(kind: StringName, c: Color) -> void:
	match kind:
		&"coppola":
			_loft(HEAD, "Coppola", [[0.255, 0.236, 0.248, 0.004], [0.3, 0.25, 0.27, -0.01], [0.335, 0.215, 0.24, -0.006], [0.345, 0.15, 0.17, 0.0]], c, 0.2)
			var visor: Array = []
			BodyMesh.loft_z(visor, [[-0.1, 0.2, 0.025, 0.275], [-0.15, 0.19, 0.02, 0.27], [-0.18, 0.16, 0.016, 0.262]], 0.3)
			_add(HEAD, "Visiera", visor, c.darkened(0.15))
		&"kepi":
			_loft(HEAD, "Kepi", [[0.255, 0.236, 0.246], [0.3, 0.238, 0.25], [0.375, 0.246, 0.256], [0.385, 0.23, 0.24]], c, 0.25)
			var visor: Array = []
			BodyMesh.loft_z(visor, [[-0.11, 0.2, 0.02, 0.27], [-0.17, 0.18, 0.015, 0.26], [-0.19, 0.15, 0.012, 0.255]], 0.3)
			_add(HEAD, "Visiera", visor, Color(0.08, 0.08, 0.1))
			_box(HEAD, "Fregio", Vector3(0.05, 0.04, 0.012), Vector3(0, 0.33, -0.128), Color(0.8, 0.7, 0.3))
		&"lana":
			_loft(HEAD, "Berretto", [[0.25, 0.238, 0.248], [0.32, 0.23, 0.24, 0.004], [0.38, 0.17, 0.18, 0.008], [0.405, 0.08, 0.09, 0.01]], c, 0.22)
			_loft(HEAD, "Risvolto", [[0.245, 0.25, 0.26], [0.29, 0.248, 0.258]], c.lightened(0.18), 0.22)
			_loft(HEAD, "Pompon", [[0.395, 0.05, 0.05, 0.01], [0.415, 0.08, 0.08, 0.01], [0.445, 0.07, 0.07, 0.01], [0.46, 0.035, 0.035, 0.01]], c.lightened(0.18), 0.3)
		&"cappello":
			_loft(HEAD, "Tesa", [[0.272, 0.36, 0.38, -0.005], [0.292, 0.37, 0.39, -0.005]], c, 0.32)
			_loft(HEAD, "Cupola", [[0.28, 0.226, 0.236], [0.36, 0.215, 0.225, 0.004], [0.395, 0.18, 0.19, 0.006], [0.405, 0.12, 0.13, 0.006]], c, 0.25)
			_loft(HEAD, "Nastro", [[0.292, 0.232, 0.242], [0.322, 0.228, 0.238, 0.002]], c.darkened(0.4), 0.25)


func _garment(kind: StringName, def: NpcDefinition) -> void:
	var c: Color = _colors.get(kind, def.accent_color)
	var belly := BELLY if def.outfit.has(&"pancia") else 0.0
	match kind:
		&"nasone":
			# naso a patata sopra quello di base (stile caricaturale)
			_loft(HEAD, "Nasone", [[0.108, 0.06, 0.06, -0.136], [0.13, 0.078, 0.078, -0.146], [0.152, 0.062, 0.06, -0.14], [0.18, 0.032, 0.026, -0.118]], def.skin_color, 0.3)
		&"orecchie":
			# orecchie a sventola
			for sx: float in [-1.0, 1.0]:
				var ear: Array = []
				BodyMesh.loft_between(ear, Vector3(sx * 0.1, 0.162, 0.012), Vector3(sx * 0.152, 0.175, 0.03), [[0.0, 0.095, 0.05], [0.6, 0.1, 0.05], [1.0, 0.085, 0.04]], 0.3)
				_add(HEAD, "Orecchio", ear, def.skin_color)
		&"pancia":
			# corporatura: la maglia gonfia davanti, sopra la cintura
			_loft(SPINE, "Pancia", [[-0.02, 0.32, 0.205, 0.0], [0.08, 0.345, 0.2 + belly * 2.0, -belly], [0.2, 0.355, 0.2 + belly * 2.0, -belly * 0.9], [0.33, 0.37, 0.235, -0.01]], def.shirt_color, 0.3)
		&"gonna":
			_loft_sway(HIPS, "Gonna", [[0.08, 0.33, 0.215], [-0.05, 0.37, 0.25], [-0.32, 0.43, 0.3], [-0.34, 0.425, 0.295]], c, Vector3(0, -0.34, 0), Vector3(0, 0.08, 0), 0.3)
		&"grembiule":
			# sulla pancia il grembiule sporge e ricade dritto
			_loft(SPINE, "Grembiule alto", [[0.1 if belly > 0.0 else 0.0, 0.27, 0.02, -0.115 - belly * 2.0], [0.22, 0.25, 0.02, -0.125 - belly * 1.6], [0.3, 0.24, 0.02, -0.132 - belly * 0.2], [0.33, 0.22, 0.02, -0.128]], c, 0.2)
			var top_y := 0.17 if belly > 0.0 else 0.07
			_loft_sway(HIPS, "Grembiule basso", [[top_y, 0.28, 0.02, -0.115 - belly * 2.0], [0.07, 0.3, 0.02, -0.11 - belly * 1.4], [-0.1, 0.33, 0.02, -0.12 - belly * 0.6], [-0.38, 0.36, 0.02, -0.125 - belly * 0.6]], c,
				Vector3(0, -0.38, -0.125 - belly * 0.6), Vector3(0, top_y, -0.115 - belly * 2.0), 0.2, {"hang": 0.5, "max": 0.17, "k": 110.0, "c": 7.0})
		&"gilet":
			_loft(SPINE, "Gilet", [[-0.02, 0.322, 0.207], [0.12, 0.312, 0.202], [0.3, 0.382, 0.247, -0.008], [0.43, 0.405, 0.236, -0.002], [0.46, 0.37, 0.22]], c, 0.28)
		&"sciarpa":
			_loft(SPINE, "Sciarpa", [[0.455, 0.32, 0.25, 0.0], [0.5, 0.29, 0.23, 0.005], [0.56, 0.2, 0.17, 0.01]], c, 0.3)
			var tail: Array = []
			BodyMesh.loft_between(tail, Vector3(0.07, 0.48, -0.125), Vector3(0.09, 0.26, -0.135), [[0.0, 0.075, 0.025], [1.0, 0.07, 0.02]], 0.2)
			_add(SPINE, "Capo", tail, c)
		&"tonaca":
			_loft_sway(HIPS, "Tonaca", [[0.09, 0.325, 0.21], [-0.1, 0.36, 0.24], [-0.7, 0.44, 0.31], [-0.74, 0.435, 0.305]], def.shirt_color, Vector3(0, -0.74, 0), Vector3(0, 0.09, 0), 0.3, {"max": 0.2})
		&"camice":
			_loft_sway(HIPS, "Camice", [[0.09, 0.33, 0.215], [-0.1, 0.355, 0.235], [-0.45, 0.4, 0.27], [-0.47, 0.395, 0.265]], def.shirt_color, Vector3(0, -0.47, 0), Vector3(0, 0.09, 0), 0.3)
			_loft(SPINE, "Camice alto", [[-0.02, 0.322, 0.207], [0.12, 0.312, 0.202], [0.3, 0.382, 0.247, -0.008], [0.43, 0.405, 0.236, -0.002], [0.5, 0.34, 0.2, 0.005]], def.shirt_color, 0.28)
		&"fascia":
			# tricolore di traverso, dalla spalla destra al fianco sinistro, aderente al busto
			for band: Array in [[0.0, 0.075, SASH_GREEN, 0.0, "Fascia"], [0.028, 0.026, SASH_RED, 0.006, "Fascia rossa"]]:
				var sash: Array = []
				var dx: float = band[0]
				var grow: float = band[3]
				BodyMesh.loft_between(sash, Vector3(0.14 + dx, 0.47, 0.0), Vector3(-0.13 + dx, 0.04, 0.0), [
					[0.0, band[1], 0.21 + grow, -0.002], [0.3, band[1], 0.25 + grow + belly * 0.4, -0.008 - belly * 0.2],
					[0.55, band[1], 0.245 + grow + belly * 1.8, -0.008 - belly * 0.9], [0.8, band[1], 0.215 + grow + belly * 2.0, -belly],
					[1.0, band[1], 0.215 + grow + belly * 1.2, -belly * 0.6]], 0.25)
				_add(SPINE, band[4], sash, band[2])
		&"gilet_v":
			_gilet_v(c)
		&"colletto":
			_colletto()
		&"contadino":
			_contadino()
		&"bretelle":
			_bretelle()
		&"maniche_su":
			_maniche_su(def)
		&"pigiama":
			_pigiama()
		&"stivali":
			_stivali(def)
		&"occhiali":
			for s: float in [-1.0, 1.0]:
				var x := s * CharacterFace.EYE_X
				var z := CharacterFace.FRONT - 0.009
				_box(HEAD, "Lente alta", Vector3(0.068, 0.008, 0.008), Vector3(x, 0.208, z), GLASSES)
				_box(HEAD, "Lente bassa", Vector3(0.068, 0.008, 0.008), Vector3(x, 0.172, z), GLASSES)
				_box(HEAD, "Lente lato", Vector3(0.008, 0.044, 0.008), Vector3(x - 0.034, 0.19, z), GLASSES)
				_box(HEAD, "Lente lato", Vector3(0.008, 0.044, 0.008), Vector3(x + 0.034, 0.19, z), GLASSES)
			_box(HEAD, "Ponte", Vector3(0.02, 0.008, 0.008), Vector3(0, 0.2, CharacterFace.FRONT - 0.009), GLASSES)


## Gilet fatto a pezzi come un vero gilet: due davanti con lo scollo a V (si vede la camicia),
## la schiena, l'orlo più scuro, il bordo dello scollo, tre bottoni per parte, due taschini. Misure nel sistema del busto, appena più larghe di `Busto`.
func _gilet_v(c: Color) -> void:
	var dark := c.darkened(0.38)
	# y, larghezza, profondità, spostamento z: poco più grandi del busto
	var rows: Array = [[0.0, 0.332, 0.215, 0.0], [0.12, 0.322, 0.21, 0.0], [0.24, 0.365, 0.24, -0.006],
		[0.3, 0.392, 0.255, -0.008], [0.43, 0.417, 0.245, -0.002], [0.47, 0.36, 0.21, 0.005]]
	for sx: float in [-1.0, 1.0]:
		var front: Array = []
		for r: Array in rows:
			var gap := clampf((float(r[0]) - 0.38) * 0.9, 0.0, 0.05)  # lo scollo: nullo alla punta, largo in alto
			var x_out := float(r[1]) * 0.5
			var x_in := gap * 0.5 - 0.03  # le due metà si sovrappongono: gilet chiuso
			front.append([r[0], x_out - x_in, r[2], r[3], sx * (x_out + x_in) * 0.5])
		_loft(SPINE, "Gilet davanti", front, c, 0.22)
	var back: Array = []
	for r: Array in rows:
		back.append([r[0], float(r[1]) - 0.01, 0.07, float(r[3]) + float(r[2]) * 0.5 - 0.035])
	_loft(SPINE, "Gilet schiena", back, c, 0.22)
	# orlo: una fascia scura appena più larga, in fondo
	_loft(SPINE, "Orlo gilet", [[-0.002, 0.343, 0.226], [0.055, 0.337, 0.222]], dark, 0.25)
	# gilet chiuso: tre bottoni gialli per parte (y, z del davanti in quel punto)
	for sx: float in [-1.0, 1.0]:
		for bt: Array in [[0.36, -0.134], [0.25, -0.13], [0.14, -0.112]]:
			_box(SPINE, "Bottone", Vector3(0.024, 0.024, 0.02), Vector3(sx * 0.055, bt[0], bt[1]), BRASS)
	for sx: float in [-1.0, 1.0]:
		_box(SPINE, "Taschino", Vector3(0.075, 0.034, 0.022), Vector3(sx * 0.1, 0.085, -0.108), dark, Vector3(0, 0, sx * -9.0))


## Colletto della camicia: un bavero rialzato attorno al collo e due punte che ricadono
## sul petto, sopra il gilet. Più chiaro della camicia.
func _colletto() -> void:
	var c := Color(0.88, 0.84, 0.74)
	_loft(SPINE, "Colletto", [[0.5, 0.215, 0.195, 0.0], [0.548, 0.2, 0.18, 0.0], [0.588, 0.168, 0.152, 0.0]], c, 0.3)
	for sx: float in [-1.0, 1.0]:
		var wing: Array = []
		BodyMesh.loft_between(wing, Vector3(sx * 0.035, 0.575, -0.085), Vector3(sx * 0.105, 0.42, -0.122),
			[[0.0, 0.085, 0.02], [1.0, 0.04, 0.016]], 0.3)
		_add(SPINE, "Punta colletto", wing, c)


## Roba da contadino all'antica: per ora solo la fibbia sulla cintura.
func _contadino() -> void:
	_box(HIPS, "Fibbia", Vector3(0.05, 0.044, 0.014), Vector3(0.0, 0.055, -0.111), BRASS)
	_box(HIPS, "Fibbia vuoto", Vector3(0.026, 0.02, 0.016), Vector3(0.0, 0.055, -0.113), GLASSES)


## Bretelle di cuoio: due strisce dalla cintura sopra le spalle fino alla schiena.
func _bretelle() -> void:
	var c := Color(0.3, 0.2, 0.14)
	for sx: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = [Vector3(sx * 0.075, 0.0, -0.1), Vector3(sx * 0.1, 0.3, -0.133), Vector3(sx * 0.11, 0.47, -0.121),
			Vector3(sx * 0.1, 0.525, -0.085), Vector3(sx * 0.095, 0.54, -0.03), Vector3(sx * 0.095, 0.54, 0.04), Vector3(sx * 0.1, 0.51, 0.098), Vector3(sx * 0.1, 0.45, 0.108), Vector3(sx * 0.095, 0.3, 0.117), Vector3(sx * 0.08, 0.1, 0.103), Vector3(sx * 0.075, 0.02, 0.103)]
		var strap: Array = []
		BodyMesh.sweep(strap, pts, 0.04, 0.026, 0.3)  # un solo pezzo continuo
		_add(SPINE, "Bretella", strap, c)
		_box(SPINE, "Fermaglio", Vector3(0.03, 0.026, 0.016), Vector3(sx * 0.076, 0.015, -0.103), BRASS)
		_box(SPINE, "Fermaglio dietro", Vector3(0.03, 0.026, 0.016), Vector3(sx * 0.075, 0.03, 0.105), BRASS)


## Maniche rimboccate sopra i gomiti, con l'avambraccio nudo.
func _maniche_su(def: NpcDefinition) -> void:
	for side: String in ["L", "R"]:
		var elbow := NodePath("Hips/Spine/Shoulder%s/Elbow%s" % [side, side])
		_loft(elbow, "Risvolto manica", [[-0.052, 0.1, 0.11, -0.004], [-0.115, 0.106, 0.116, -0.004]], def.shirt_color.lightened(0.14), 0.3)
		_loft(elbow, "Avambraccio nudo", [[-0.112, 0.09, 0.096, -0.003], [-0.18, 0.084, 0.09, 0.0], [-0.24, 0.095, 0.1, 0.0]], def.skin_color, 0.3)


## Giacca del pigiama: quattro bottoni bianchi al centro e un taschino sul petto.
func _pigiama() -> void:
	var white := Color(0.92, 0.92, 0.88)
	for bt: Array in [[0.38, -0.121], [0.28, -0.124], [0.18, -0.107], [0.08, -0.098]]:
		_box(SPINE, "Bottone", Vector3(0.022, 0.022, 0.02), Vector3(0.0, bt[0], bt[1]), white)
	_box(SPINE, "Taschino pigiama", Vector3(0.07, 0.075, 0.022), Vector3(-0.1, 0.3, -0.123), Color(0.58, 0.63, 0.74))


## Stivali di cuoio da lavoro: il gambale copre lo stinco fin sotto il ginocchio, col bordo
## rivoltato in cima; la suola resta quella della scarpa.
func _stivali(def: NpcDefinition) -> void:
	var c := def.shoes_color
	for side: String in ["L", "R"]:
		var knee := NodePath("Hips/Leg%s/Knee%s" % [side, side])
		_loft(knee, "Gambale", [[-0.405, 0.128, 0.134], [-0.3, 0.13, 0.14], [-0.17, 0.136, 0.146, 0.004]], c, 0.3)
		_loft(knee, "Bordo stivale", [[-0.165, 0.143, 0.153, 0.004], [-0.2, 0.14, 0.15, 0.004]], c.lightened(0.12), 0.3)
		var ankle := NodePath("Hips/Leg%s/Knee%s/Ankle%s" % [side, side, side])
		_loft(ankle, "Punta stivale", [[-0.015, 0.12, 0.09, -0.006], [-0.06, 0.128, 0.09, -0.012]], c, 0.3)
