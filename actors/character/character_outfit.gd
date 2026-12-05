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
const GARMENTS: Array[StringName] = [&"gonna", &"grembiule", &"gilet", &"sciarpa", &"tonaca", &"camice", &"fascia", &"occhiali"]

const HEAD := ^"Hips/Spine/Head"
const SPINE := ^"Hips/Spine"
const HIPS := ^"Hips"
const GLASSES := Color(0.1, 0.09, 0.08)
const SASH_GREEN := Color(0.2, 0.45, 0.28)
const SASH_RED := Color(0.62, 0.2, 0.2)

var _model: Node3D
var _mats: Dictionary = {}


## Aggiunge al modello quello che dice la scheda. Si può chiamare una volta per modello.
static func apply(model: Node3D, def: NpcDefinition) -> void:
	if model == null or def == null:
		return
	var o := CharacterOutfit.new()
	o._model = model
	o._hair(def.hair_style, def.hair_color)
	o._headwear(def.headwear, def.accent_color)
	for g: StringName in def.outfit:
		o._garment(g, def)


func _mat(color: Color) -> StandardMaterial3D:
	if not _mats.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		_mats[color] = m
	return _mats[color]


## Un pezzo colorato appeso al nodo `at` del modello.
func _box(at: NodePath, label: String, size: Vector3, pos: Vector3, color: Color, rot_deg := Vector3.ZERO) -> void:
	var parent := _model.get_node_or_null(at) as Node3D
	if parent == null:
		return
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.set_meta(&"part", &"face")  # CharacterModel.apply_appearance() non lo ricolora
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)


func _hide_hair() -> void:
	for n: String in ["Capelli", "Nuca"]:
		var mi := _model.get_node_or_null(NodePath(str(HEAD) + "/" + n)) as Node3D
		if mi != null:
			mi.visible = false


func _hair(style: StringName, c: Color) -> void:
	match style:
		&"lunghi":
			_box(HEAD, "Chioma", Vector3(0.236, 0.4, 0.05), Vector3(0, 0.06, 0.115), c)
			for s: float in [-1.0, 1.0]:
				_box(HEAD, "Ciocca", Vector3(0.03, 0.28, 0.2), Vector3(s * 0.123, 0.13, 0.01), c)
		&"crocchia":
			_box(HEAD, "Crocchia", Vector3(0.1, 0.1, 0.1), Vector3(0, 0.34, 0.09), c)
		&"codino":
			_box(HEAD, "Codino", Vector3(0.06, 0.22, 0.06), Vector3(0, 0.15, 0.15), c)
			_box(HEAD, "Laccio", Vector3(0.08, 0.04, 0.08), Vector3(0, 0.27, 0.14), c.darkened(0.3))
		&"calvo":
			_hide_hair()
			for s: float in [-1.0, 1.0]:
				_box(HEAD, "Lato", Vector3(0.025, 0.1, 0.17), Vector3(s * 0.118, 0.12, 0.04), c)
			_box(HEAD, "Nuca bassa", Vector3(0.2, 0.07, 0.03), Vector3(0, 0.1, 0.115), c)


func _headwear(kind: StringName, c: Color) -> void:
	match kind:
		&"coppola":
			_box(HEAD, "Coppola", Vector3(0.25, 0.06, 0.27), Vector3(0, 0.305, 0.0), c)
			_box(HEAD, "Visiera", Vector3(0.2, 0.02, 0.07), Vector3(0, 0.285, -0.14), c.darkened(0.15))
		&"kepi":
			_box(HEAD, "Kepi", Vector3(0.245, 0.1, 0.245), Vector3(0, 0.33, 0.0), c)
			_box(HEAD, "Visiera", Vector3(0.2, 0.015, 0.08), Vector3(0, 0.285, -0.15), Color(0.08, 0.08, 0.1))
			_box(HEAD, "Fregio", Vector3(0.05, 0.04, 0.012), Vector3(0, 0.33, -0.126), Color(0.8, 0.7, 0.3))
		&"lana":
			_box(HEAD, "Berretto", Vector3(0.245, 0.11, 0.245), Vector3(0, 0.325, 0.0), c)
			_box(HEAD, "Risvolto", Vector3(0.255, 0.04, 0.255), Vector3(0, 0.28, 0.0), c.lightened(0.18))
			_box(HEAD, "Pompon", Vector3(0.07, 0.07, 0.07), Vector3(0, 0.42, 0.0), c.lightened(0.18))
		&"cappello":
			_box(HEAD, "Tesa", Vector3(0.36, 0.02, 0.36), Vector3(0, 0.285, 0.0), c)
			_box(HEAD, "Cupola", Vector3(0.23, 0.1, 0.23), Vector3(0, 0.34, 0.0), c)
			_box(HEAD, "Nastro", Vector3(0.235, 0.03, 0.235), Vector3(0, 0.305, 0.0), c.darkened(0.4))


func _garment(kind: StringName, def: NpcDefinition) -> void:
	var c := def.accent_color
	match kind:
		&"gonna":
			_box(HIPS, "Gonna", Vector3(0.4, 0.32, 0.27), Vector3(0, -0.15, 0), c)
		&"grembiule":
			_box(SPINE, "Grembiule alto", Vector3(0.3, 0.3, 0.02), Vector3(0, 0.16, -0.121), c)
			_box(HIPS, "Grembiule basso", Vector3(0.32, 0.38, 0.02), Vector3(0, -0.17, -0.111), c)
		&"gilet":
			_box(SPINE, "Gilet", Vector3(0.396, 0.3, 0.236), Vector3(0, 0.13, 0), c)
		&"sciarpa":
			_box(SPINE, "Sciarpa", Vector3(0.3, 0.07, 0.28), Vector3(0, 0.49, 0), c)
			_box(SPINE, "Capo", Vector3(0.07, 0.26, 0.02), Vector3(0.08, 0.35, -0.131), c)
		&"tonaca":
			_box(HIPS, "Tonaca", Vector3(0.42, 0.74, 0.3), Vector3(0, -0.33, 0), def.shirt_color)
		&"camice":
			_box(HIPS, "Camice", Vector3(0.42, 0.5, 0.3), Vector3(0, -0.2, 0), def.shirt_color)
			_box(SPINE, "Camice alto", Vector3(0.396, 0.5, 0.236), Vector3(0, 0.25, 0), def.shirt_color)
		&"fascia":
			_box(SPINE, "Fascia", Vector3(0.075, 0.5, 0.236), Vector3(0, 0.28, 0), SASH_GREEN, Vector3(0, 0, -38))
			_box(SPINE, "Fascia rossa", Vector3(0.025, 0.5, 0.24), Vector3(0.03, 0.28, 0), SASH_RED, Vector3(0, 0, -38))
		&"occhiali":
			for s: float in [-1.0, 1.0]:
				var x := s * CharacterFace.EYE_X
				var z := CharacterFace.FRONT - 0.009
				_box(HEAD, "Lente alta", Vector3(0.068, 0.008, 0.008), Vector3(x, 0.208, z), GLASSES)
				_box(HEAD, "Lente bassa", Vector3(0.068, 0.008, 0.008), Vector3(x, 0.172, z), GLASSES)
				_box(HEAD, "Lente lato", Vector3(0.008, 0.044, 0.008), Vector3(x - 0.034, 0.19, z), GLASSES)
				_box(HEAD, "Lente lato", Vector3(0.008, 0.044, 0.008), Vector3(x + 0.034, 0.19, z), GLASSES)
			_box(HEAD, "Ponte", Vector3(0.02, 0.008, 0.008), Vector3(0, 0.2, CharacterFace.FRONT - 0.009), GLASSES)
