class_name HandsLight
extends RefCounted
## Le luci in mano al giocatore (aiutante di PlayerHands, actors/player/hands.gd).
## - Torcia elettrica (tag &"luce"): un faro che si accende da sé in una delle due mani.
##   Il corpo del giocatore non fa ombra (Player), così la luce
##   puntata in basso non illumina l'ombra di chi la tiene.
## - Lanterna a olio (tag &"lanterna"): luce calda e ferma, sempre accesa finché la tieni in mano.
## - Fiaccola (tag &"fiaccola"): si accende avvicinandola a una stufa accesa, ha una fiamma
##   vera (un volume) e una luce calda che balla, e dopo circa un'ora di gioco si spegne.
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
				lamp_on = true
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
	if item != null and not lantern and not _burn_until.has(item.uid) and character != null and _near_fire(character):
		_burn_until[item.uid] = now + FLAME_HOURS
	var lit := item != null and view != null and (lantern or _burn_until.has(item.uid))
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
