class_name HandsLight
extends RefCounted
## Le luci in mano al giocatore (aiutante di PlayerHands, actors/player/hands.gd).
## Tutte e tre si accendono e si spengono con L (`toggle`): le luci in mano partono accese,
## la fiaccola si accende solo vicino a una stufa accesa (o con L, se c'è un fuoco vicino).
## - Torcia elettrica (tag &"luce"): un faro in una delle due mani.
##   Il corpo del giocatore non fa ombra (Player), così la luce
##   puntata in basso non illumina l'ombra di chi la tiene.
## - Lanterna a olio (tag &"lanterna"): luce calda e ferma, tenuta per il manico.
## - Fiaccola (tag &"fiaccola"): si accende avvicinandola a una stufa accesa, ha una fiamma
##   vera (un volume) e una luce calda che balla, e dopo circa un'ora di gioco si spegne.
## La posa della lanterna: in mano più in alto, tenuta da sopra per il manico, che pende.
const LANTERN_POSE := Transform3D(Basis(Vector3(0.9553, 0.0, -0.2955), Vector3(0.0, 1.0, 0.0), Vector3(0.2955, 0.0, 0.9553)), Vector3(0.24, -0.4, -0.45))
## Dove la mano prende la lanterna: appena sotto la maniglia (alto, in coordinate del modello).
static func handle_grip(model: Node3D) -> Vector3:
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var b := (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return Vector3.ZERO
	return Vector3(box.get_center().x, box.end.y - 0.02, box.get_center().z)


## Lo stato di accensione non si salva: dopo un caricamento la fiaccola va riaccesa.
## TODO(0.11): accenderla con un accendino o con un'altra fiaccola, e la luce vista dagli abitanti.

const FLAME_HOURS := 1.0
const IGNITE_RANGE := 2.5
const FLAME_TOP := 0.36

var _lamp: SpotLight3D
var _glow: OmniLight3D
## uid della fiaccola -> ora di gioco in cui si spegne.
var _burn_until: Dictionary = {}
var _time := 0.0
## uid delle luci spente a mano (L): non si riaccendono da sole.
var _switched_off: Dictionary = {}


## Chiamata a ogni fotogramma: accende, spegne, fa ballare la fiamma.
func tick(hands: Node3D, character: Character, views: Dictionary, delta: float) -> void:
	_time += delta
	var lamp_on := false
	var flame_item: ItemInstance = null
	var flame_view: Node3D = null
	if character != null and character.agent != null:
		for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
			var it := character.agent.equipped_in(slot)
			if it == null or it.definition == null:
				continue
			if it.definition.has_tag(&"luce"):
				lamp_on = lamp_on or not _switched_off.has(it.uid)
			elif (it.definition.has_tag(&"fiaccola") or it.definition.has_tag(&"lanterna")) and flame_item == null:
				flame_item = it
				var v: Variant = views.get(slot)
				flame_view = v as Node3D if is_instance_valid(v) else null
	_update_lamp(hands, lamp_on)
	_update_flame(hands, character, flame_item, flame_view)


func _update_lamp(hands: Node3D, on: bool) -> void:
	if on and _lamp == null:
		_lamp = SpotLight3D.new()
		_lamp.name = "Torcia"
		_lamp.light_color = Color(1.0, 0.93, 0.78)
		_lamp.light_energy = 3.0
		_lamp.spot_range = 22.0
		_lamp.spot_angle = 26.0
		_lamp.spot_attenuation = 1.2
		_lamp.shadow_enabled = true
		# un po' davanti alla camera, così non nasce dentro la testa e il corpo
		_lamp.position = Vector3(-0.15, -0.1, -0.35)
		hands.add_child(_lamp)
	elif not on and _lamp != null:
		_lamp.queue_free()
		_lamp = null


func _update_flame(hands: Node3D, character: Character, item: ItemInstance, view: Node3D) -> void:
	var now := GameClock.time.total_hours
	# le fiaccole non più in mano si spengono; quelle consumate pure
	for uid: int in _burn_until.keys():
		if item == null or item.uid != uid or now >= float(_burn_until[uid]):
			_burn_until.erase(uid)
	var lantern := item != null and item.definition.has_tag(&"lanterna")
	var off := item != null and _switched_off.has(item.uid)
	if off:
		_burn_until.erase(item.uid)
	if item != null and not off and not lantern and not _burn_until.has(item.uid) and character != null and _near_fire(character):
		_burn_until[item.uid] = now + FLAME_HOURS
	var lit := item != null and view != null and not off and (lantern or _burn_until.has(item.uid))
	var flame: Node = view.get_node_or_null("Fiamma") if view != null else null
	if lit and flame == null and not lantern:
		view.add_child(_make_flame())
	elif flame != null and (not lit or lantern):
		flame.queue_free()
	if lit and _glow == null:
		_glow = OmniLight3D.new()
		_glow.name = "LuceFiaccola"
		_glow.light_color = Color(1.0, 0.6, 0.28)
		_glow.omni_range = 9.0
		_glow.omni_attenuation = 1.3
		hands.add_child(_glow)
	elif not lit and _glow != null:
		_glow.queue_free()
		_glow = null
	if _glow != null and view != null:
		if lantern:
			_glow.global_position = view.to_global(Vector3(0.0, 0.1, 0.0))
			_glow.light_energy = 2.2
		else:
			_glow.global_position = view.to_global(Vector3(0.0, FLAME_TOP + 0.05, 0.0))
			_glow.light_energy = 1.7 + 0.35 * sin(_time * 17.0) + 0.2 * sin(_time * 29.0 + 1.3)


## L: accende o spegne la luce che hai in mano (la torcia elettrica, la fiaccola o la lanterna;
## se ne hai più d'una, tutte insieme). Dice cosa è successo, o "" se non hai luci.
func toggle(character: Character) -> String:
	var lights: Array[ItemInstance] = []
	if character != null and character.agent != null:
		for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
			var it := character.agent.equipped_in(slot)
			if it != null and it.definition != null and (it.definition.has_tag(&"luce") \
					or it.definition.has_tag(&"fiaccola") or it.definition.has_tag(&"lanterna")):
				lights.append(it)
	if lights.is_empty():
		return ""
	var any_on := false
	for it in lights:
		if not _switched_off.has(it.uid) and (not it.definition.has_tag(&"fiaccola") or _burn_until.has(it.uid)):
			any_on = true
	for it in lights:
		if any_on:
			_switched_off[it.uid] = true
			_burn_until.erase(it.uid)
		else:
			_switched_off.erase(it.uid)
	if any_on:
		return "Luce spenta."
	for it in lights:
		if it.definition.has_tag(&"fiaccola") and not _near_fire(character):
			return "La fiaccola si accende solo con un fuoco: avvicinala a una stufa accesa."
	return "Luce accesa."


static func _near_fire(character: Character) -> bool:
	for node: Node in character.get_tree().get_nodes_in_group(&"stufe"):
		var stove := node as Node3D
		if stove != null and stove.has_method(&"is_lit") and stove.call(&"is_lit") \
				and stove.global_position.distance_to(character.global_position) <= IGNITE_RANGE:
			return true
	return false


## La fiamma: un cono pieno e arrotondato di poche facce, luminoso, in cima alla testa.
static func _make_flame() -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 0.04
	mesh.height = 0.14
	mesh.radial_segments = 6
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var flame := MeshInstance3D.new()
	flame.name = "Fiamma"
	flame.mesh = mesh
	flame.position = Vector3(0.0, FLAME_TOP, 0.0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return flame
