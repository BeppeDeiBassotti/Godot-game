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

## Articolazioni animate (percorso relativo alla radice del modello).
const JOINTS: Array[String] = [
	"Hips", "Hips/Spine", "Hips/Spine/Head",
	"Hips/Spine/ShoulderL", "Hips/Spine/ShoulderL/ElbowL",
	"Hips/Spine/ShoulderR", "Hips/Spine/ShoulderR/ElbowR",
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


## Un parallelepipedo colorato. `part` (skin/shirt/pants/hair/shoes) dice quale
## colore riceve: CharacterModel.apply_appearance() lo legge dai metadati.
func _box(parent: Node3D, owner_node: Node, box_name: String, size: Vector3, pos: Vector3, part: String) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(part)
	var mi := MeshInstance3D.new()
	mi.name = box_name
	mi.mesh = mesh
	mi.position = pos
	mi.set_meta(&"part", part)
	parent.add_child(mi)
	mi.owner = owner_node


func _build_body(model_root: Node3D) -> void:
	var hips := _joint(model_root, model_root, "Hips", Vector3(0, HIPS_Y, 0))
	_box(hips, model_root, "Bacino", Vector3(0.34, 0.16, 0.2), Vector3(0, 0.0, 0), "pants")

	var spine := _joint(hips, model_root, "Spine", Vector3(0, 0.07, 0))
	_box(spine, model_root, "Busto", Vector3(0.38, 0.5, 0.22), Vector3(0, 0.25, 0), "shirt")
	# Punto d'aggancio dello zaino indossato (AgentState.SLOT_BACK), dietro la schiena (+Z).
	_joint(spine, model_root, "Schiena", Vector3(0, 0.28, 0.13))

	var head := _joint(spine, model_root, "Head", Vector3(0, 0.52, 0))
	_box(head, model_root, "Collo", Vector3(0.1, 0.06, 0.1), Vector3(0, 0.02, 0), "skin")
	_box(head, model_root, "Testa", Vector3(0.22, 0.24, 0.22), Vector3(0, 0.16, 0), "skin")
	_box(head, model_root, "Capelli", Vector3(0.24, 0.07, 0.25), Vector3(0, 0.29, 0.005), "hair")
	_box(head, model_root, "Nuca", Vector3(0.234, 0.16, 0.05), Vector3(0, 0.2, 0.11), "hair")
	_box(head, model_root, "Naso", Vector3(0.04, 0.05, 0.05), Vector3(0, 0.14, -0.13), "skin")

	for side: String in ["L", "R"]:
		var sx := -1.0 if side == "L" else 1.0
		var shoulder := _joint(spine, model_root, "Shoulder" + side, Vector3(0.245 * sx, 0.46, 0))
		_box(shoulder, model_root, "Braccio" + side, Vector3(0.1, 0.3, 0.11), Vector3(0, -0.12, 0), "shirt")
		var elbow := _joint(shoulder, model_root, "Elbow" + side, Vector3(0, -0.27, 0))
		_box(elbow, model_root, "Avambraccio" + side, Vector3(0.085, 0.24, 0.09), Vector3(0, -0.12, 0), "skin")
		_box(elbow, model_root, "Mano" + side, Vector3(0.09, 0.08, 0.1), Vector3(0, -0.27, 0), "skin")
		# Punti d'aggancio degli oggetti in mano: Presa = mano principale (destra),
		# PresaL = mano secondaria (sinistra). Vedi AgentState.SLOT_MAIN / SLOT_OFF.
		_joint(elbow, model_root, "Presa" if side == "R" else "PresaL", Vector3(0, -0.3, -0.03))

		var leg := _joint(hips, model_root, "Leg" + side, Vector3(0.095 * sx, -0.04, 0))
		_box(leg, model_root, "Coscia" + side, Vector3(0.14, 0.42, 0.15), Vector3(0, -0.2, 0), "pants")
		var knee := _joint(leg, model_root, "Knee" + side, Vector3(0, -0.42, 0))
		_box(knee, model_root, "Stinco" + side, Vector3(0.12, 0.4, 0.13), Vector3(0, -0.2, 0), "pants")
		var ankle := _joint(knee, model_root, "Ankle" + side, Vector3(0, -0.41, 0))
		_box(ankle, model_root, "Piede" + side, Vector3(0.12, 0.07, 0.24), Vector3(0, -0.02, -0.05), "shoes")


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
const J_LEG_L := "Hips/LegL"
const J_KNEE_L := "Hips/LegL/KneeL"
const J_ANK_L := "Hips/LegL/KneeL/AnkleL"
const J_LEG_R := "Hips/LegR"
const J_KNEE_R := "Hips/LegR/KneeR"
const J_ANK_R := "Hips/LegR/KneeR/AnkleR"

## Braccia rilassate lungo i fianchi.
const ARMS_REST := {
	J_SH_L: Vector3(0, 0, -4), J_SH_R: Vector3(0, 0, 4),
	J_EL_L: Vector3(8, 0, 0), J_EL_R: Vector3(8, 0, 0),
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
	&"intagliare": {"length": 1.0, "loop": true, "keys": [
		_pose(0.0, CARVE), _pose(0.35, CARVE, {J_SH_R: Vector3(45, 0, -20), J_EL_R: Vector3(85, 0, 0)}),
		_pose(0.6, CARVE), _pose(1.0, CARVE)]},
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
	&"zappare": {"length": 1.2, "loop": true, "keys": [
		_pose(0.0, HOE, {J_SPINE: Vector3(5, 0, 0), J_SH_L: Vector3(120, 0, 10), J_EL_L: Vector3(40, 0, 0), J_SH_R: Vector3(110, 0, -10), J_EL_R: Vector3(50, 0, 0)}),
		_pose(0.35, HOE, {J_SPINE: Vector3(-30, 0, 0), J_SH_L: Vector3(55, 0, 10), J_EL_L: Vector3(10, 0, 0), J_SH_R: Vector3(50, 0, -10), J_EL_R: Vector3(15, 0, 0)}),
		_pose(0.7, HOE, {J_SPINE: Vector3(-24, 0, 0), J_SH_L: Vector3(45, 0, 10), J_EL_L: Vector3(30, 0, 0), J_SH_R: Vector3(40, 0, -10), J_EL_R: Vector3(35, 0, 0)}),
		_pose(1.2, HOE, {J_SPINE: Vector3(5, 0, 0), J_SH_L: Vector3(120, 0, 10), J_EL_L: Vector3(40, 0, 0), J_SH_R: Vector3(110, 0, -10), J_EL_R: Vector3(50, 0, 0)})]},
	&"spaccare_legna": {"length": 1.8, "loop": true, "keys": [
		_pose(0.0, HOE, {J_SH_L: Vector3(40, 0, 10), J_EL_L: Vector3(30, 0, 0), J_SH_R: Vector3(40, 0, -10), J_EL_R: Vector3(30, 0, 0)}),
		_pose(0.6, HOE, {J_SPINE: Vector3(8, 0, 0), J_HEAD: Vector3(-10, 0, 0), J_SH_L: Vector3(165, 0, 6), J_EL_L: Vector3(20, 0, 0), J_SH_R: Vector3(165, 0, -6), J_EL_R: Vector3(20, 0, 0)}),
		_pose(0.8, HOE, {"y": HIPS_Y - 0.06, J_SPINE: Vector3(-35, 0, 0), J_LEG_L: Vector3(25, 0, 0), J_KNEE_L: Vector3(-35, 0, 0), J_SH_L: Vector3(50, 0, 8), J_EL_L: Vector3(0, 0, 0), J_SH_R: Vector3(50, 0, -8), J_EL_R: Vector3(0, 0, 0)}),
		_pose(1.2, HOE, {"y": HIPS_Y - 0.06, J_SPINE: Vector3(-35, 0, 0), J_LEG_L: Vector3(25, 0, 0), J_KNEE_L: Vector3(-35, 0, 0), J_SH_L: Vector3(50, 0, 8), J_EL_L: Vector3(0, 0, 0), J_SH_R: Vector3(50, 0, -8), J_EL_R: Vector3(0, 0, 0)}),
		_pose(1.8, HOE, {J_SH_L: Vector3(40, 0, 10), J_EL_L: Vector3(30, 0, 0), J_SH_R: Vector3(40, 0, -10), J_EL_R: Vector3(30, 0, 0)})]},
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
	&"a_terra": {"length": 4.0, "loop": true, "keys": [
		_pose(0.0, KNOCKED_DOWN), _pose(2.0, KNOCKED_DOWN, {J_HEAD: Vector3(-8, 34, 0)}), _pose(4.0, KNOCKED_DOWN)]},
	&"guardarsi_intorno": {"length": 6.0, "loop": true, "keys": [
		_pose(0.0, ARMS_REST), _pose(1.5, ARMS_REST, {J_HEAD: Vector3(0, 45, 0), J_SPINE: Vector3(0, 10, 0)}),
		_pose(3.0, ARMS_REST), _pose(4.5, ARMS_REST, {J_HEAD: Vector3(-8, -45, 0), J_SPINE: Vector3(0, -10, 0)}),
		_pose(6.0, ARMS_REST)]},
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
const HOE := {
	J_LEG_L: Vector3(15, 0, -4), J_KNEE_L: Vector3(-15, 0, 0),
	J_LEG_R: Vector3(-10, 0, 4), J_KNEE_R: Vector3(-5, 0, 0),
}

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
