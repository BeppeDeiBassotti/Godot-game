extends Node
## I vetri di una casa brillano da fuori quando dentro c'è la luce accesa
## (Household.lights_on: il padrone è in casa, sveglio, ed è buio). Così di notte
## si vede chi è a casa. La luce vera dentro la stanza è world/house_light.gd.
## Va messo come figlio del modello della casa (che ha il nodo "Vetri").
## Generato da tools/modelli/genera_paese.py.

@export var house_id: StringName

var lit := false
var _glass: MeshInstance3D
var _check := 0.0

static var _glow: StandardMaterial3D


func _ready() -> void:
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
	var h: Household = WorldState.households.get(house_id)
	var want := h != null and h.lights_on
	if want != lit:
		lit = want
		if _glass != null:
			_glass.material_override = _glow if lit else null
