extends SceneTree
## Genera actors/character/character_model.tscn: un omino low-poly fatto di
## parallelepipedi, con le sue animazioni (AnimationPlayer).
##
## Uso (una tantum, da riga di comando):
##   godot --headless --path . --script res://tools/build_character_model.gd
##
## ATTENZIONE: rigenerare sovrascrive la scena. Se hai ritoccato le animazioni
## nell'editor di Godot, non rilanciare questo script (o rifai i ritocchi).
##
## Convenzioni delle rotazioni (gradi, assi locali, il personaggio guarda verso -Z):
## - gamba/braccio: rotation.x positiva = in avanti
## - ginocchio: negativa = piega (stinco indietro); gomito: positiva = piega
## - schiena/testa: negativa = si china in avanti
## - braccio sinistro: rotation.z negativa = si apre di lato (destro: positiva)

const OUT_PATH := "res://actors/character/character_model.tscn"
const SCRIPT_PATH := "res://actors/character/character_model.gd"
const HIPS_Y := 0.92
## Dal gomito al polso.
const WRIST_Y := 0.23

## Articolazioni animate (percorso relativo alla radice del modello).
const JOINTS: Array[String] = [
	"Hips", "Hips/Spine", "Hips/Spine/Head",
	"Hips/Spine/ShoulderL", "Hips/Spine/ShoulderL/ElbowL", "Hips/Spine/ShoulderL/ElbowL/WristL",
	"Hips/Spine/ShoulderR", "Hips/Spine/ShoulderR/ElbowR", "Hips/Spine/ShoulderR/ElbowR/WristR",
	"Hips/LegL", "Hips/LegL/KneeL", "Hips/LegL/KneeL/AnkleL",
	"Hips/LegR", "Hips/LegR/KneeR", "Hips/LegR/KneeR/AnkleR",
]

var _materials: Dictionary = {}


func _init() -> void:
	var model_root := Node3D.new()
	model_root.name = "CharacterModel"
	model_root.set_script(load(SCRIPT_PATH))
	_build_body(model_root)
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	model_root.add_child(player)
	player.owner = model_root
	var lib := AnimationLibrary.new()
	for anim_name: StringName in ANIMATIONS:
		lib.add_animation(anim_name, _build_animation(ANIMATIONS[anim_name]))
	player.add_animation_library(&"", lib)
	player.autoplay = "fermo"
	var packed := PackedScene.new()
	var err := packed.pack(model_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT_PATH)
	print("Salvato %s: %s" % [OUT_PATH, error_string(err)])
	model_root.free()
	quit(0 if err == OK else 1)


# --- Corpo -------------------------------------------------------------------
# Ogni pezzo è un solido a facce piene: una serie di sezioni (ottagoni ricavati da un
# rettangolo smussato) unite tra loro, così braccia e gambe si assottigliano, il busto
# ha petto e vita, la testa ha mascella e cranio, mani e scarpe hanno la loro forma.
# I pezzi dello stesso colore appesi alla stessa articolazione diventano una sola mesh
# (meno chiamate di disegno). Le misure seguono le vecchie scatole, così le animazioni,
# i punti d'aggancio, il viso (CharacterFace) e i capi (CharacterOutfit) restano al
# loro posto.

const BEVEL_HEAD := 0.16
## Testa, mani e piedi un po' più grandi del vero (stile caricaturale).
const HEAD_SCALE := 1.1
const HAND_SCALE := 1.15
const FOOT_SCALE := 1.08

## mesh in costruzione: nome -> {"parent": Node3D, "part": String, "tris": Array}
var _pieces: Dictionary = {}
var _order: Array[String] = []


func _material(part: String) -> StandardMaterial3D:
	if not _materials.has(part):
		var m := StandardMaterial3D.new()
		m.albedo_color = {
			"skin": Color(0.87, 0.69, 0.56), "shirt": Color(0.36, 0.42, 0.33),
			"pants": Color(0.27, 0.24, 0.22), "hair": Color(0.25, 0.18, 0.12),
			"shoes": Color(0.18, 0.14, 0.11),
		}[part]
		m.roughness = 0.9
		_materials[part] = m
	return _materials[part]


func _joint(parent: Node3D, owner_node: Node, joint_name: String, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.name = joint_name
	j.position = pos
	parent.add_child(j)
	j.owner = owner_node
	return j


## La lista di triangoli della mesh `piece_name` (la crea appesa a `parent`).
## `part` (skin/shirt/pants/hair/shoes) dice quale colore riceve:
## CharacterModel.apply_appearance() lo legge dai metadati.
func _piece(parent: Node3D, piece_name: String, part: String) -> Array:
	if not _pieces.has(piece_name):
		_pieces[piece_name] = {"parent": parent, "part": part, "tris": []}
		_order.append(piece_name)
	return _pieces[piece_name]["tris"]


## Trasforma in mesh i pezzi raccolti, con le normali piatte (facce piene).
func _finish_pieces(owner_node: Node) -> void:
	for piece_name: String in _order:
		var info: Dictionary = _pieces[piece_name]
		var mesh := BodyMesh.to_mesh(info["tris"], _material(info["part"]))
		var mi := MeshInstance3D.new()
		mi.name = piece_name
		mi.mesh = mesh
		mi.set_meta(&"part", info["part"])
		(info["parent"] as Node3D).add_child(mi)
		mi.owner = owner_node


## Ingrandisce i triangoli da `from` in poi attorno a `pivot`.
static func _grow(tris: Array, from: int, pivot: Vector3, factor: float) -> void:
	for i in range(from, tris.size()):
		tris[i] = pivot + ((tris[i] as Vector3) - pivot) * factor


func _build_body(model_root: Node3D) -> void:
	var hips := _joint(model_root, model_root, "Hips", Vector3(0, HIPS_Y, 0))
	BodyMesh.loft_y(_piece(hips, "Bacino", "pants"), [
		[-0.11, 0.30, 0.19, 0.0], [-0.06, 0.335, 0.21, 0.0], [0.03, 0.335, 0.21, 0.0], [0.085, 0.31, 0.195, 0.0]])
	# cintura
	BodyMesh.loft_y(_piece(hips, "Cintura", "shoes"), [[0.035, 0.342, 0.216], [0.075, 0.33, 0.21]], 0.3)

	var spine := _joint(hips, model_root, "Spine", Vector3(0, 0.07, 0))
	BodyMesh.loft_y(_piece(spine, "Busto", "shirt"), [
		[-0.01, 0.31, 0.195, 0.0], [0.12, 0.3, 0.19, 0.0], [0.3, 0.37, 0.235, -0.008],
		[0.43, 0.395, 0.225, -0.002], [0.5, 0.33, 0.19, 0.005], [0.545, 0.17, 0.13, 0.01]])
	# Punto d'aggancio dello zaino indossato (AgentState.SLOT_BACK), dietro la schiena (+Z).
	_joint(spine, model_root, "Schiena", Vector3(0, 0.28, 0.13))

	var head := _joint(spine, model_root, "Head", Vector3(0, 0.52, 0))
	# testa un po' più grande del vero: stile caricaturale (viso e capi la seguono)
	head.scale = Vector3.ONE * HEAD_SCALE
	var skin := _piece(head, "Testa", "skin")
	BodyMesh.loft_y(skin, [[-0.01, 0.1, 0.1, 0.01], [0.06, 0.095, 0.095, 0.012]], 0.3)  # collo
	BodyMesh.loft_y(skin, [
		[0.03, 0.11, 0.11, -0.025], [0.075, 0.18, 0.21, -0.005], [0.13, 0.205, 0.215, 0.0],
		[0.2, 0.215, 0.225, 0.0], [0.26, 0.205, 0.215, 0.003], [0.3, 0.165, 0.175, 0.008],
		[0.318, 0.09, 0.1, 0.01]], BEVEL_HEAD)
	# naso: stretto in alto, sporge in basso
	BodyMesh.loft_y(skin, [[0.118, 0.046, 0.05, -0.128], [0.135, 0.044, 0.05, -0.13], [0.178, 0.028, 0.02, -0.114]], 0.3)
	for sx: float in [-1.0, 1.0]:
		BodyMesh.loft_between(skin, Vector3(sx * 0.1, 0.16, 0.012), Vector3(sx * 0.13, 0.165, 0.02),
			[[0.0, 0.065, 0.045], [1.0, 0.058, 0.04]], 0.3)  # orecchie
	var hair := _piece(head, "Capelli", "hair")
	# calotta: dalla fronte (sopra le sopracciglia) alla cima
	BodyMesh.loft_y(hair, [[0.252, 0.226, 0.236, 0.004], [0.29, 0.21, 0.222, 0.008], [0.322, 0.16, 0.175, 0.012], [0.34, 0.08, 0.09, 0.014]], BEVEL_HEAD)
	# nuca e lati, dietro le orecchie (a parte: sotto un cappello resta, la calotta no)
	BodyMesh.loft_y(_piece(head, "Nuca", "hair"), [[0.095, 0.19, 0.07, 0.088], [0.18, 0.226, 0.13, 0.058], [0.258, 0.228, 0.17, 0.042]], 0.25)

	for side: String in ["L", "R"]:
		var sx := -1.0 if side == "L" else 1.0
		var shoulder := _joint(spine, model_root, "Shoulder" + side, Vector3(0.245 * sx, 0.46, 0))
		BodyMesh.loft_y(_piece(shoulder, "Braccio" + side, "shirt"), [
			[0.035, 0.09, 0.1, 0.0, -0.012 * sx], [-0.01, 0.118, 0.12, 0.0], [-0.08, 0.115, 0.118, 0.0],
			[-0.26, 0.09, 0.095, 0.0], [-0.3, 0.084, 0.09, 0.0]])
		var elbow := _joint(shoulder, model_root, "Elbow" + side, Vector3(0, -0.27, 0))
		var sleeve := _piece(elbow, "Avambraccio" + side, "shirt")
		BodyMesh.loft_y(sleeve, [[0.03, 0.088, 0.093, 0.0], [-0.07, 0.092, 0.1, -0.004], [-0.2, 0.074, 0.08, 0.0]])
		BodyMesh.loft_y(sleeve, [[-0.19, 0.084, 0.09, 0.0], [-0.232, 0.08, 0.086, 0.0]], 0.3)  # polsino
		# mano: piatta verso la coscia (spessa in x, larga in z), dita unite un po' piegate,
		# pollice in avanti. Sta sul polso (WristL/R), che si piega solo negli attrezzi
		# tenuti a due mani (zappa, scure, coltello): le altre animazioni lo lasciano dritto.
		var wrist := _joint(elbow, model_root, "Wrist" + side, Vector3(0, -WRIST_Y, 0))
		var hand := _piece(wrist, "Mano" + side, "skin")
		BodyMesh.loft_y(hand, [
			[-0.228 + WRIST_Y, 0.046, 0.066, 0.0], [-0.255 + WRIST_Y, 0.052, 0.09, -0.006], [-0.3 + WRIST_Y, 0.048, 0.094, -0.008],
			[-0.335 + WRIST_Y, 0.042, 0.088, -0.006], [-0.36 + WRIST_Y, 0.034, 0.072, 0.004]], 0.32)
		BodyMesh.loft_between(hand, Vector3(-sx * 0.008, -0.255 + WRIST_Y, -0.04), Vector3(-sx * 0.016, -0.305 + WRIST_Y, -0.07),
			[[0.0, 0.032, 0.03], [1.0, 0.025, 0.024]], 0.3)
		_grow(hand, 0, Vector3(0, -0.23 + WRIST_Y, 0), HAND_SCALE)
		# Punti d'aggancio degli oggetti in mano: Presa = mano principale (destra),
		# PresaL = mano secondaria (sinistra). Vedi AgentState.SLOT_MAIN / SLOT_OFF.
		_joint(wrist, model_root, "Presa" if side == "R" else "PresaL", BONE_HAND)

		var leg := _joint(hips, model_root, "Leg" + side, Vector3(0.095 * sx, -0.04, 0))
		BodyMesh.loft_y(_piece(leg, "Coscia" + side, "pants"), [
			[0.04, 0.15, 0.17, 0.0], [-0.1, 0.158, 0.165, -0.004], [-0.38, 0.122, 0.13, 0.0], [-0.44, 0.114, 0.12, 0.0]])
		var knee := _joint(leg, model_root, "Knee" + side, Vector3(0, -0.42, 0))
		BodyMesh.loft_y(_piece(knee, "Stinco" + side, "pants"), [
			[0.03, 0.116, 0.122, 0.0], [-0.12, 0.122, 0.135, 0.01], [-0.33, 0.1, 0.106, 0.0], [-0.4, 0.106, 0.112, 0.0]])
		var ankle := _joint(knee, model_root, "Ankle" + side, Vector3(0, -0.41, 0))
		# scarpa: tacco dietro, collo del piede alto, punta che si abbassa
		var foot := _piece(ankle, "Piede" + side, "shoes")
		BodyMesh.loft_z(foot, [
			[0.065, 0.09, 0.07, -0.02], [0.035, 0.108, 0.095, -0.008], [-0.04, 0.115, 0.085, -0.014],
			[-0.12, 0.118, 0.06, -0.026], [-0.175, 0.1, 0.045, -0.033], [-0.195, 0.07, 0.032, -0.039]])
		_grow(foot, 0, Vector3(0, -0.055, 0.03), FOOT_SCALE)
	_finish_pieces(model_root)


# --- Animazioni --------------------------------------------------------------
# Ogni animazione è una lista di pose chiave {"t": secondi, articolazione: Vector3 gradi}.
# "y" = altezza del bacino. Le articolazioni non citate restano a zero, così ogni
# animazione ha le stesse tracce e le transizioni tra animazioni sono pulite.

const J_SPINE := "Hips/Spine"
const J_HEAD := "Hips/Spine/Head"
const J_SH_L := "Hips/Spine/ShoulderL"
const J_EL_L := "Hips/Spine/ShoulderL/ElbowL"
const J_SH_R := "Hips/Spine/ShoulderR"
const J_EL_R := "Hips/Spine/ShoulderR/ElbowR"
const J_WR_L := "Hips/Spine/ShoulderL/ElbowL/WristL"
const J_WR_R := "Hips/Spine/ShoulderR/ElbowR/WristR"
const J_LEG_L := "Hips/LegL"
const J_KNEE_L := "Hips/LegL/KneeL"
const J_ANK_L := "Hips/LegL/KneeL/AnkleL"
const J_LEG_R := "Hips/LegR"
const J_KNEE_R := "Hips/LegR/KneeR"
const J_ANK_R := "Hips/LegR/KneeR/AnkleR"

## Braccia rilassate lungo i fianchi.
const ARMS_REST := {
	J_SH_L: Vector3(3, 0, -7), J_SH_R: Vector3(3, 0, 7),
	J_EL_L: Vector3(16, 0, 0), J_EL_R: Vector3(16, 0, 0),
}

## Posa accovacciata: cosce avanti, ginocchia piegate, busto chino.
const CROUCH := {
	"y": 0.6,
	J_SPINE: Vector3(-25, 0, 0), J_HEAD: Vector3(15, 0, 0),
	J_LEG_L: Vector3(70, 0, -4), J_KNEE_L: Vector3(-105, 0, 0), J_ANK_L: Vector3(35, 0, 0),
	J_LEG_R: Vector3(70, 0, 4), J_KNEE_R: Vector3(-105, 0, 0), J_ANK_R: Vector3(35, 0, 0),
	J_SH_L: Vector3(35, 0, -8), J_SH_R: Vector3(35, 0, 8),
	J_EL_L: Vector3(30, 0, 0), J_EL_R: Vector3(30, 0, 0),
}

var ANIMATIONS: Dictionary = {
	&"fermo": {"length": 3.0, "loop": true, "keys": _idle_keys()},
	&"cammina": {"length": 1.1, "loop": true, "keys": _walk_keys(1.1, 25.0, 45.0, 20.0, 0.03, -4.0)},
	&"corsa": {"length": 0.7, "loop": true, "keys": _walk_keys(0.7, 45.0, 95.0, 45.0, 0.05, -14.0)},
	&"accovacciato": {"length": 2.0, "loop": true, "keys": [
		_pose(0.0, CROUCH), _pose(1.0, CROUCH, {J_SPINE: Vector3(-28, 0, 0)}), _pose(2.0, CROUCH)]},
	&"accovacciato_cammina": {"length": 1.2, "loop": true, "keys": _crouch_walk_keys(1.2)},
	&"salto": {"length": 0.3, "loop": false, "keys": [
		_pose(0.0, ARMS_REST, {J_LEG_L: Vector3(10, 0, 0), J_LEG_R: Vector3(10, 0, 0), J_KNEE_L: Vector3(-20, 0, 0), J_KNEE_R: Vector3(-20, 0, 0)}),
		_pose(0.3, {
			J_SPINE: Vector3(-8, 0, 0),
			J_LEG_L: Vector3(45, 0, 0), J_KNEE_L: Vector3(-80, 0, 0),
			J_LEG_R: Vector3(20, 0, 0), J_KNEE_R: Vector3(-50, 0, 0),
			J_SH_L: Vector3(150, 0, -20), J_SH_R: Vector3(150, 0, 20),
			J_EL_L: Vector3(15, 0, 0), J_EL_R: Vector3(15, 0, 0)})]},
	&"caduta": {"length": 0.8, "loop": true, "keys": [
		_pose(0.0, _fall_pose(0.0)), _pose(0.4, _fall_pose(1.0)), _pose(0.8, _fall_pose(0.0))]},
	&"raccogliere": {"length": 1.0, "loop": false, "keys": _pick_up_keys()},
	# Armeggiare con una serratura (chiave, grimaldello) e forzarla con un attrezzo:
	# in loop, Character li ferma con CharacterModel.stop_action().
	&"armeggiare": {"length": 1.0, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SPINE: Vector3(-12, 0, 0), J_HEAD: Vector3(-10, 0, 0), J_SH_R: Vector3(55, 0, -8), J_EL_R: Vector3(75, 0, 0), J_SH_L: Vector3(50, 0, 10), J_EL_L: Vector3(80, 0, 0)}),
		_pose(0.25, ARMS_REST, {J_SPINE: Vector3(-12, 0, 0), J_HEAD: Vector3(-12, 4, 0), J_SH_R: Vector3(58, 0, -4), J_EL_R: Vector3(68, 0, 0), J_SH_L: Vector3(50, 0, 10), J_EL_L: Vector3(80, 0, 0)}),
		_pose(0.5, ARMS_REST, {J_SPINE: Vector3(-12, 0, 0), J_HEAD: Vector3(-10, 0, 0), J_SH_R: Vector3(52, 0, -12), J_EL_R: Vector3(80, 0, 0), J_SH_L: Vector3(53, 0, 8), J_EL_L: Vector3(76, 0, 0)}),
		_pose(1.0, ARMS_REST, {J_SPINE: Vector3(-12, 0, 0), J_HEAD: Vector3(-10, 0, 0), J_SH_R: Vector3(55, 0, -8), J_EL_R: Vector3(75, 0, 0), J_SH_L: Vector3(50, 0, 10), J_EL_L: Vector3(80, 0, 0)})]},
	&"forzare": {"length": 0.8, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SPINE: Vector3(5, 0, 0), J_SH_R: Vector3(150, 0, -10), J_EL_R: Vector3(30, 0, 0), J_SH_L: Vector3(140, 0, 10), J_EL_L: Vector3(35, 0, 0)}),
		_pose(0.35, ARMS_REST, {J_SPINE: Vector3(-25, 0, 0), J_SH_R: Vector3(60, 0, -5), J_EL_R: Vector3(10, 0, 0), J_SH_L: Vector3(55, 0, 5), J_EL_L: Vector3(12, 0, 0)}),
		_pose(0.8, ARMS_REST, {J_SPINE: Vector3(5, 0, 0), J_SH_R: Vector3(150, 0, -10), J_EL_R: Vector3(30, 0, 0), J_SH_L: Vector3(140, 0, 10), J_EL_L: Vector3(35, 0, 0)})]},
	# --- Attività: animazioni in loop usate dalle azioni (NpcAction.animation) ---
	&"seduto": {"length": 3.0, "loop": true, "keys": [
		_pose(0.0, SIT), _pose(1.5, SIT, {J_SPINE: Vector3(-7, 0, 0), J_HEAD: Vector3(-3, -8, 0)}), _pose(3.0, SIT)]},
	&"seduto_panca": {"length": 3.0, "loop": true, "keys": [
		_pose(0.0, SIT_BENCH), _pose(1.5, SIT_BENCH, {J_SPINE: Vector3(-6, 0, 0), J_HEAD: Vector3(-4, 8, 0)}), _pose(3.0, SIT_BENCH)]},
	&"dormire": {"length": 4.0, "loop": true, "keys": [
		_pose(0.0, LYING), _pose(2.0, LYING, {J_SPINE: Vector3(-3, 0, 0), J_HEAD: Vector3(0, 0, 4)}), _pose(4.0, LYING)]},
	&"bere": {"length": 2.5, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SPINE: Vector3(-10, 0, 0)}),
		_pose(0.7, DRINK_DOWN), _pose(1.1, DRINK_DOWN),
		_pose(1.7, DRINK_UP), _pose(2.1, DRINK_UP, {J_HEAD: Vector3(-15, 0, 0)}),
		_pose(2.5, ARMS_REST, {J_SPINE: Vector3(-10, 0, 0)})]},
	&"lavarsi": {"length": 1.2, "loop": true, "keys": [
		_pose(0.0, WASH), _pose(0.3, WASH, {J_SH_L: Vector3(60, 0, 12), J_EL_L: Vector3(95, 0, 0), J_SH_R: Vector3(45, 0, -15), J_EL_R: Vector3(115, 0, 0)}),
		_pose(0.6, WASH), _pose(0.9, WASH, {J_SH_L: Vector3(45, 0, 15), J_EL_L: Vector3(115, 0, 0), J_SH_R: Vector3(60, 0, -12), J_EL_R: Vector3(95, 0, 0)}),
		_pose(1.2, WASH)]},
	&"estirpare": {"length": 1.6, "loop": true, "keys": [
		_pose(0.0, CROUCH, {J_SPINE: Vector3(-40, 0, 0), J_SH_R: Vector3(75, 0, 6), J_EL_R: Vector3(5, 0, 0)}),
		_pose(0.5, CROUCH, {J_SPINE: Vector3(-42, 0, 0), J_SH_R: Vector3(80, 0, 6), J_EL_R: Vector3(10, 0, 0)}),
		_pose(1.0, CROUCH, {J_SPINE: Vector3(-30, 0, 0), J_SH_R: Vector3(35, 0, 15), J_EL_R: Vector3(70, 0, 0)}),
		_pose(1.6, CROUCH, {J_SPINE: Vector3(-40, 0, 0), J_SH_R: Vector3(75, 0, 6), J_EL_R: Vector3(5, 0, 0)})]},
	&"intagliare": {"length": CARVE_LENGTH, "loop": true, "keys": _carve_keys()},
	&"mangiare": {"length": 2.4, "loop": true, "keys": [
		_pose(0.0, EAT), _pose(0.8, EAT, {J_SH_R: Vector3(40, 0, -15), J_EL_R: Vector3(135, 0, 0), J_HEAD: Vector3(-5, 0, 0)}),
		_pose(1.2, EAT, {J_SH_R: Vector3(40, 0, -15), J_EL_R: Vector3(135, 0, 0), J_HEAD: Vector3(5, 0, 0)}),
		_pose(1.8, EAT), _pose(2.4, EAT)]},
	&"parlare": {"length": 3.0, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SH_R: Vector3(25, 0, 6), J_EL_R: Vector3(70, 0, 0)}),
		_pose(0.7, ARMS_REST, {J_SH_R: Vector3(40, 0, 20), J_EL_R: Vector3(60, 0, 0), J_HEAD: Vector3(-4, 10, 0)}),
		_pose(1.4, ARMS_REST, {J_SH_R: Vector3(20, 0, 6), J_EL_R: Vector3(80, 0, 0), J_SH_L: Vector3(30, 0, -15), J_EL_L: Vector3(60, 0, 0)}),
		_pose(2.2, ARMS_REST, {J_SH_R: Vector3(35, 0, 10), J_EL_R: Vector3(65, 0, 0), J_HEAD: Vector3(3, -8, 0)}),
		_pose(3.0, ARMS_REST, {J_SH_R: Vector3(25, 0, 6), J_EL_R: Vector3(70, 0, 0)})]},
	# --- Vita del paese (scheda 05_vita_npc.md): mestieri, messa, osteria, incontri ---
	&"giocare_carte": {"length": 4.0, "loop": true, "keys": [
		_pose(0.0, CARDS), _pose(0.8, CARDS, {J_SPINE: Vector3(-14, 0, 0), J_SH_R: Vector3(72, 0, -4), J_EL_R: Vector3(22, 0, 0)}),
		_pose(1.2, CARDS, {J_SPINE: Vector3(-14, 0, 0), J_SH_R: Vector3(72, 0, -4), J_EL_R: Vector3(22, 0, 0)}),
		_pose(2.0, CARDS), _pose(3.0, CARDS, {J_HEAD: Vector3(-2, 18, 0)}), _pose(4.0, CARDS)]},
	&"mungere": {"length": 0.8, "loop": true, "keys": [
		_pose(0.0, MILK, {J_SH_L: Vector3(52, 0, 10), J_EL_L: Vector3(12, 0, 0), J_SH_R: Vector3(66, 0, -10), J_EL_R: Vector3(32, 0, 0)}),
		_pose(0.4, MILK, {J_SH_L: Vector3(66, 0, 10), J_EL_L: Vector3(32, 0, 0), J_SH_R: Vector3(52, 0, -10), J_EL_R: Vector3(12, 0, 0)}),
		_pose(0.8, MILK, {J_SH_L: Vector3(52, 0, 10), J_EL_L: Vector3(12, 0, 0), J_SH_R: Vector3(66, 0, -10), J_EL_R: Vector3(32, 0, 0)})]},
	&"cucinare": {"length": 1.6, "loop": true, "keys": [
		_pose(0.0, COOK, {J_SH_R: Vector3(45, 0, -16), J_EL_R: Vector3(72, 0, 0)}),
		_pose(0.4, COOK, {J_SH_R: Vector3(52, 0, -6), J_EL_R: Vector3(62, 0, 0)}),
		_pose(0.8, COOK, {J_SH_R: Vector3(46, 0, 4), J_EL_R: Vector3(72, 0, 0)}),
		_pose(1.2, COOK, {J_SH_R: Vector3(40, 0, -6), J_EL_R: Vector3(82, 0, 0)}),
		_pose(1.6, COOK, {J_SH_R: Vector3(45, 0, -16), J_EL_R: Vector3(72, 0, 0)})]},
	&"servire": {"length": 3.2, "loop": true, "keys": [
		_pose(0.0, SERVE), _pose(0.8, SERVE, {J_SPINE: Vector3(-10, 0, 0), J_SH_R: Vector3(62, 0, -12), J_EL_R: Vector3(40, 0, 0)}),
		_pose(1.6, SERVE, {J_SPINE: Vector3(-10, 0, 0), J_SH_R: Vector3(62, 0, -12), J_EL_R: Vector3(40, 0, 0)}),
		_pose(2.2, SERVE), _pose(2.7, SERVE, {J_SH_L: Vector3(50, 0, 0), J_EL_L: Vector3(35, 0, 0)}),
		_pose(3.2, SERVE)]},
	&"pregare": {"length": 4.0, "loop": true, "keys": [
		_pose(0.0, PRAY), _pose(2.0, PRAY, {J_HEAD: Vector3(28, 0, 0), J_SPINE: Vector3(-5, 0, 0)}), _pose(4.0, PRAY)]},
	&"celebrare": {"length": 6.0, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_HEAD: Vector3(-5, 0, 0), J_SH_L: Vector3(40, 0, -45), J_EL_L: Vector3(20, 0, 0), J_SH_R: Vector3(40, 0, 45), J_EL_R: Vector3(20, 0, 0)}),
		_pose(1.5, ARMS_REST, {J_HEAD: Vector3(-12, 0, 0), J_SH_L: Vector3(75, 0, -40), J_EL_L: Vector3(15, 0, 0), J_SH_R: Vector3(75, 0, 40), J_EL_R: Vector3(15, 0, 0)}),
		_pose(3.0, PRAY), _pose(4.5, PRAY),
		_pose(6.0, ARMS_REST, {J_HEAD: Vector3(-5, 0, 0), J_SH_L: Vector3(40, 0, -45), J_EL_L: Vector3(20, 0, 0), J_SH_R: Vector3(40, 0, 45), J_EL_R: Vector3(20, 0, 0)})]},
	&"zappare": {"length": HOE_LENGTH, "loop": true, "keys": _hoe_keys()},
	&"spaccare_legna": {"length": SPLIT_LENGTH, "loop": true, "keys": _split_keys()},
	&"leggere": {"length": 5.0, "loop": true, "keys": [
		_pose(0.0, READ), _pose(2.5, READ, {J_HEAD: Vector3(22, 4, 0)}), _pose(3.0, READ),
		_pose(3.4, READ, {J_SH_R: Vector3(52, 0, -2), J_EL_R: Vector3(70, 0, 0)}), _pose(3.9, READ), _pose(5.0, READ)]},
	&"scrivere": {"length": 1.2, "loop": true, "keys": [
		_pose(0.0, TYPE, {J_EL_L: Vector3(50, 0, 0), J_EL_R: Vector3(60, 0, 0)}),
		_pose(0.3, TYPE, {J_EL_L: Vector3(60, 0, 0), J_EL_R: Vector3(50, 0, 0)}),
		_pose(0.6, TYPE, {J_EL_L: Vector3(52, 0, 0), J_EL_R: Vector3(62, 0, 0), J_HEAD: Vector3(10, 6, 0)}),
		_pose(0.9, TYPE, {J_EL_L: Vector3(60, 0, 0), J_EL_R: Vector3(50, 0, 0)}),
		_pose(1.2, TYPE, {J_EL_L: Vector3(50, 0, 0), J_EL_R: Vector3(60, 0, 0)})]},
	&"portatile": {"length": 1.4, "loop": true, "keys": [
		_pose(0.0, LAPTOP, {J_EL_L: Vector3(40, 0, 0), J_EL_R: Vector3(46, 0, 0)}),
		_pose(0.35, LAPTOP, {J_EL_L: Vector3(46, 0, 0), J_EL_R: Vector3(40, 0, 0)}),
		_pose(0.7, LAPTOP, {J_EL_L: Vector3(41, 0, 0), J_EL_R: Vector3(47, 0, 0), J_HEAD: Vector3(18, 5, 0)}),
		_pose(1.05, LAPTOP, {J_EL_L: Vector3(46, 0, 0), J_EL_R: Vector3(40, 0, 0)}),
		_pose(1.4, LAPTOP, {J_EL_L: Vector3(40, 0, 0), J_EL_R: Vector3(46, 0, 0)})]},
	&"fotografare": {"length": 3.5, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SH_L: Vector3(40, 0, 18), J_EL_L: Vector3(80, 0, 0), J_SH_R: Vector3(40, 0, -18), J_EL_R: Vector3(80, 0, 0)}),
		_pose(0.8, PHOTO), _pose(1.6, PHOTO, {J_HEAD: Vector3(0, 0, 6)}), _pose(2.0, PHOTO),
		_pose(2.6, ARMS_REST, {J_SH_L: Vector3(40, 0, 18), J_EL_L: Vector3(80, 0, 0), J_SH_R: Vector3(40, 0, -18), J_EL_R: Vector3(80, 0, 0), J_HEAD: Vector3(-3, 25, 0)}),
		_pose(3.5, ARMS_REST, {J_SH_L: Vector3(40, 0, 18), J_EL_L: Vector3(80, 0, 0), J_SH_R: Vector3(40, 0, -18), J_EL_R: Vector3(80, 0, 0)})]},
	&"suonare_campana": {"length": 1.2, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_HEAD: Vector3(-15, 0, 0), J_SH_L: Vector3(160, 0, 5), J_EL_L: Vector3(10, 0, 0), J_SH_R: Vector3(160, 0, -5), J_EL_R: Vector3(10, 0, 0)}),
		_pose(0.6, ARMS_REST, {"y": HIPS_Y - 0.08, J_SPINE: Vector3(-10, 0, 0), J_LEG_L: Vector3(20, 0, 0), J_KNEE_L: Vector3(-35, 0, 0), J_LEG_R: Vector3(20, 0, 0), J_KNEE_R: Vector3(-35, 0, 0), J_ANK_L: Vector3(15, 0, 0), J_ANK_R: Vector3(15, 0, 0), J_SH_L: Vector3(70, 0, 5), J_EL_L: Vector3(30, 0, 0), J_SH_R: Vector3(70, 0, -5), J_EL_R: Vector3(30, 0, 0)}),
		_pose(1.2, ARMS_REST, {J_HEAD: Vector3(-15, 0, 0), J_SH_L: Vector3(160, 0, 5), J_EL_L: Vector3(10, 0, 0), J_SH_R: Vector3(160, 0, -5), J_EL_R: Vector3(10, 0, 0)})]},
	&"mangiare_seduto": {"length": 2.4, "loop": true, "keys": [
		_pose(0.0, TABLE), _pose(0.8, TABLE, {J_SH_R: Vector3(40, 0, -15), J_EL_R: Vector3(135, 0, 0), J_HEAD: Vector3(2, 0, 0)}),
		_pose(1.2, TABLE, {J_SH_R: Vector3(40, 0, -15), J_EL_R: Vector3(135, 0, 0), J_HEAD: Vector3(6, 0, 0)}),
		_pose(1.8, TABLE), _pose(2.4, TABLE)]},
	&"bere_seduto": {"length": 3.0, "loop": true, "keys": [
		_pose(0.0, TABLE), _pose(0.9, TABLE, {J_SH_R: Vector3(42, 0, -14), J_EL_R: Vector3(128, 0, 0), J_HEAD: Vector3(-15, 0, 0)}),
		_pose(1.5, TABLE, {J_SH_R: Vector3(42, 0, -14), J_EL_R: Vector3(128, 0, 0), J_HEAD: Vector3(-18, 0, 0)}),
		_pose(2.2, TABLE), _pose(3.0, TABLE, {J_HEAD: Vector3(0, 12, 0)})]},
	# fumare in piedi: la mano alla bocca, una boccata, il fumo verso l'alto (scheda 16)
	&"fumare": {"length": 3.2, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SH_R: Vector3(18, 0, -10), J_EL_R: Vector3(75, 0, 0)}),
		_pose(0.9, ARMS_REST, {J_SH_R: Vector3(42, 0, -16), J_EL_R: Vector3(132, 0, 0)}),
		_pose(1.5, ARMS_REST, {J_SH_R: Vector3(42, 0, -16), J_EL_R: Vector3(132, 0, 0), J_HEAD: Vector3(3, 0, 0)}),
		_pose(2.2, ARMS_REST, {J_SH_R: Vector3(18, 0, -10), J_EL_R: Vector3(75, 0, 0), J_HEAD: Vector3(-16, 0, 0)}),
		_pose(3.2, ARMS_REST, {J_SH_R: Vector3(18, 0, -10), J_EL_R: Vector3(75, 0, 0)})]},
	&"salutare": {"length": 0.8, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_HEAD: Vector3(-3, 0, 0), J_SH_R: Vector3(140, 0, 15), J_EL_R: Vector3(35, 0, 0)}),
		_pose(0.4, ARMS_REST, {J_HEAD: Vector3(-3, 0, 0), J_SH_R: Vector3(140, 0, 38), J_EL_R: Vector3(20, 0, 0)}),
		_pose(0.8, ARMS_REST, {J_HEAD: Vector3(-3, 0, 0), J_SH_R: Vector3(140, 0, 15), J_EL_R: Vector3(35, 0, 0)})]},
	&"chiamare_aiuto": {"length": 0.9, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_HEAD: Vector3(-12, 0, 0), J_SH_L: Vector3(165, 0, -30), J_EL_L: Vector3(10, 0, 0), J_SH_R: Vector3(165, 0, 30), J_EL_R: Vector3(10, 0, 0)}),
		_pose(0.45, ARMS_REST, {J_HEAD: Vector3(-12, 0, 0), J_SH_L: Vector3(165, 0, 5), J_EL_L: Vector3(10, 0, 0), J_SH_R: Vector3(165, 0, -5), J_EL_R: Vector3(10, 0, 0)}),
		_pose(0.9, ARMS_REST, {J_HEAD: Vector3(-12, 0, 0), J_SH_L: Vector3(165, 0, -30), J_EL_L: Vector3(10, 0, 0), J_SH_R: Vector3(165, 0, 30), J_EL_R: Vector3(10, 0, 0)})]},
	# pipì all'aperto (scheda 17): in piedi, gambe un po' larghe, mani davanti, testa che si
	# guarda attorno; ogni tanto la testa all'indietro, di sollievo
	&"orinare": {"length": 3.0, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_LEG_L: Vector3(0, 0, -6), J_LEG_R: Vector3(0, 0, 6), J_SH_L: Vector3(28, 0, 14), J_EL_L: Vector3(55, 0, 0), J_SH_R: Vector3(28, 0, -14), J_EL_R: Vector3(55, 0, 0), J_HEAD: Vector3(14, 0, 0)}),
		_pose(1.0, ARMS_REST, {J_LEG_L: Vector3(0, 0, -6), J_LEG_R: Vector3(0, 0, 6), J_SH_L: Vector3(28, 0, 14), J_EL_L: Vector3(55, 0, 0), J_SH_R: Vector3(28, 0, -14), J_EL_R: Vector3(55, 0, 0), J_HEAD: Vector3(4, 40, 0)}),
		_pose(2.0, ARMS_REST, {J_LEG_L: Vector3(0, 0, -6), J_LEG_R: Vector3(0, 0, 6), J_SH_L: Vector3(28, 0, 14), J_EL_L: Vector3(55, 0, 0), J_SH_R: Vector3(28, 0, -14), J_EL_R: Vector3(55, 0, 0), J_HEAD: Vector3(-18, 0, 0)}),
		_pose(3.0, ARMS_REST, {J_LEG_L: Vector3(0, 0, -6), J_LEG_R: Vector3(0, 0, 6), J_SH_L: Vector3(28, 0, 14), J_EL_L: Vector3(55, 0, 0), J_SH_R: Vector3(28, 0, -14), J_EL_R: Vector3(55, 0, 0), J_HEAD: Vector3(14, 0, 0)})]},
	# --- Rissa (CombatRules): pugno con la preparazione che si vede, colpo incassato, a terra ---
	&"pugno": {"length": 0.6, "loop": false, "keys": [
		_pose(0.0, GUARD),
		_pose(0.3, GUARD, {J_SPINE: Vector3(-4, 18, 0), J_SH_R: Vector3(35, 0, -25), J_EL_R: Vector3(135, 0, 0)}),
		_pose(0.4, GUARD, {J_SPINE: Vector3(-10, -22, 0), J_SH_R: Vector3(92, 0, -4), J_EL_R: Vector3(4, 0, 0)}),
		_pose(0.6, GUARD)]},
	&"colpito": {"length": 0.35, "loop": false, "keys": [
		_pose(0.0, ARMS_REST),
		_pose(0.1, ARMS_REST, {J_SPINE: Vector3(16, 0, 0), J_HEAD: Vector3(14, 0, 0), J_SH_L: Vector3(20, 0, -30), J_SH_R: Vector3(20, 0, 30)}),
		_pose(0.35, ARMS_REST)]},
	# guardia alzata (BlockRules): braccia davanti al viso, l'arma di traverso
	&"parare": {"length": 1.2, "loop": true, "keys": [
		_pose(0.0, GUARD, {J_SPINE: Vector3(-8, 0, 0), J_SH_R: Vector3(105, 0, -30), J_EL_R: Vector3(95, 0, 0), J_SH_L: Vector3(95, 0, 20), J_EL_L: Vector3(120, 0, 0), J_HEAD: Vector3(8, 0, 0)}),
		_pose(0.6, GUARD, {J_SPINE: Vector3(-10, 0, 0), J_SH_R: Vector3(108, 0, -30), J_EL_R: Vector3(95, 0, 0), J_SH_L: Vector3(98, 0, 20), J_EL_L: Vector3(120, 0, 0), J_HEAD: Vector3(10, 0, 0)}),
		_pose(1.2, GUARD, {J_SPINE: Vector3(-8, 0, 0), J_SH_R: Vector3(105, 0, -30), J_EL_R: Vector3(95, 0, 0), J_SH_L: Vector3(95, 0, 20), J_EL_L: Vector3(120, 0, 0), J_HEAD: Vector3(8, 0, 0)})]},
	# --- Armi da fuoco: pistola puntata a braccia tese, e lo sparo con il rinculo ---
	&"mirare_arma": {"length": 2.0, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, AIM_POSE),
		_pose(1.0, ARMS_REST, AIM_POSE.merged({J_SH_R: Vector3(88, 0, -5), J_SH_L: Vector3(82, 0, 21), J_HEAD: Vector3(-4, -4, 0)}, true)),
		_pose(2.0, ARMS_REST, AIM_POSE)]},
	&"sparare": {"length": 0.35, "loop": false, "keys": [
		_pose(0.0, ARMS_REST, AIM_POSE),
		_pose(0.05, ARMS_REST, AIM_POSE.merged({J_SPINE: Vector3(-10, -14, 0), J_SH_R: Vector3(108, 0, -6), J_SH_L: Vector3(100, 0, 20), J_EL_R: Vector3(30, 0, 0), J_EL_L: Vector3(48, 0, 0), J_HEAD: Vector3(6, -4, 0)}, true)),
		_pose(0.35, ARMS_REST, AIM_POSE)]},
	# --- Colpi per zona (CharacterCombat): la parte colpita scatta, poi torna ---
	&"colpito_testa": {"length": 0.45, "loop": false, "keys": [
		_pose(0.0, ARMS_REST),
		_pose(0.07, ARMS_REST, {J_HEAD: Vector3(32, 8, 0), J_SPINE: Vector3(14, 0, 0), J_SH_L: Vector3(25, 0, -35), J_SH_R: Vector3(25, 0, 35), J_EL_L: Vector3(40, 0, 0), J_EL_R: Vector3(40, 0, 0), J_KNEE_L: Vector3(-12, 0, 0), J_KNEE_R: Vector3(-12, 0, 0), "y": HIPS_Y - 0.03}),
		_pose(0.2, ARMS_REST, {J_HEAD: Vector3(18, -6, 0), J_SPINE: Vector3(8, 0, 0), J_SH_L: Vector3(15, 0, -15), J_SH_R: Vector3(15, 0, 15)}),
		_pose(0.45, ARMS_REST)]},
	&"colpito_busto": {"length": 0.5, "loop": false, "keys": [
		_pose(0.0, ARMS_REST),
		_pose(0.09, ARMS_REST, {J_SPINE: Vector3(-30, 0, 0), J_HEAD: Vector3(12, 0, 0), J_SH_L: Vector3(45, 0, 10), J_SH_R: Vector3(45, 0, -10), J_EL_L: Vector3(95, 0, 0), J_EL_R: Vector3(95, 0, 0),
			J_LEG_L: Vector3(18, 0, 0), J_KNEE_L: Vector3(-28, 0, 0), J_LEG_R: Vector3(14, 0, 0), J_KNEE_R: Vector3(-24, 0, 0), "y": HIPS_Y - 0.07}),
		_pose(0.28, ARMS_REST, {J_SPINE: Vector3(-16, 0, 0), J_SH_L: Vector3(30, 0, 8), J_SH_R: Vector3(30, 0, -8), J_EL_L: Vector3(70, 0, 0), J_EL_R: Vector3(70, 0, 0), "y": HIPS_Y - 0.03}),
		_pose(0.5, ARMS_REST)]},
	&"colpito_braccio_dx": {"length": 0.45, "loop": false, "keys": _arm_hit_keys(true)},
	&"colpito_braccio_sx": {"length": 0.45, "loop": false, "keys": _arm_hit_keys(false)},
	&"colpito_gamba_dx": {"length": 0.7, "loop": false, "keys": _leg_hit_keys(true)},
	&"colpito_gamba_sx": {"length": 0.7, "loop": false, "keys": _leg_hit_keys(false)},
	# crollare a terra (moribondo, svenuto): le ginocchia cedono, si siede, va giù di schiena
	&"crollare": {"length": 1.0, "loop": false, "keys": [
		_pose(0.0, ARMS_REST),
		_pose(0.22, ARMS_REST, {"y": 0.68, J_SPINE: Vector3(-22, 0, 0), J_HEAD: Vector3(18, 0, 0), J_LEG_L: Vector3(45, 0, -6), J_KNEE_L: Vector3(-85, 0, 0), J_LEG_R: Vector3(40, 0, 6), J_KNEE_R: Vector3(-80, 0, 0), J_SH_L: Vector3(25, 0, -20), J_SH_R: Vector3(25, 0, 20), J_EL_L: Vector3(40, 0, 0), J_EL_R: Vector3(40, 0, 0)}),
		_pose(0.5, ARMS_REST, {"y": 0.36, "hips_rot": Vector3(20, 0, 0), J_SPINE: Vector3(-10, 0, 0), J_HEAD: Vector3(10, 0, 0), J_LEG_L: Vector3(75, 0, -8), J_KNEE_L: Vector3(-120, 0, 0), J_LEG_R: Vector3(70, 0, 8), J_KNEE_R: Vector3(-110, 0, 0), J_SH_L: Vector3(20, 0, -40), J_SH_R: Vector3(20, 0, 40)}),
		_pose(0.78, ARMS_REST, {"y": 0.2, "hips_rot": Vector3(65, 0, 0), J_HEAD: Vector3(-12, 14, 0), J_LEG_L: Vector3(40, 0, -10), J_KNEE_L: Vector3(-60, 0, 0), J_LEG_R: Vector3(35, 0, 8), J_KNEE_R: Vector3(-50, 0, 0), J_SH_L: Vector3(5, 0, -60), J_SH_R: Vector3(10, 0, 55)}),
		_pose(1.0, KNOCKED_DOWN)]},
	# moribondo a terra: una mano sulla ferita, la testa che si gira, un ginocchio che si alza
	&"agonia": {"length": 3.2, "loop": true, "keys": [
		_pose(0.0, KNOCKED_DOWN, {J_SH_R: Vector3(55, 0, 12), J_EL_R: Vector3(105, 0, 0), J_HEAD: Vector3(-8, 20, 0)}),
		_pose(1.0, KNOCKED_DOWN, {J_SH_R: Vector3(60, 0, 10), J_EL_R: Vector3(110, 0, 0), J_HEAD: Vector3(-14, -12, 0), J_LEG_L: Vector3(32, 0, -10), J_KNEE_L: Vector3(-55, 0, 0), J_SPINE: Vector3(6, 0, 4)}),
		_pose(2.1, KNOCKED_DOWN, {J_SH_R: Vector3(52, 0, 14), J_EL_R: Vector3(100, 0, 0), J_SH_L: Vector3(20, 0, -50), J_HEAD: Vector3(-4, 30, 0), J_LEG_L: Vector3(12, 0, -10), J_KNEE_L: Vector3(-20, 0, 0)}),
		_pose(3.2, KNOCKED_DOWN, {J_SH_R: Vector3(55, 0, 12), J_EL_R: Vector3(105, 0, 0), J_HEAD: Vector3(-8, 20, 0)})]},
	# morti: un attimo di reazione, poi il fantoccio (Ragdoll) prende il corpo da quella posa
	&"morte_testa": {"length": 0.3, "loop": false, "keys": [
		_pose(0.0, ARMS_REST),
		_pose(0.1, ARMS_REST, {J_HEAD: Vector3(48, 0, 0), J_SPINE: Vector3(22, 0, 0), J_SH_L: Vector3(35, 0, -50), J_SH_R: Vector3(35, 0, 50), J_EL_L: Vector3(30, 0, 0), J_EL_R: Vector3(30, 0, 0), J_KNEE_L: Vector3(-20, 0, 0), J_KNEE_R: Vector3(-20, 0, 0), "y": HIPS_Y - 0.06}),
		_pose(0.3, ARMS_REST, {J_HEAD: Vector3(40, 0, 0), J_SPINE: Vector3(28, 0, 0), J_SH_L: Vector3(20, 0, -30), J_SH_R: Vector3(20, 0, 30), J_LEG_L: Vector3(10, 0, 0), J_KNEE_L: Vector3(-45, 0, 0), J_LEG_R: Vector3(14, 0, 0), J_KNEE_R: Vector3(-50, 0, 0), "y": HIPS_Y - 0.18})]},
	&"morte_busto": {"length": 0.75, "loop": false, "keys": [
		_pose(0.0, ARMS_REST),
		_pose(0.18, ARMS_REST, {J_SPINE: Vector3(-30, 0, 0), J_HEAD: Vector3(14, 0, 0), J_SH_L: Vector3(50, 0, 10), J_SH_R: Vector3(50, 0, -10), J_EL_L: Vector3(110, 0, 0), J_EL_R: Vector3(110, 0, 0), J_LEG_L: Vector3(20, 0, 0), J_KNEE_L: Vector3(-35, 0, 0), J_LEG_R: Vector3(16, 0, 0), J_KNEE_R: Vector3(-30, 0, 0), "y": HIPS_Y - 0.1}),
		_pose(0.5, ARMS_REST, {J_SPINE: Vector3(-24, 0, 0), J_HEAD: Vector3(-10, 0, 0), J_SH_L: Vector3(40, 0, 6), J_SH_R: Vector3(40, 0, -6), J_EL_L: Vector3(90, 0, 0), J_EL_R: Vector3(90, 0, 0), J_LEG_L: Vector3(0, 0, -4), J_KNEE_L: Vector3(-90, 0, 0), J_ANK_L: Vector3(40, 0, 0), J_LEG_R: Vector3(0, 0, 4), J_KNEE_R: Vector3(-90, 0, 0), J_ANK_R: Vector3(40, 0, 0), "y": 0.5}),
		_pose(0.75, ARMS_REST, {J_SPINE: Vector3(-38, 0, 0), J_HEAD: Vector3(-20, 0, 0), J_SH_L: Vector3(20, 0, 10), J_SH_R: Vector3(20, 0, -10), J_EL_L: Vector3(40, 0, 0), J_EL_R: Vector3(40, 0, 0), J_LEG_L: Vector3(0, 0, -4), J_KNEE_L: Vector3(-90, 0, 0), J_ANK_L: Vector3(40, 0, 0), J_LEG_R: Vector3(0, 0, 4), J_KNEE_R: Vector3(-90, 0, 0), J_ANK_R: Vector3(40, 0, 0), "y": 0.47})]},
	&"morte_gamba_dx": {"length": 0.4, "loop": false, "keys": _leg_hit_keys(true, true)},
	&"morte_gamba_sx": {"length": 0.4, "loop": false, "keys": _leg_hit_keys(false, true)},
	# --- Ferite (Wounds): zoppicare sulla gamba ferita, strisciare con le gambe che non reggono ---
	&"zoppica_dx": {"length": 1.4, "loop": true, "keys": _limp_keys(1.4, true)},
	&"zoppica_sx": {"length": 1.4, "loop": true, "keys": _limp_keys(1.4, false)},
	&"strisciare": {"length": 1.6, "loop": true, "keys": _crawl_keys(1.6)},
	# a terra a pancia in giù ma sveglio: la testa su, un braccio avanti, respira a fatica
	&"a_terra_sveglio": {"length": 3.0, "loop": true, "keys": [
		_pose(0.0, PRONE), _pose(1.5, PRONE, {"y": PRONE["y"] + 0.015, J_HEAD: Vector3(52, 8, 0), J_SPINE: Vector3(14, 0, 0)}), _pose(3.0, PRONE)]},
	&"a_terra": {"length": 4.0, "loop": true, "keys": [
		_pose(0.0, KNOCKED_DOWN), _pose(2.0, KNOCKED_DOWN, {J_HEAD: Vector3(-8, 34, 0)}), _pose(4.0, KNOCKED_DOWN)]},
	&"guardarsi_intorno": {"length": 6.0, "loop": true, "keys": [
		_pose(0.0, ARMS_REST), _pose(1.5, ARMS_REST, {J_HEAD: Vector3(0, 45, 0), J_SPINE: Vector3(0, 10, 0)}),
		_pose(3.0, ARMS_REST), _pose(4.5, ARMS_REST, {J_HEAD: Vector3(-8, -45, 0), J_SPINE: Vector3(0, -10, 0)}),
		_pose(6.0, ARMS_REST)]},
	# gesti di reazione (scheda 25, R5). Mani alzate davanti a un'arma puntata: braccia su,
	# gomiti appena piegati, un tremito
	&"mani_alzate": {"length": 0.6, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SPINE: Vector3(4, 0, 0), J_HEAD: Vector3(-4, 0, 0), J_SH_L: Vector3(165, 0, -22), J_EL_L: Vector3(28, 0, 0), J_SH_R: Vector3(165, 0, 22), J_EL_R: Vector3(28, 0, 0)}),
		_pose(0.3, ARMS_REST, {J_SPINE: Vector3(5, 0, 0), J_HEAD: Vector3(-6, 0, 0), J_SH_L: Vector3(168, 0, -26), J_EL_L: Vector3(22, 0, 0), J_SH_R: Vector3(162, 0, 26), J_EL_R: Vector3(32, 0, 0)}),
		_pose(0.6, ARMS_REST, {J_SPINE: Vector3(4, 0, 0), J_HEAD: Vector3(-4, 0, 0), J_SH_L: Vector3(165, 0, -22), J_EL_L: Vector3(28, 0, 0), J_SH_R: Vector3(165, 0, 22), J_EL_R: Vector3(28, 0, 0)})]},
	# indicare: il braccio destro teso in avanti, due colpetti ("là!")
	&"indicare": {"length": 1.2, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {J_SPINE: Vector3(-4, 0, 0), J_HEAD: Vector3(-2, 0, 0), J_SH_R: Vector3(86, 0, 4), J_EL_R: Vector3(6, 0, 0)}),
		_pose(0.3, ARMS_REST, {J_SPINE: Vector3(-6, 0, 0), J_HEAD: Vector3(-2, 0, 0), J_SH_R: Vector3(94, 0, 4), J_EL_R: Vector3(2, 0, 0)}),
		_pose(0.6, ARMS_REST, {J_SPINE: Vector3(-4, 0, 0), J_HEAD: Vector3(-2, 0, 0), J_SH_R: Vector3(86, 0, 4), J_EL_R: Vector3(6, 0, 0)}),
		_pose(0.9, ARMS_REST, {J_SPINE: Vector3(-6, 0, 0), J_HEAD: Vector3(-2, 0, 0), J_SH_R: Vector3(94, 0, 4), J_EL_R: Vector3(2, 0, 0)}),
		_pose(1.2, ARMS_REST, {J_SPINE: Vector3(-4, 0, 0), J_HEAD: Vector3(-2, 0, 0), J_SH_R: Vector3(86, 0, 4), J_EL_R: Vector3(6, 0, 0)})]},
	# coprirsi: uno sparo, uno scoppio. Si china, ginocchia piegate, mani sopra la testa
	&"coprirsi": {"length": 0.8, "loop": true, "keys": [
		_pose(0.0, ARMS_REST, {"y": HIPS_Y - 0.1, J_SPINE: Vector3(-32, 0, 0), J_HEAD: Vector3(-22, 0, 0), J_SH_L: Vector3(150, 0, -12), J_EL_L: Vector3(115, 0, 0), J_SH_R: Vector3(150, 0, 12), J_EL_R: Vector3(115, 0, 0),
			J_LEG_L: Vector3(32, 0, 0), J_KNEE_L: Vector3(-60, 0, 0), J_ANK_L: Vector3(28, 0, 0), J_LEG_R: Vector3(32, 0, 0), J_KNEE_R: Vector3(-60, 0, 0), J_ANK_R: Vector3(28, 0, 0)}),
		_pose(0.4, ARMS_REST, {"y": HIPS_Y - 0.11, J_SPINE: Vector3(-35, 0, 0), J_HEAD: Vector3(-24, 0, 0), J_SH_L: Vector3(152, 0, -10), J_EL_L: Vector3(118, 0, 0), J_SH_R: Vector3(152, 0, 10), J_EL_R: Vector3(118, 0, 0),
			J_LEG_L: Vector3(33, 0, 0), J_KNEE_L: Vector3(-62, 0, 0), J_ANK_L: Vector3(29, 0, 0), J_LEG_R: Vector3(33, 0, 0), J_KNEE_R: Vector3(-62, 0, 0), J_ANK_R: Vector3(29, 0, 0)}),
		_pose(0.8, ARMS_REST, {"y": HIPS_Y - 0.1, J_SPINE: Vector3(-32, 0, 0), J_HEAD: Vector3(-22, 0, 0), J_SH_L: Vector3(150, 0, -12), J_EL_L: Vector3(115, 0, 0), J_SH_R: Vector3(150, 0, 12), J_EL_R: Vector3(115, 0, 0),
			J_LEG_L: Vector3(32, 0, 0), J_KNEE_L: Vector3(-60, 0, 0), J_ANK_L: Vector3(28, 0, 0), J_LEG_R: Vector3(32, 0, 0), J_KNEE_R: Vector3(-60, 0, 0), J_ANK_R: Vector3(28, 0, 0)})]},
}

## Seduto su una panca o una sedia (seduta a ~0,46 m): cosce in avanti, stinchi giù.
const SIT_BENCH := {
	"y": 0.55,
	J_SPINE: Vector3(-3, 0, 0),
	J_LEG_L: Vector3(88, 0, -4), J_KNEE_L: Vector3(-85, 0, 0),
	J_LEG_R: Vector3(88, 0, 4), J_KNEE_R: Vector3(-85, 0, 0),
	J_SH_L: Vector3(30, 0, -5), J_SH_R: Vector3(30, 0, 5),
	J_EL_L: Vector3(50, 0, 0), J_EL_R: Vector3(50, 0, 0),
}

## Seduto al tavolo con le carte in mano sinistra; la destra cala la carta.
const CARDS := {
	"y": 0.55,
	J_SPINE: Vector3(-6, 0, 0), J_HEAD: Vector3(12, 0, 0),
	J_LEG_L: Vector3(88, 0, -4), J_KNEE_L: Vector3(-85, 0, 0),
	J_LEG_R: Vector3(88, 0, 4), J_KNEE_R: Vector3(-85, 0, 0),
	J_SH_L: Vector3(50, 0, 15), J_EL_L: Vector3(90, 0, 0),
	J_SH_R: Vector3(45, 0, -10), J_EL_R: Vector3(85, 0, 0),
}

## Sullo sgabello basso accanto alla mucca, chino, mani sotto.
const MILK := {
	"y": 0.38,
	J_SPINE: Vector3(-30, 0, 0), J_HEAD: Vector3(20, 0, 0),
	J_LEG_L: Vector3(105, 0, -12), J_KNEE_L: Vector3(-115, 0, 0), J_ANK_L: Vector3(20, 0, 0),
	J_LEG_R: Vector3(105, 0, 12), J_KNEE_R: Vector3(-115, 0, 0), J_ANK_R: Vector3(20, 0, 0),
}

## In piedi ai fornelli: la sinistra tiene la pentola, la destra mescola.
const COOK := {
	J_SPINE: Vector3(-12, 0, 0), J_HEAD: Vector3(20, 0, 0),
	J_SH_L: Vector3(40, 0, 10), J_EL_L: Vector3(60, 0, 0),
}

## Dietro il banco: la sinistra tiene il bicchiere, la destra la bottiglia.
const SERVE := {
	J_SPINE: Vector3(-4, 0, 0), J_HEAD: Vector3(10, 0, 0),
	J_SH_L: Vector3(45, 0, 15), J_EL_L: Vector3(70, 0, 0),
	J_SH_R: Vector3(40, 0, -5), J_EL_R: Vector3(80, 0, 0),
}

## Mani giunte davanti al petto, testa china.
const PRAY := {
	J_HEAD: Vector3(18, 0, 0),
	J_SH_L: Vector3(30, 0, 25), J_EL_L: Vector3(110, 0, 0),
	J_SH_R: Vector3(30, 0, -25), J_EL_R: Vector3(110, 0, 0),
}

## Gambe divaricate per un attrezzo a due mani (zappa, accetta).
## Seduto col libro tenuto a due mani.
const READ := {
	"y": 0.55,
	J_SPINE: Vector3(-5, 0, 0), J_HEAD: Vector3(25, 0, 0),
	J_LEG_L: Vector3(88, 0, -4), J_KNEE_L: Vector3(-85, 0, 0),
	J_LEG_R: Vector3(88, 0, 4), J_KNEE_R: Vector3(-85, 0, 0),
	J_SH_L: Vector3(45, 0, 15), J_EL_L: Vector3(85, 0, 0),
	J_SH_R: Vector3(45, 0, -15), J_EL_R: Vector3(85, 0, 0),
}

## Seduto al tavolo con le mani sulla tastiera.
const TYPE := {
	"y": 0.55,
	J_SPINE: Vector3(-8, 0, 0), J_HEAD: Vector3(15, 0, 0),
	J_LEG_L: Vector3(88, 0, -4), J_KNEE_L: Vector3(-85, 0, 0),
	J_LEG_R: Vector3(88, 0, 4), J_KNEE_R: Vector3(-85, 0, 0),
	J_SH_L: Vector3(55, 0, 8), J_SH_R: Vector3(55, 0, -8),
}

## Seduto sulla panchina col portatile sulle ginocchia: braccia basse, testa china sullo schermo.
const LAPTOP := {
	"y": 0.55,
	J_SPINE: Vector3(-8, 0, 0), J_HEAD: Vector3(22, 0, 0),
	J_LEG_L: Vector3(88, 0, -4), J_KNEE_L: Vector3(-85, 0, 0),
	J_LEG_R: Vector3(88, 0, 4), J_KNEE_R: Vector3(-85, 0, 0),
	J_SH_L: Vector3(8, 0, 6), J_SH_R: Vector3(8, 0, -6),
}

## In piedi con la macchina fotografica davanti agli occhi.
const PHOTO := {
	J_SPINE: Vector3(-5, 0, 0),
	J_LEG_L: Vector3(10, 0, -4), J_KNEE_L: Vector3(-8, 0, 0),
	J_SH_L: Vector3(70, 0, 20), J_EL_L: Vector3(110, 0, 0),
	J_SH_R: Vector3(70, 0, -20), J_EL_R: Vector3(110, 0, 0),
}

## Seduto a tavola: la sinistra appoggiata, la destra sul piatto o sul bicchiere.
const TABLE := {
	"y": 0.55,
	J_SPINE: Vector3(-6, 0, 0), J_HEAD: Vector3(10, 0, 0),
	J_LEG_L: Vector3(88, 0, -4), J_KNEE_L: Vector3(-85, 0, 0),
	J_LEG_R: Vector3(88, 0, 4), J_KNEE_R: Vector3(-85, 0, 0),
	J_SH_L: Vector3(50, 0, 10), J_EL_L: Vector3(60, 0, 0),
	J_SH_R: Vector3(55, 0, -5), J_EL_R: Vector3(60, 0, 0),
}

## Seduto per terra con le ginocchia alzate e le braccia sulle ginocchia.
const SIT := {
	"y": 0.13,
	J_SPINE: Vector3(-5, 0, 0),
	J_LEG_L: Vector3(120, 0, -10), J_KNEE_L: Vector3(-80, 0, 0), J_ANK_L: Vector3(-30, 0, 0),
	J_LEG_R: Vector3(120, 0, 10), J_KNEE_R: Vector3(-80, 0, 0), J_ANK_R: Vector3(-30, 0, 0),
	J_SH_L: Vector3(45, 0, -5), J_SH_R: Vector3(45, 0, 5),
	J_EL_L: Vector3(35, 0, 0), J_EL_R: Vector3(35, 0, 0),
}

## Seduto sul ceppo al banco (seduta a ~0,45 m, come SIT_BENCH), chino sul legno,
## le mani avanti sopra il piano del banco.
const CARVE := {
	"y": 0.55,
	J_SPINE: Vector3(-15, 0, 0), J_HEAD: Vector3(25, 0, 0),
	J_LEG_L: Vector3(88, 0, -6), J_KNEE_L: Vector3(-85, 0, 0),
	J_LEG_R: Vector3(88, 0, 6), J_KNEE_R: Vector3(-85, 0, 0),
	J_SH_L: Vector3(55, 0, 18), J_EL_L: Vector3(70, 0, 0),
	J_SH_R: Vector3(55, 0, -15), J_EL_R: Vector3(55, 0, 0),
}


## Seduto, una mano tiene il piatto, l'altra va alla bocca.
const EAT := {
	"y": 0.13,
	J_SPINE: Vector3(-8, 0, 0), J_HEAD: Vector3(10, 0, 0),
	J_LEG_L: Vector3(120, 0, -10), J_KNEE_L: Vector3(-80, 0, 0), J_ANK_L: Vector3(-30, 0, 0),
	J_LEG_R: Vector3(120, 0, 10), J_KNEE_R: Vector3(-80, 0, 0), J_ANK_R: Vector3(-30, 0, 0),
	J_SH_L: Vector3(35, 0, 15), J_EL_L: Vector3(80, 0, 0),
	J_SH_R: Vector3(45, 0, -5), J_EL_R: Vector3(70, 0, 0),
}

## In guardia: pugni alzati davanti al mento.
## Braccia tese verso il bersaglio, busto un po' girato: la mano destra regge, la sinistra sostiene.
const AIM_POSE := {
	J_SPINE: Vector3(-2, -12, 0), J_HEAD: Vector3(-3, 6, 0),
	J_SH_R: Vector3(90, 0, -5), J_EL_R: Vector3(6, 0, 0),
	J_SH_L: Vector3(80, 0, 20), J_EL_L: Vector3(28, 0, 0),
	J_LEG_L: Vector3(6, 0, 0), J_KNEE_L: Vector3(-6, 0, 0),
}

const GUARD := {
	J_SPINE: Vector3(-4, 0, 0),
	J_SH_L: Vector3(60, 0, 12), J_EL_L: Vector3(115, 0, 0),
	J_SH_R: Vector3(55, 0, -12), J_EL_R: Vector3(120, 0, 0),
	J_LEG_L: Vector3(8, 0, 0), J_KNEE_L: Vector3(-10, 0, 0),
}

## Lungo disteso a terra dopo una rissa: braccia aperte, testa girata.
const KNOCKED_DOWN := {
	"y": 0.12, "hips_rot": Vector3(90, 0, 0),
	J_HEAD: Vector3(-8, 28, 0),
	J_SH_L: Vector3(0, 0, -70), J_SH_R: Vector3(10, 0, 55),
	J_EL_L: Vector3(25, 0, 0), J_EL_R: Vector3(40, 0, 0),
	J_LEG_L: Vector3(0, 0, -12), J_LEG_R: Vector3(15, 0, 6), J_KNEE_R: Vector3(-30, 0, 0),
	J_ANK_L: Vector3(-60, 0, 0), J_ANK_R: Vector3(-50, 0, 0),
}

## A pancia in giù (il bacino ruota di −90°), sveglio: testa alzata, gomiti a terra.
const PRONE := {
	"y": 0.16, "hips_rot": Vector3(-90, 0, 0),
	J_SPINE: Vector3(10, 0, 0), J_HEAD: Vector3(45, 0, 0),
	J_SH_L: Vector3(150, 0, -18), J_EL_L: Vector3(60, 0, 0),
	J_SH_R: Vector3(140, 0, 18), J_EL_R: Vector3(70, 0, 0),
	J_LEG_L: Vector3(0, 0, -6), J_KNEE_L: Vector3(-8, 0, 0), J_ANK_L: Vector3(20, 0, 0),
	J_LEG_R: Vector3(0, 0, 6), J_KNEE_R: Vector3(-4, 0, 0), J_ANK_R: Vector3(20, 0, 0),
}

## Sdraiato sulla schiena (il bacino ruota di 90°), braccia lungo i fianchi.
const LYING := {
	"y": 0.12, "hips_rot": Vector3(90, 0, 0),
	J_HEAD: Vector3(-10, 0, 0),
	J_SH_L: Vector3(0, 0, -8), J_SH_R: Vector3(0, 0, 8),
	J_EL_L: Vector3(10, 0, 0), J_EL_R: Vector3(10, 0, 0),
	J_LEG_L: Vector3(0, 0, -3), J_LEG_R: Vector3(0, 0, 3),
	J_ANK_L: Vector3(-60, 0, 0), J_ANK_R: Vector3(-60, 0, 0),
}

## Chino sulla fontana, mani a coppa verso l'acqua...
const DRINK_DOWN := {
	"y": HIPS_Y - 0.03,
	J_SPINE: Vector3(-45, 0, 0), J_HEAD: Vector3(10, 0, 0),
	J_LEG_L: Vector3(10, 0, 0), J_KNEE_L: Vector3(-15, 0, 0),
	J_LEG_R: Vector3(-5, 0, 0), J_KNEE_R: Vector3(-5, 0, 0),
	J_SH_L: Vector3(55, 0, 12), J_SH_R: Vector3(55, 0, -12),
	J_EL_L: Vector3(30, 0, 0), J_EL_R: Vector3(30, 0, 0),
}

## ...e poi le mani alla bocca.
const DRINK_UP := {
	J_SPINE: Vector3(-15, 0, 0), J_HEAD: Vector3(-5, 0, 0),
	J_SH_L: Vector3(40, 0, 15), J_SH_R: Vector3(40, 0, -15),
	J_EL_L: Vector3(120, 0, 0), J_EL_R: Vector3(120, 0, 0),
}

## Chino sul lavabo, mani al viso.
const WASH := {
	"y": HIPS_Y - 0.02,
	J_SPINE: Vector3(-35, 0, 0), J_HEAD: Vector3(5, 0, 0),
	J_LEG_L: Vector3(8, 0, 0), J_KNEE_L: Vector3(-10, 0, 0),
	J_SH_L: Vector3(52, 0, 14), J_SH_R: Vector3(52, 0, -14),
	J_EL_L: Vector3(105, 0, 0), J_EL_R: Vector3(105, 0, 0),
}


static func _pose(t: float, base: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var p := base.duplicate()
	p.merge(extra, true)
	p["t"] = t
	return p


static func _idle_keys() -> Array:
	var a := _pose(0.0, ARMS_REST, {J_SPINE: Vector3(0, 0, 0)})
	var b := _pose(1.5, ARMS_REST, {
		"y": HIPS_Y - 0.005, J_SPINE: Vector3(-2, 0, 0), J_HEAD: Vector3(-3, 6, 0),
		J_SH_L: Vector3(2, 0, -6), J_SH_R: Vector3(2, 0, 6)})
	var c := _pose(3.0, ARMS_REST, {J_SPINE: Vector3(0, 0, 0)})
	return [a, b, c]


## Ciclo del passo: `swing` ampiezza delle gambe, `knee` piega massima del
## ginocchio in fase di volo, `arm` oscillazione delle braccia, `bob` saliscendi.
static func _walk_keys(length: float, swing: float, knee: float, arm: float, bob: float, lean: float) -> Array:
	var keys: Array = []
	# Fasi della gamba sinistra; la destra è sfasata di mezzo ciclo.
	var leg := [swing, 0.0, -swing, 0.0]
	var kn := [-5.0, -12.0, -18.0, -knee]
	var ank := [-10.0, 0.0, 15.0, 10.0]
	var elbow := 15.0 + arm * 0.8
	for i in 5:
		var l := i % 4
		var r := (i + 2) % 4
		keys.append({
			"t": length * i / 4.0,
			"y": HIPS_Y - bob if l % 2 == 0 else HIPS_Y,
			J_SPINE: Vector3(lean, 0, 0),
			J_HEAD: Vector3(-lean * 0.5, 0, 0),
			J_LEG_L: Vector3(leg[l], 0, 0), J_KNEE_L: Vector3(kn[l], 0, 0), J_ANK_L: Vector3(ank[l], 0, 0),
			J_LEG_R: Vector3(leg[r], 0, 0), J_KNEE_R: Vector3(kn[r], 0, 0), J_ANK_R: Vector3(ank[r], 0, 0),
			# Braccia opposte alle gambe.
			J_SH_L: Vector3(-leg[l] / swing * arm, 0, -5), J_SH_R: Vector3(-leg[r] / swing * arm, 0, 5),
			J_EL_L: Vector3(elbow, 0, 0), J_EL_R: Vector3(elbow, 0, 0),
		})
	return keys


## Colpo a un braccio: il braccio scatta indietro e fuori, il busto si torce da quella parte.
static func _arm_hit_keys(right: bool) -> Array:
	var s := 1.0 if right else -1.0
	var sh := J_SH_R if right else J_SH_L
	var el := J_EL_R if right else J_EL_L
	return [
		_pose(0.0, ARMS_REST),
		_pose(0.07, ARMS_REST, {sh: Vector3(-40, 0, 45.0 * s), el: Vector3(10, 0, 0), J_SPINE: Vector3(4, -22.0 * s, 0), J_HEAD: Vector3(6, 18.0 * s, 0)}),
		_pose(0.22, ARMS_REST, {sh: Vector3(-10, 0, 20.0 * s), el: Vector3(60, 0, 0), J_SPINE: Vector3(0, -10.0 * s, 0), J_HEAD: Vector3(4, 22.0 * s, 0)}),
		_pose(0.45, ARMS_REST),
	]


## Colpo a una gamba: il ginocchio cede e va quasi a terra, le braccia si aprono per
## tenersi su; poi si rialza. `fatal` = resta giù (morte: poi il fantoccio).
static func _leg_hit_keys(right: bool, fatal := false) -> Array:
	var s := 1.0 if right else -1.0
	var leg := J_LEG_R if right else J_LEG_L
	var knee := J_KNEE_R if right else J_KNEE_L
	var other_leg := J_LEG_L if right else J_LEG_R
	var other_knee := J_KNEE_L if right else J_KNEE_R
	var down := {"y": HIPS_Y - 0.32, leg: Vector3(-5, 0, 6.0 * s), knee: Vector3(-95, 0, 0), other_leg: Vector3(48, 0, -4.0 * s), other_knee: Vector3(-62, 0, 0),
		J_SPINE: Vector3(-14, 0, -10.0 * s), J_HEAD: Vector3(10, 0, 6.0 * s), J_SH_L: Vector3(35, 0, -40), J_SH_R: Vector3(35, 0, 40), J_EL_L: Vector3(25, 0, 0), J_EL_R: Vector3(25, 0, 0)}
	if fatal:
		var deeper := down.duplicate()
		deeper["y"] = HIPS_Y - 0.42
		deeper[J_SPINE] = Vector3(-24, 0, -18.0 * s)
		return [_pose(0.0, ARMS_REST), _pose(0.15, ARMS_REST, down), _pose(0.4, ARMS_REST, deeper)]
	return [
		_pose(0.0, ARMS_REST),
		_pose(0.12, ARMS_REST, down),
		_pose(0.32, ARMS_REST, down),
		_pose(0.7, ARMS_REST),
	]


## Zoppicare: la gamba ferita (`right_bad` = la destra) resta rigida e fa un passo
## corto, il corpo ci cade sopra e si inclina da quella parte, l'altra gamba fa il passo
## lungo per scaricarla in fretta; la mano dalla parte ferita tiene la coscia.
static func _limp_keys(length: float, right_bad: bool) -> Array:
	var s := 1.0 if right_bad else -1.0  # verso dell'inclinazione e del braccio
	var bad_leg := J_LEG_R if right_bad else J_LEG_L
	var bad_knee := J_KNEE_R if right_bad else J_KNEE_L
	var good_leg := J_LEG_L if right_bad else J_LEG_R
	var good_knee := J_KNEE_L if right_bad else J_KNEE_R
	var bad_sh := J_SH_R if right_bad else J_SH_L
	var bad_el := J_EL_R if right_bad else J_EL_L
	var good_sh := J_SH_L if right_bad else J_SH_R
	var phases := [
		# t, y, gamba ferita, ginocchio ferito, gamba sana, ginocchio sano, inclinazione
		[0.0, HIPS_Y - 0.02, 14.0, -8.0, -22.0, -10.0, 0.0],
		[0.3, HIPS_Y - 0.08, 0.0, -3.0, 8.0, -45.0, -9.0],   # tutto il peso sulla gamba ferita: cede
		[0.55, HIPS_Y, -10.0, -5.0, 28.0, -8.0, 2.0],       # passo lungo della sana
		[0.8, HIPS_Y - 0.01, 4.0, -14.0, 0.0, -6.0, 3.0],   # la ferita trascinata avanti, larga
		[1.0, HIPS_Y - 0.02, 14.0, -8.0, -22.0, -10.0, 0.0],
	]
	var keys: Array = []
	for ph: Array in phases:
		var lean: float = ph[6] * s
		keys.append(_pose(length * float(ph[0]), ARMS_REST, {
			"y": ph[1],
			J_SPINE: Vector3(-8, 0, lean), J_HEAD: Vector3(4, 0, -lean * 0.6),
			bad_leg: Vector3(ph[2], 0, 7.0 * s), bad_knee: Vector3(ph[3], 0, 0),
			good_leg: Vector3(ph[4], 0, -2.0 * s), good_knee: Vector3(ph[5], 0, 0),
			bad_sh: Vector3(-12, 0, 6.0 * s), bad_el: Vector3(35, 0, 0),
			good_sh: Vector3(-float(ph[4]) * 0.7, 0, -14.0 * s),
		}))
	return keys


## Strisciare a pancia in giù: un braccio avanti a terra e l'altro che tira, a turno;
## le gambe trascinate, la sana che spinge un poco.
static func _crawl_keys(length: float) -> Array:
	var keys: Array = []
	for i in 5:
		var left_reach := i % 2 == 0
		var reach := Vector3(172, 0, 0)
		var pull := Vector3(112, 0, 0)
		keys.append(_pose(length * i / 4.0, PRONE, {
			"y": PRONE["y"] + (0.02 if i % 2 == 1 else 0.0),
			"hips_rot": Vector3(-90, 0, 5.0 if left_reach else -5.0),
			J_SPINE: Vector3(12, 6.0 if left_reach else -6.0, 0),
			J_HEAD: Vector3(48, -6.0 if left_reach else 6.0, 0),
			J_SH_L: (reach if left_reach else pull) + Vector3(0, 0, -16), J_EL_L: Vector3(15 if left_reach else 85, 0, 0),
			J_SH_R: (pull if left_reach else reach) + Vector3(0, 0, 16), J_EL_R: Vector3(85 if left_reach else 15, 0, 0),
			J_LEG_L: Vector3(-6.0 if left_reach else 14.0, 0, -6), J_KNEE_L: Vector3(-6.0 if left_reach else -40.0, 0, 0),
		}))
	return keys


static func _crouch_walk_keys(length: float) -> Array:
	var keys: Array = []
	var leg := [85.0, 70.0, 55.0, 70.0]
	var kn := [-100.0, -115.0, -95.0, -120.0]
	for i in 5:
		var l := i % 4
		var r := (i + 2) % 4
		keys.append(_pose(length * i / 4.0, CROUCH, {
			"y": 0.6 if l % 2 == 0 else 0.62,
			J_LEG_L: Vector3(leg[l], 0, -4), J_KNEE_L: Vector3(kn[l], 0, 0),
			J_LEG_R: Vector3(leg[r], 0, 4), J_KNEE_R: Vector3(kn[r], 0, 0),
			J_SH_L: Vector3(35.0 - (leg[l] - 70.0), 0, -8), J_SH_R: Vector3(35.0 - (leg[r] - 70.0), 0, 8),
		}))
	return keys


static func _fall_pose(k: float) -> Dictionary:
	return {
		J_SPINE: Vector3(-5, 0, 0),
		J_LEG_L: Vector3(25 + 10 * k, 0, -3), J_KNEE_L: Vector3(-35 - 10 * k, 0, 0),
		J_LEG_R: Vector3(15 - 5 * k, 0, 3), J_KNEE_R: Vector3(-25, 0, 0),
		J_SH_L: Vector3(20, 0, -55 - 10 * k), J_SH_R: Vector3(20, 0, 55 + 10 * k),
		J_EL_L: Vector3(20, 0, 0), J_EL_R: Vector3(20, 0, 0),
	}


## Si china, allunga la mano destra a terra (a 0,45 s afferra), la porta al petto e si rialza.
static func _pick_up_keys() -> Array:
	var down := {
		"y": 0.64,
		J_SPINE: Vector3(-50, 0, 0), J_HEAD: Vector3(20, 0, 0),
		J_LEG_L: Vector3(55, 0, -6), J_KNEE_L: Vector3(-95, 0, 0), J_ANK_L: Vector3(40, 0, 0),
		J_LEG_R: Vector3(75, 0, 6), J_KNEE_R: Vector3(-110, 0, 0), J_ANK_R: Vector3(35, 0, 0),
		J_SH_L: Vector3(20, 0, -10), J_EL_L: Vector3(30, 0, 0),
		J_SH_R: Vector3(55, 0, 8), J_EL_R: Vector3(5, 0, 0),
	}
	return [
		_pose(0.0, ARMS_REST),
		_pose(0.4, down),
		_pose(0.5, down, {J_SH_R: Vector3(50, 0, 8), J_EL_R: Vector3(25, 0, 0)}),
		_pose(0.75, down, {"y": 0.8, J_SPINE: Vector3(-20, 0, 0), J_HEAD: Vector3(5, 0, 0),
			J_LEG_L: Vector3(25, 0, -3), J_KNEE_L: Vector3(-45, 0, 0), J_ANK_L: Vector3(15, 0, 0),
			J_LEG_R: Vector3(30, 0, 3), J_KNEE_R: Vector3(-50, 0, 0), J_ANK_R: Vector3(15, 0, 0),
			J_SH_R: Vector3(40, 0, 10), J_EL_R: Vector3(100, 0, 0)}),
		_pose(1.0, ARMS_REST),
	]


func _build_animation(def: Dictionary) -> Animation:
	var anim := Animation.new()
	anim.length = def["length"]
	anim.loop_mode = Animation.LOOP_LINEAR if def["loop"] else Animation.LOOP_NONE
	var keys: Array = def["keys"]
	# Altezza del bacino.
	var t_pos := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t_pos, NodePath("Hips:position"))
	anim.track_set_interpolation_type(t_pos, Animation.INTERPOLATION_CUBIC)
	for k: Dictionary in keys:
		anim.track_insert_key(t_pos, k["t"], Vector3(0, k.get("y", HIPS_Y), 0))
	# Rotazione del bacino (serve per sdraiarsi).
	var t_rot := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t_rot, NodePath("Hips:rotation"))
	anim.track_set_interpolation_type(t_rot, Animation.INTERPOLATION_CUBIC)
	for k: Dictionary in keys:
		var r: Vector3 = k.get("hips_rot", Vector3.ZERO)
		anim.track_insert_key(t_rot, k["t"], Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))
	# Rotazioni delle altre articolazioni.
	for joint in JOINTS:
		if joint == "Hips":
			continue
		var t := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(t, NodePath(joint + ":rotation"))
		anim.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
		for k: Dictionary in keys:
			var deg: Vector3 = k.get(joint, Vector3.ZERO)
			anim.track_insert_key(t, k["t"], Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z)))
	return anim


# --- Lavori con l'attrezzo in mano: cinematica inversa al momento di generare ----------
# Per zappare, spaccare la legna e intagliare non si scrivono gli angoli delle braccia a
# occhio: si dice dove deve stare la mano destra e dove punta il manico, e lo script trova
# spalla e gomito che ci arrivano (il modello non ha polso). L'attrezzo sta nella mano
# destra come dice PropModels; la mano sinistra va poi a stringere il manico nel punto
# giusto. Le pose si campionano fitte (KEY_STEP), così tra una chiave e l'altra le mani
# non si staccano dal manico.

const KEY_STEP := 0.1
## Mezza larghezza e mezza profondità del busto, e lo spessore del braccio (metri).
const TORSO_HALF := Vector2(0.19, 0.12)
const ARM_RADIUS := 0.055
const BONE_SPINE := Vector3(0, 0.07, 0)
const BONE_UPPER := Vector3(0, -0.27, 0)
## Dal polso alla presa (il palmo).
const BONE_HAND := Vector3(0, -0.3 + WRIST_Y, -0.03)
const BONE_WRIST := Vector3(0, -WRIST_Y, 0)


static func _basis_deg(d: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(d.x), deg_to_rad(d.y), deg_to_rad(d.z)))


## Dove sta la spalla (lato "L" o "R") nello spazio del modello, con la posa del busto.
static func _shoulder_xf(pose: Dictionary, side: String) -> Transform3D:
	var sx := -1.0 if side == "L" else 1.0
	var t := Transform3D(_basis_deg(pose.get("hips_rot", Vector3.ZERO)), Vector3(0, pose.get("y", HIPS_Y), 0))
	t = t * Transform3D(_basis_deg(pose.get(J_SPINE, Vector3.ZERO)), BONE_SPINE)
	return t * Transform3D(Basis.IDENTITY, Vector3(0.245 * sx, 0.46, 0))


## La presa della mano (Presa / PresaL) con spalla, gomito e polso dati.
static func _hand_xf(shoulder: Transform3D, sh: Vector3, el: float, wr: Vector3 = Vector3.ZERO) -> Transform3D:
	var t := shoulder * Transform3D(_basis_deg(sh), Vector3.ZERO)
	t = t * Transform3D(_basis_deg(Vector3(el, 0, 0)), BONE_UPPER)
	t = t * Transform3D(_basis_deg(wr), BONE_WRIST)
	return t * Transform3D(Basis.IDENTITY, BONE_HAND)


## Le sette rotazioni di un braccio (spalla xyz, gomito, polso xyz) come Array di float.
static func _arm_q(pose: Dictionary, side: String) -> Array:
	var sh: Vector3 = pose.get(J_SH_L if side == "L" else J_SH_R, Vector3(40, 0, 0))
	var el: Vector3 = pose.get(J_EL_L if side == "L" else J_EL_R, Vector3(40, 0, 0))
	var wr: Vector3 = pose.get(J_WR_L if side == "L" else J_WR_R, Vector3.ZERO)
	return [sh.x, sh.y, sh.z, el.x, wr.x, wr.y, wr.z]


static func _set_arm(pose: Dictionary, side: String, q: Array) -> void:
	pose[J_SH_L if side == "L" else J_SH_R] = Vector3(q[0], q[1], q[2])
	pose[J_EL_L if side == "L" else J_EL_R] = Vector3(q[3], 0, 0)
	pose[J_WR_L if side == "L" else J_WR_R] = Vector3(q[4], q[5], q[6])


static func _arm_hand(pose: Dictionary, side: String) -> Transform3D:
	var q := _arm_q(pose, side)
	return _hand_xf(_shoulder_xf(pose, side), Vector3(q[0], q[1], q[2]), q[3], Vector3(q[4], q[5], q[6]))


## Quanto è lontana dalla meta una posa del braccio: posizione della mano, verso del manico
## (−Z della presa, dove punta il pollice), gomito nei limiti e lontano dal busto.
static func _arm_cost(shoulder: Transform3D, sx: float, q: Array, goal: Dictionary) -> float:
	var sh := Vector3(q[0], q[1], q[2])
	var el: float = q[3]
	var hand := _hand_xf(shoulder, sh, el, Vector3(q[4], q[5], q[6]))
	var c := (hand.origin - (goal["pos"] as Vector3)).length_squared() * 4000.0
	var dir: Vector3 = goal.get("dir", Vector3.ZERO)
	if dir != Vector3.ZERO:
		c += float(goal.get("w", 1.0)) * (1.0 - (-hand.basis.z).normalized().dot(dir.normalized()))
	# la lama dell'attrezzo (+X della presa) verso dove cala il colpo
	var blade: Vector3 = goal.get("blade", Vector3.ZERO)
	if blade != Vector3.ZERO:
		c += 1.5 * (1.0 - hand.basis.x.normalized().dot(blade.normalized()))
	var fingers: Vector3 = goal.get("fingers", Vector3.ZERO)
	if fingers != Vector3.ZERO:
		c += 0.5 * (1.0 - (-hand.basis.y).normalized().dot(fingers.normalized()))
	c += _over(el, 0.0, 145.0) * 0.01
	# polso: piega avanti e indietro, di lato poco, e l'avambraccio che ruota
	c += _over(float(q[4]), -70.0, 70.0) * 0.01 + _over(float(q[5]), -80.0, 80.0) * 0.01 + _over(float(q[6]), -35.0, 35.0) * 0.01
	c += (pow(float(q[4]), 2) + pow(float(q[5]), 2) * 0.5 + pow(float(q[6]), 2)) * 0.000004
	# il gomito resta fuori dal busto
	var elbow := shoulder * Transform3D(_basis_deg(sh), Vector3.ZERO) * BONE_UPPER
	var inward := 0.1 - elbow.x * sx
	if inward > 0.0:
		c += inward * inward * 300.0
	# il braccio non entra nel busto: punti lungo braccio e avambraccio, nello spazio della
	# schiena, fuori da un'ellisse grande come il busto (più lo spessore del braccio)
	var to_spine := shoulder.affine_inverse()
	var spine_off := Vector3(0.245 * sx, 0.46, 0)
	var upper := shoulder * Transform3D(_basis_deg(sh), Vector3.ZERO)
	var fore := upper * Transform3D(_basis_deg(Vector3(el, 0, 0)), BONE_UPPER)
	var samples: Array[Vector3] = [upper * (BONE_UPPER * 0.6), elbow, fore * (BONE_WRIST * 0.5), fore * BONE_WRIST, hand.origin]
	for point: Vector3 in samples:
		var lp := to_spine * point + spine_off
		if lp.y < -0.05 or lp.y > 0.52:
			continue
		var inside := pow(lp.x / (TORSO_HALF.x + ARM_RADIUS), 2) + pow(lp.z / (TORSO_HALF.y + ARM_RADIUS), 2)
		if inside < 1.0:
			c += pow(1.0 - sqrt(inside), 2) * 40.0
	# e non va dietro la schiena (nel verso del busto)
	var back := (shoulder.affine_inverse() * elbow).z - 0.02
	if back > 0.0:
		c += back * back * 400.0
	# e sta in basso: un gomito alzato sopra la linea spalla-mano sembra un'ala
	var lift := elbow.y - (shoulder.origin.y + hand.origin.y) * 0.5 + 0.02
	if lift > 0.0:
		c += lift * lift * 60.0
	var start: Array = goal["seed"]
	for i in 4:
		c += pow(float(q[i]) - float(start[i]), 2) * 0.000004
	return c


## Quanto un valore esce dai limiti, al quadrato.
static func _over(v: float, lo: float, hi: float) -> float:
	if v < lo:
		return (lo - v) * (lo - v)
	if v > hi:
		return (v - hi) * (v - hi)
	return 0.0


## Spalla e gomito che portano la mano alla meta: ricerca a passi che si dimezzano,
## partendo dalla soluzione precedente (così il movimento è continuo).
static func _solve_arm(pose: Dictionary, side: String, goal: Dictionary) -> Array:
	var shoulder := _shoulder_xf(pose, side)
	var sx := -1.0 if side == "L" else 1.0
	var result: Array = []
	var result_c := INF
	# due partenze: la soluzione di prima (movimento continuo) e la posa scritta a mano
	for start: Array in [goal["seed"], _arm_q(pose, side)]:
		var best: Array = start.duplicate()
		var best_c := _arm_cost(shoulder, sx, best, goal)
		var step := 24.0
		while step > 0.05:
			var improved := false
			for i in best.size():
				for s: float in [-1.0, 1.0]:
					var q := best.duplicate()
					q[i] = float(q[i]) + s * step
					var c := _arm_cost(shoulder, sx, q, goal)
					if c < best_c:
						best_c = c
						best = q
						improved = true
			if not improved:
				step *= 0.5
		if best_c < result_c:
			result_c = best_c
			result = best
	return result


## La meta della mano destra di una chiave, nello spazio del modello (vuota se non c'è).
static func _right_goal(key: Dictionary, pose: Dictionary) -> Dictionary:
	if key.has("right"):
		var r: Dictionary = key["right"]
		return {"pos": r["pos"], "dir": r["dir"], "w": r.get("w", 1.0)}
	if key.has("right_on_left"):
		var la := _arm_hand(pose, "L")
		var o: Dictionary = key["right_on_left"]
		# la posizione segue la mano sinistra, il verso della lama è nello spazio del modello
		return {"pos": la * (o["pos"] as Vector3), "dir": o["dir"], "w": o.get("w", 1.0)}
	return {}


static func _lerp_pose(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key: Variant in a:
		if key == "t" or not b.has(key):
			continue
		var va: Variant = a[key]
		var vb: Variant = b[key]
		if va is Vector3 or va is float:
			out[key] = lerp(va, vb, k)
	return out


## Le chiavi fitte di un lavoro: `keys` sono pose a mano con "t", il busto e le gambe in
## "pose", la meta della mano destra in "right" ({"pos", "dir", "w"} nello spazio del
## modello) o in "right_on_left" (nello spazio della presa sinistra: lavorare su quello
## che tiene la sinistra), e "left_grip": il punto del manico (in metri lungo l'attrezzo,
## dalla sua origine) dove stringe la mano sinistra. `prop` è l'oggetto in mano destra.
## Altezza del bacino che tiene a terra il piede più basso, con le gambe come sono nella
## posa: chi piega le ginocchia si abbassa, ma i piedi non affondano né si staccano.
static func _grounded_y(pose: Dictionary) -> float:
	var hips := Transform3D(_basis_deg(pose.get("hips_rot", Vector3.ZERO)), Vector3.ZERO)
	var lowest := INF
	for side: String in ["L", "R"]:
		var sx := -1.0 if side == "L" else 1.0
		var leg: Vector3 = pose.get(J_LEG_L if side == "L" else J_LEG_R, Vector3.ZERO)
		var knee: Vector3 = pose.get(J_KNEE_L if side == "L" else J_KNEE_R, Vector3.ZERO)
		var t := hips * Transform3D(_basis_deg(leg), Vector3(0.095 * sx, -0.04, 0))
		t = t * Transform3D(_basis_deg(knee), Vector3(0, -0.42, 0))
		lowest = minf(lowest, (t * Vector3(0, -0.41, 0)).y)
	# a gambe dritte la caviglia sta a HIPS_Y - 0,87
	return HIPS_Y - 0.87 - lowest


static func _tool_keys(length: float, keys: Array, prop: StringName, grounded: bool = false) -> Array:
	var tool_xf := Transform3D.IDENTITY
	var pieces := PropModels.pieces(prop)
	if not pieces.is_empty():
		tool_xf = PropModels.transform_of(pieces[0])
	var out: Array = []
	var seed_r: Array = []
	var seed_l: Array = []
	var n := int(round(length / KEY_STEP))
	# due giri: il secondo parte da dove è finito il primo, così il ciclo si chiude liscio
	for round_i in 2:
		out.clear()
		for i in n + 1:
			var t := length * i / n
			var a: Dictionary = keys[0]
			var b: Dictionary = keys[keys.size() - 1]
			for j in keys.size() - 1:
				if t >= float(keys[j]["t"]) - 0.0001 and t <= float(keys[j + 1]["t"]) + 0.0001:
					a = keys[j]
					b = keys[j + 1]
					break
			var span: float = maxf(float(b["t"]) - float(a["t"]), 0.0001)
			var k := smoothstep(0.0, 1.0, clampf((t - float(a["t"])) / span, 0.0, 1.0))
			var pose := _lerp_pose(a["pose"], b["pose"], k)
			pose["t"] = t
			if grounded:
				pose["y"] = _grounded_y(pose)
			if seed_r.is_empty():
				seed_r = _arm_q(pose, "R")
				seed_l = _arm_q(pose, "L")
			# mano destra: la meta di ognuna delle due chiavi, poi a metà strada
			var goal := {}
			var ga := _right_goal(a, pose)
			var gb := _right_goal(b, pose)
			if not ga.is_empty() and not gb.is_empty():
				goal = {"pos": (ga["pos"] as Vector3).lerp(gb["pos"], k),
					"dir": (ga["dir"] as Vector3).normalized().slerp((gb["dir"] as Vector3).normalized(), k),
					"w": lerpf(ga["w"], gb["w"], k)}
			if a.has("left_grip"):
				# attrezzo a due mani: la lama nel piano del colpo, dalla parte in cui cala
				goal["blade"] = (goal["dir"] as Vector3).cross(Vector3.RIGHT)
			if not goal.is_empty():
				goal["seed"] = seed_r
				seed_r = _solve_arm(pose, "R", goal)
				_set_arm(pose, "R", seed_r)
				if round_i == 1 and OS.has_environment("DEBUG_IK"):
					var hx := _arm_hand(pose, "R")
					print("%s t=%.2f R err=%.3f dir=%.2f" % [prop, t, hx.origin.distance_to(goal["pos"]), (-hx.basis.z).normalized().dot((goal["dir"] as Vector3).normalized())])
			# mano sinistra sul manico
			if a.has("left_grip"):
				var grip := lerpf(a["left_grip"], b["left_grip"], k)
				var held := _arm_hand(pose, "R") * tool_xf
				var head := held.basis.y.normalized()
				if round_i == 1 and OS.has_environment("DEBUG_IK"):
					print("   tool x=%s -z=%s" % [str(held.basis.x.normalized()), str(-held.basis.z.normalized())])
				var goal_l := {"pos": held * Vector3(0, grip, 0), "dir": head, "w": 1.0, "seed": seed_l}
				seed_l = _solve_arm(pose, "L", goal_l)
				_set_arm(pose, "L", seed_l)
				if round_i == 1 and OS.has_environment("DEBUG_IK"):
					var lx := _arm_hand(pose, "L")
					print("   L err=%.3f dir=%.2f" % [lx.origin.distance_to(goal_l["pos"]), (-lx.basis.z).normalized().dot(head)])
			out.append(pose)
	# il giro si chiude: l'ultima chiave uguale alla prima
	var last: Dictionary = out[0].duplicate()
	last["t"] = length
	out[out.size() - 1] = last
	return out


static func _body(base: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var p := {"y": HIPS_Y, J_SPINE: Vector3.ZERO, J_HEAD: Vector3.ZERO,
		J_LEG_L: Vector3.ZERO, J_KNEE_L: Vector3.ZERO, J_ANK_L: Vector3.ZERO,
		J_LEG_R: Vector3.ZERO, J_KNEE_R: Vector3.ZERO, J_ANK_R: Vector3.ZERO,
		J_SH_L: Vector3(40, 0, 0), J_EL_L: Vector3(40, 0, 0), J_SH_R: Vector3(40, 0, 0), J_EL_R: Vector3(40, 0, 0)}
	p.merge(base, true)
	p.merge(extra, true)
	return p


# Zappare: come spaccare la legna (stessa posa e stesso colpo dritto davanti al busto),
# con le mani vicine in fondo al manico. Pronto con la lama appoggiata a terra, la zappa
# sale dal lato destro sopra la spalla, cala dritta davanti e la lama entra nella terra
# un metro avanti, poi tira indietro la zolla e torna pronto.
const HOE_LENGTH := 2.0


static func _hoe_keys() -> Array:
	var ready := _body(SPLIT_STANCE, {"y": HIPS_Y - 0.03, J_SPINE: Vector3(-18, 0, 0), J_HEAD: Vector3(18, 0, 0)})
	var rise := _body(SPLIT_STANCE, {"y": HIPS_Y, J_SPINE: Vector3(-4, -8, 0), J_HEAD: Vector3(8, 6, 0)})
	var top := _body(SPLIT_STANCE, {"y": HIPS_Y - 0.01, J_SPINE: Vector3(-6, -10, 0), J_HEAD: Vector3(10, 8, 0)})
	var hit := _body(SPLIT_STANCE, {"y": HIPS_Y - 0.14, J_SPINE: Vector3(-38, 0, 0), J_HEAD: Vector3(26, 0, 0),
		J_LEG_L: Vector3(30, 0, -9), J_KNEE_L: Vector3(-46, 0, 0), J_ANK_L: Vector3(16, 0, 0),
		J_LEG_R: Vector3(20, 0, 9), J_KNEE_R: Vector3(-38, 0, 0), J_ANK_R: Vector3(18, 0, 0)})
	var pull := _body(SPLIT_STANCE, {"y": HIPS_Y - 0.07, J_SPINE: Vector3(-24, 0, 0), J_HEAD: Vector3(20, 0, 0),
		J_LEG_L: Vector3(16, 0, -9), J_KNEE_L: Vector3(-24, 0, 0), J_ANK_L: Vector3(8, 0, 0),
		J_LEG_R: Vector3(8, 0, 9), J_KNEE_R: Vector3(-18, 0, 0), J_ANK_R: Vector3(10, 0, 0)})
	var r_ready := {"pos": Vector3(0.03, 0.95, -0.3), "dir": Vector3(0, -0.78, -0.62), "w": 3.0}
	var r_side := {"pos": Vector3(0.24, 1.08, -0.32), "dir": Vector3(0.6, 0.45, -0.66), "w": 2.0}
	var r_top := {"pos": Vector3(0.24, 1.3, -0.16), "dir": Vector3(0.2, 0.92, -0.33), "w": 2.0}
	var r_hit := {"pos": Vector3(0.02, 0.76, -0.46), "dir": Vector3(0, -0.74, -0.67), "w": 3.0}
	var r_pull := {"pos": Vector3(0.02, 0.9, -0.3), "dir": Vector3(0, -0.86, -0.5), "w": 3.0}
	return _tool_keys(HOE_LENGTH, [
		{"t": 0.0, "pose": ready, "right": r_ready, "left_grip": -0.14},
		{"t": 0.45, "pose": rise, "right": r_side, "left_grip": -0.14},
		{"t": 0.8, "pose": top, "right": r_top, "left_grip": -0.14},
		{"t": 0.9, "pose": top, "right": r_top, "left_grip": -0.14},
		{"t": 1.1, "pose": hit, "right": r_hit, "left_grip": -0.14},
		{"t": 1.3, "pose": hit, "right": r_hit, "left_grip": -0.14},
		{"t": 1.65, "pose": pull, "right": r_pull, "left_grip": -0.14},
		{"t": HOE_LENGTH, "pose": ready, "right": r_ready, "left_grip": -0.14},
	], &"zappa", true)


# Spaccare la legna con la scure lunga: gambe larghe davanti al ceppo, le mani vicine in
# fondo al manico. Pronto con la lama appoggiata sul ciocco, la scure sale sopra la spalla
# destra con il busto che si gira (le mani all'altezza della spalla, la lama alta dietro:
# il viso resta libero), cala con le ginocchia che si piegano, resta un attimo piantata e
# la tira su.
const SPLIT_LENGTH := 2.2
const SPLIT_STANCE := {
	J_LEG_L: Vector3(6, 0, -9), J_KNEE_L: Vector3(-8, 0, 0), J_ANK_L: Vector3(2, 0, 0),
	J_LEG_R: Vector3(-4, 0, 9), J_KNEE_R: Vector3(-6, 0, 0), J_ANK_R: Vector3(6, 0, 0),
}


static func _split_keys() -> Array:
	var ready := _body(SPLIT_STANCE, {"y": HIPS_Y - 0.02, J_SPINE: Vector3(-14, 0, 0), J_HEAD: Vector3(16, 0, 0)})
	var rise := _body(SPLIT_STANCE, {"y": HIPS_Y, J_SPINE: Vector3(-4, -8, 0), J_HEAD: Vector3(8, 6, 0)})
	var top := _body(SPLIT_STANCE, {"y": HIPS_Y + 0.01, J_SPINE: Vector3(4, -16, 0), J_HEAD: Vector3(4, 14, 0)})
	var hit := _body(SPLIT_STANCE, {"y": HIPS_Y - 0.1, J_SPINE: Vector3(-30, 0, 0), J_HEAD: Vector3(22, 0, 0),
		J_LEG_L: Vector3(22, 0, -9), J_KNEE_L: Vector3(-34, 0, 0), J_ANK_L: Vector3(12, 0, 0),
		J_LEG_R: Vector3(14, 0, 9), J_KNEE_R: Vector3(-28, 0, 0), J_ANK_R: Vector3(14, 0, 0)})
	var r_ready := {"pos": Vector3(0.04, 0.98, -0.34), "dir": Vector3(0, -0.45, -0.89), "w": 3.0}
	var r_side := {"pos": Vector3(0.3, 1.15, -0.25), "dir": Vector3(0.85, 0.35, -0.4), "w": 2.0}
	var r_top := {"pos": Vector3(0.27, 1.55, 0.04), "dir": Vector3(0.12, 0.85, 0.5), "w": 2.0}
	var r_hit := {"pos": Vector3(0.03, 0.9, -0.5), "dir": Vector3(0, -0.5, -0.87), "w": 3.0}
	return _tool_keys(SPLIT_LENGTH, [
		{"t": 0.0, "pose": ready, "right": r_ready, "left_grip": -0.12},
		{"t": 0.5, "pose": rise, "right": r_side, "left_grip": -0.12},
		{"t": 0.9, "pose": top, "right": r_top, "left_grip": -0.12},
		{"t": 1.05, "pose": top, "right": r_top, "left_grip": -0.12},
		{"t": 1.3, "pose": hit, "right": r_hit, "left_grip": -0.12},
		{"t": 1.65, "pose": hit, "right": r_hit, "left_grip": -0.12},
		{"t": SPLIT_LENGTH, "pose": ready, "right": r_ready, "left_grip": -0.12},
	], &"accetta", true)


# Intagliare, seduto: la sinistra tiene il ciocco davanti alla pancia, la destra fa tre
# passate col coltello lungo il legno (via dal corpo, poi torna), la sinistra gira un
# poco il pezzo a ogni passata; poi alza il ciocco a guardarlo, ci soffia sopra i
# trucioli e riprende.
const CARVE_LENGTH := 4.2


static func _carve_keys() -> Array:
	var hold := _body(CARVE, {J_SPINE: Vector3(-22, 0, 0), J_HEAD: Vector3(28, 4, 0), J_SH_L: Vector3(34, -6, 16), J_EL_L: Vector3(72, 0, 0), J_WR_L: Vector3(-25, 0, 0)})
	var hold_turn := _body(CARVE, {J_SPINE: Vector3(-22, 0, 0), J_HEAD: Vector3(28, -2, 0), J_SH_L: Vector3(34, 10, 14), J_EL_L: Vector3(74, 0, 0), J_WR_L: Vector3(-25, 20, 0)})
	var look := _body(CARVE, {J_SPINE: Vector3(-10, 0, 0), J_HEAD: Vector3(22, 6, 0), J_SH_L: Vector3(40, -10, 14), J_EL_L: Vector3(95, 0, 0), J_WR_L: Vector3(-20, 0, 0)})
	var look_turn := _body(CARVE, {J_SPINE: Vector3(-10, 0, 0), J_HEAD: Vector3(20, -4, 0), J_SH_L: Vector3(42, 14, 12), J_EL_L: Vector3(98, 0, 0), J_WR_L: Vector3(-20, 60, 0)})
	# la mano destra rispetto alla presa sinistra (dove tiene il ciocco); la lama punta
	# avanti e in giù, via dal corpo
	var near := {"pos": Vector3(0.06, 0.06, 0.08), "dir": Vector3(0, -0.45, -0.9), "w": 1.5}
	var far := {"pos": Vector3(0.05, -0.02, -0.07), "dir": Vector3(0, -0.6, -0.8), "w": 1.5}
	# a riposo sulla coscia destra, la lama in avanti
	var rest := {"pos": Vector3(0.17, 0.62, -0.32), "dir": Vector3(0, -0.2, -1.0), "w": 0.5}
	var keys: Array = []
	for i in 3:
		var t0 := i * 0.9
		var h := hold if i % 2 == 0 else hold_turn
		keys.append({"t": t0, "pose": h, "right_on_left": near})
		keys.append({"t": t0 + 0.35, "pose": h, "right_on_left": far})
		keys.append({"t": t0 + 0.5, "pose": h, "right_on_left": far})
	keys.append({"t": 2.75, "pose": hold, "right": rest})
	keys.append({"t": 3.15, "pose": look, "right": rest})
	keys.append({"t": 3.6, "pose": look_turn, "right": rest})
	keys.append({"t": 3.85, "pose": hold, "right": rest})
	keys.append({"t": CARVE_LENGTH, "pose": hold, "right_on_left": near})
	return _tool_keys(CARVE_LENGTH, keys, &"coltello_e_ciocco")
