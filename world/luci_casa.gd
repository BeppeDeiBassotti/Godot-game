extends Node3D
## Le luci di una casa: la sera e all'alba, se qualcuno è in casa e non dorme, si
## accende una luce calda dentro e i vetri brillano da fuori. Così di notte si vede
## chi è a casa. Va messo come figlio del modello della casa (che ha il nodo "Vetri").
## Generato da tools/modelli/genera_paese.py.

## Luogo della casa: valgono anche i luoghi che ne iniziano il nome (&"casa_ernesto_letto").
@export var place_prefix: StringName
## Dalle (ora di gioco) la sera...
@export var evening_hour := 18.5
## ...fino alle, la mattina.
@export var morning_hour := 6.5
@export var light_energy := 1.4
@export var light_range := 7.0

var lit := false
var _light: OmniLight3D
var _glass: MeshInstance3D
var _check := 0.0

static var _glow: StandardMaterial3D


func _ready() -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.74, 0.42)
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)
	_glass = get_parent().get_node_or_null(^"Vetri") as MeshInstance3D
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.albedo_color = Color(1.0, 0.8, 0.45)
		_glow.emission_enabled = true
		_glow.emission = Color(1.0, 0.72, 0.36)
		_glow.emission_energy_multiplier = 2.2
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.5
	var want := is_dark() and someone_awake_home()
	if want != lit:
		_set_lit(want)


func is_dark() -> bool:
	var h := GameClock.time.hour()
	return h >= evening_hour or h < morning_hour


func someone_awake_home() -> bool:
	var prefix := String(place_prefix)
	for npc_id: StringName in WorldState.npc_places:
		var place := String(WorldState.npc_places[npc_id])
		if place != prefix and not place.begins_with(prefix + "_"):
			continue
		var mind: NpcMind = WorldState.minds.get(npc_id)
		if mind != null and mind.current != null and mind.current.animation == &"dormire":
			continue
		return true
	return false


func _set_lit(on: bool) -> void:
	lit = on
	_light.visible = on
	if _glass != null:
		_glass.material_override = _glow if on else null
