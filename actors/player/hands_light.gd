class_name HandsLight
extends RefCounted
## Le luci in mano al giocatore (aiutante di PlayerHands, actors/player/hands.gd).
## Si accendono e si spengono con L (`toggle`), da tutte e due le mani:
## - Torcia elettrica (tag &"luce"): un faro. Il corpo del giocatore non fa ombra (Player),
##   così la luce puntata in basso non illumina l'ombra di chi la tiene.
## - Lanterna a olio (tag &"lanterna"): luce calda e ferma, tenuta per il manico.
## - Fiaccola e candela: fiamme vere (Flame), da accendere con qualcosa che fa fuoco o con
##   un'altra fiamma (FireRules). La fiaccola prende da sola accanto a una stufa accesa.
##   Messe via si spengono. L guardando una candela posata accende quella.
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


## TODO(0.11): la luce vista dagli abitanti.
const IGNITE_RANGE := 2.5

var _lamp: SpotLight3D
var _lantern_glow: OmniLight3D
## uid delle luci spente a mano (L): non si riaccendono da sole.
var _switched_off: Dictionary = {}


## Chiamata a ogni fotogramma: accende, spegne, mette la fiamma su quello che brucia.
func tick(hands: Node3D, character: Character, views: Dictionary, _delta: float) -> void:
	var lamp_on := false
	var lantern_view: Node3D = null
	for slot: StringName in views:
		var it := character.agent.equipped_in(slot) if character != null and character.agent != null else null
		if it == null or it.definition == null:
			continue
		var v: Variant = views[slot]
		var view := v as Node3D if is_instance_valid(v) else null
		if it.definition.has_tag(&"luce"):
			lamp_on = lamp_on or not _switched_off.has(it.uid)
		elif it.definition.has_tag(FireRules.LANTERN):
			if not _switched_off.has(it.uid):
				lantern_view = view
		elif FireRules.can_burn(it):
			var now := GameClock.time.total_hours
			if it.definition.has_tag(FireRules.TORCH) and not _switched_off.has(it.uid) \
					and not FireRules.is_lit(it, now) and _near_fire(character):
				FireRules.set_lit(it, now)
			Flame.attach(view, it)
	_put_out_pocketed(character)
	_update_lamp(hands, lamp_on)
	_update_lantern(hands, lantern_view)


## Una fiamma messa in tasca si spegne.
func _put_out_pocketed(character: Character) -> void:
	if character == null or character.agent == null or character.agent.inventory == null:
		return
	for it in character.agent.inventory.items:
		if it.lit_until > 0.0 and character.agent.slot_of(it) == &"":
			FireRules.put_out(it, GameClock.time.total_hours)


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


func _update_lantern(hands: Node3D, view: Node3D) -> void:
	if view != null and _lantern_glow == null:
		_lantern_glow = OmniLight3D.new()
		_lantern_glow.name = "LuceLanterna"
		_lantern_glow.light_color = Color(1.0, 0.6, 0.28)
		_lantern_glow.light_energy = 2.2
		_lantern_glow.omni_range = 9.0
		_lantern_glow.omni_attenuation = 1.3
		hands.add_child(_lantern_glow)
	elif view == null and _lantern_glow != null:
		_lantern_glow.queue_free()
		_lantern_glow = null
	if _lantern_glow != null:
		_lantern_glow.global_position = view.to_global(Vector3(0.0, 0.1, 0.0))


## La lanterna che ha in mano è accesa? (Accende le candele come una fiaccola.)
func lantern_lit(agent: AgentState) -> bool:
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		var it := agent.equipped_in(slot)
		if it != null and it.definition != null and it.definition.has_tag(FireRules.LANTERN) and not _switched_off.has(it.uid):
			return true
	return false


## L: se guarda una candela posata accende o spegne quella; se in mano ha una candela o una
## fiaccola spenta e di che accenderla, l'accende; se no spegne o riaccende tutte le luci
## che ha in mano. Dice cosa è successo, o "" se non c'è niente da accendere.
func toggle(character: Character, target: Node = null) -> String:
	if character == null or character.agent == null:
		return ""
	var agent := character.agent
	var now := GameClock.time.total_hours
	var near := _near_fire(character)
	var with_lantern := lantern_lit(agent)
	var lights: Array[ItemInstance] = []
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		var it := agent.equipped_in(slot)
		if it != null and it.definition != null and (FireRules.can_burn(it) \
				or it.definition.has_tag(&"luce") or it.definition.has_tag(FireRules.LANTERN)):
			lights.append(it)
	var candle := target as Pickup
	if candle != null and candle.is_candle():
		# senza una fiamma e con una luce in mano, L resta il tasto di quella luce
		if candle.is_lit() or lights.is_empty() or FireRules.source_of(agent, null, now, with_lantern) != null:
			return candle.toggle_flame(agent, with_lantern)
	if lights.is_empty():
		return ""
	for it in lights:
		if FireRules.can_burn(it) and not FireRules.is_lit(it, now) and not FireRules.is_burnt_out(it) \
				and (near or FireRules.source_of(agent, it, now, with_lantern) != null):
			_switched_off.erase(it.uid)
			return FireRules.light(agent, it, now, near, with_lantern)
	var any_on := false
	for it in lights:
		if FireRules.is_lit(it, now) if FireRules.can_burn(it) else not _switched_off.has(it.uid):
			any_on = true
	var text := "Luce spenta." if any_on else "Luce accesa."
	for it in lights:
		if any_on:
			_switched_off[it.uid] = true
			FireRules.put_out(it, now)
		elif FireRules.can_burn(it):
			text = FireRules.light(agent, it, now, near, with_lantern)
		else:
			_switched_off.erase(it.uid)
	return text


static func _near_fire(character: Character) -> bool:
	for node: Node in character.get_tree().get_nodes_in_group(&"stufe"):
		var stove := node as Node3D
		if stove != null and stove.has_method(&"is_lit") and stove.call(&"is_lit") \
				and stove.global_position.distance_to(character.global_position) <= IGNITE_RANGE:
			return true
	return false
