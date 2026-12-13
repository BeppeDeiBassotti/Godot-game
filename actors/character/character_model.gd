class_name CharacterModel
extends Node3D
## Il corpo visibile di un personaggio (giocatore o NPC): un omino low-poly a
## parallelepipedi con le sue animazioni. Non decide nulla: Character gli dice
## come si sta muovendo e lui sceglie l'animazione giusta.
##
## La scena character_model.tscn è generata da tools/build_character_model.gd,
## ma si può aprire e ritoccare nell'editor (pannello Animazione in basso).

## Tempo di dissolvenza tra un'animazione e l'altra (secondi).
const BLEND := 0.2
## Velocità (m/s) a cui le animazioni di camminata/corsa sono state create.
const WALK_ANIM_SPEED := 1.6
const RUN_ANIM_SPEED := 4.5
const CROUCH_ANIM_SPEED := 1.0

@export var skin_color := Color(0.87, 0.69, 0.56)
@export var shirt_color := Color(0.36, 0.42, 0.33)
@export var pants_color := Color(0.27, 0.24, 0.22)
@export var hair_color := Color(0.25, 0.18, 0.12)
@export var shoes_color := Color(0.18, 0.14, 0.11)
## Per il giocatore: il corpo non si vede (la camera è dentro la testa) ma
## proietta l'ombra.
@export var shadow_only := false

## Punti d'aggancio per slot di AgentState: mano principale, mano secondaria, schiena.
const SOCKETS := {
	&"mano_principale": ^"Hips/Spine/ShoulderR/ElbowR/WristR/Presa",
	&"mano_secondaria": ^"Hips/Spine/ShoulderL/ElbowL/WristL/PresaL",
	&"schiena": ^"Hips/Spine/Schiena",
	# solo per gli oggetti di scena delle attività (il portatile sulle ginocchia)
	&"grembo": ^"Hips",
}

@onready var anim: AnimationPlayer = $AnimationPlayer

var _shadow_suppressed := false
var _action := &""  # animazione "una tantum" in corso (es. raccogliere)
var _shown: Dictionary = {}  # slot -> Node3D mostrato
var _prop: StringName = &""   # oggetto di scena mostrato (sim/activity_props.gd)
var _prop_nodes: Array[Node3D] = []


func _ready() -> void:
	apply_appearance(skin_color, shirt_color, pants_color, hair_color, shoes_color)
	set_shadow_only(shadow_only)
	anim.animation_finished.connect(_on_animation_finished)


## Ricolora il corpo. Ogni pezzo ha il metadato "part" (skin/shirt/pants/hair/shoes).
func apply_appearance(skin: Color, shirt: Color, pants: Color, hair: Color, shoes: Color) -> void:
	skin_color = skin
	shirt_color = shirt
	pants_color = pants
	hair_color = hair
	shoes_color = shoes
	var colors := {&"skin": skin, &"shirt": shirt, &"pants": pants, &"hair": hair, &"shoes": shoes}
	var materials: Dictionary = {}
	for mi in _meshes(self):
		# senza "part" non è un pezzo del corpo: un oggetto in mano o di scena (la zappa
		# di chi cambia abito mentre lavora) tiene i suoi colori
		if not mi.has_meta(&"part"):
			continue
		var part := StringName(mi.get_meta(&"part"))
		if part == &"face":
			continue  # il viso (CharacterFace) ha i suoi colori
		if not materials.has(part):
			var m := StandardMaterial3D.new()
			m.albedo_color = colors.get(part, skin)
			m.roughness = 0.9
			materials[part] = m
		mi.material_override = materials[part]


func set_shadow_only(value: bool) -> void:
	shadow_only = value
	for mi in _meshes(self):
		mi.cast_shadow = _shadow_mode()


## Spegne del tutto l'ombra del corpo (il giocatore con la torcia accesa: la luce parte
## da dentro il suo corpo e ne illuminerebbe l'ombra, soprattutto puntandola in basso).
func set_shadow_suppressed(value: bool) -> void:
	if value == _shadow_suppressed:
		return
	_shadow_suppressed = value
	set_shadow_only(shadow_only)


func _shadow_mode() -> GeometryInstance3D.ShadowCastingSetting:
	if _shadow_suppressed:
		return GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shadow_only else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Sceglie l'animazione in base al movimento. `activity` è l'animazione
## dell'azione in corso (es. &"intagliare"), usata quando si sta fermi; `prop` è
## l'oggetto di scena da tenere mentre la si fa (vedi PropModels), che si vede solo
## finché l'animazione è proprio quella.
## Come cammina per le ferite (Wounds, lo mette Character): &"" sano, &"zoppica_dx" /
## &"zoppica_sx" zoppica su quella gamba, GAIT_CRAWL non sta in piedi e striscia.
const GAIT_CRAWL := &"striscia"
## Metri al secondo a cui le animazioni di zoppia e strisciata vanno a velocità 1.
const LIMP_ANIM_SPEED := 1.5
const CRAWL_ANIM_SPEED := 0.6
var gait: StringName = &""


func update_locomotion(speed: float, crouching: bool, on_floor: bool, vertical_speed: float, sprinting: bool, activity: StringName, prop: StringName = &"") -> void:
	if _action != &"":
		set_prop(&"")
		return
	var target := &"fermo"
	var anim_speed := 1.0
	if not on_floor:
		target = &"salto" if vertical_speed > 0.0 else &"caduta"
	elif gait == GAIT_CRAWL and activity != &"a_terra":
		# le gambe non lo reggono (Wounds): si trascina a pancia in giù, o resta lì sveglio
		target = &"strisciare" if speed > 0.1 else &"a_terra_sveglio"
		anim_speed = maxf(speed, 0.3) / CRAWL_ANIM_SPEED
	elif speed > 0.15:
		if gait != &"" and not crouching and anim.has_animation(gait):
			target = gait  # zoppica sulla gamba ferita
			anim_speed = speed / LIMP_ANIM_SPEED
		elif crouching:
			target = &"accovacciato_cammina"
			anim_speed = speed / CROUCH_ANIM_SPEED
		elif sprinting and speed > WALK_ANIM_SPEED * 1.5:
			target = &"corsa"
			anim_speed = speed / RUN_ANIM_SPEED
		else:
			target = &"cammina"
			anim_speed = speed / WALK_ANIM_SPEED
	elif crouching:
		target = &"accovacciato"
	elif activity != &"" and anim.has_animation(activity):
		target = activity
	set_prop(prop if target == activity else &"")
	_play(target, clampf(anim_speed, 0.6, 2.5))


## Mostra l'oggetto di scena `prop` (&"" = nessuno). Mentre c'è, l'oggetto vero
## impugnato nello stesso punto non si vede; torna a vedersi quando l'attività finisce.
func set_prop(prop: StringName) -> void:
	if prop == _prop:
		return
	for node in _prop_nodes:
		if node.is_inside_tree():
			node.queue_free()
		else:
			node.free()
	_prop_nodes.clear()
	_prop = prop
	var covered: Array[StringName] = []
	for piece: Dictionary in PropModels.pieces(prop):
		var socket := get_node_or_null(SOCKETS.get(piece.get("socket", &""), ^"")) as Node3D
		var path: String = piece.get("model", "")
		var scene: PackedScene = null
		if ResourceLoader.exists(path):
			scene = load(path) as PackedScene
		if socket == null or scene == null:
			push_warning("CharacterModel: oggetto di scena %s incompleto" % prop)
			continue
		var node := scene.instantiate() as Node3D
		node.transform = PropModels.transform_of(piece)
		socket.add_child(node)
		_prop_nodes.append(node)
		covered.append(piece.get("socket", &""))
		for mi in _meshes(node):
			mi.cast_shadow = _shadow_mode()
	for slot: StringName in _shown:
		var shown: Node3D = _shown[slot]
		if is_instance_valid(shown):
			shown.visible = not covered.has(slot)


## L'oggetto di scena mostrato adesso (&"" = nessuno).
func current_prop() -> StringName:
	return _prop


## Animazione "una tantum" (es. &"raccogliere"): blocca le altre finché non finisce.
## `speed` > 1 la accelera. Restituisce la durata reale in secondi.
func play_action(action: StringName, speed: float = 1.0) -> float:
	if not anim.has_animation(action):
		push_warning("CharacterModel: animazione mancante %s" % action)
		return 0.0
	_action = action
	set_prop(&"")
	anim.speed_scale = speed
	anim.play(action, BLEND)
	anim.seek(0.0, true)
	return anim.get_animation(action).length / speed


## Ferma un'azione in loop (es. &"armeggiare") e torna alla locomozione.
func stop_action() -> void:
	if _action == &"":
		return
	_action = &""
	anim.speed_scale = 1.0


## Il nome dell'azione una tantum in corso (&"" = nessuna).
func current_action() -> StringName:
	return _action


func is_playing_action() -> bool:
	return _action != &""


## Mostra in uno slot (AgentState.SLOT_MAIN / SLOT_OFF / SLOT_BACK) la scena
## di un oggetto, o niente con null.
func set_slot_item(slot: StringName, scene: PackedScene) -> void:
	var old: Node3D = _shown.get(slot)
	if old != null:
		old.queue_free()
	_shown.erase(slot)
	var socket := get_node_or_null(SOCKETS.get(slot, ^"")) as Node3D
	if scene == null or socket == null:
		return
	var node := scene.instantiate()
	if not node is Node3D:
		node.free()
		return
	# In mano o sulla schiena è solo un'immagine: niente fisica, non si raccoglie.
	if node is RigidBody3D:
		(node as RigidBody3D).freeze = true
		(node as RigidBody3D).collision_layer = 0
		(node as RigidBody3D).collision_mask = 0
	socket.add_child(node)
	node.remove_from_group(&"pickup")
	_shown[slot] = node
	for piece: Dictionary in PropModels.pieces(_prop):
		if piece.get("socket", &"") == slot:
			node.visible = false  # durante l'attività in mano c'è l'oggetto di scena
	for mi in _meshes(node):
		mi.cast_shadow = _shadow_mode()


func _play(anim_name: StringName, anim_speed: float) -> void:
	if anim.assigned_animation != anim_name or not anim.is_playing() and anim.get_animation(anim_name).loop_mode != Animation.LOOP_NONE:
		anim.play(anim_name, BLEND)
	anim.speed_scale = anim_speed


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == _action:
		_action = &""
		anim.speed_scale = 1.0


static func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in root.find_children("*", "MeshInstance3D", true, false):
		out.append(child as MeshInstance3D)
	return out
