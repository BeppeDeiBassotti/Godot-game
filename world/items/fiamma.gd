class_name Flame
extends Node3D
## La fiamma di una candela o di una fiaccola: un volume pieno e luminoso e la sua luce che
## balla. Sta attaccata al modello in mano (HandsLight) o all'oggetto posato (Pickup) e si
## toglie da sola quando l'oggetto è spento (regole in FireRules, stato in ItemInstance).

const NODE_NAME := ^"Fiamma"
## Per tipo: altezza della punta del modello, misure della fiamma, luce.
const LOOKS := {
	FireRules.CANDLE: {"top": 0.172, "radius": 0.011, "height": 0.045, "energy": 0.75, "range": 5.0, "color": Color(1.0, 0.72, 0.4)},
	FireRules.TORCH: {"top": 0.29, "radius": 0.04, "height": 0.14, "energy": 1.7, "range": 9.0, "color": Color(1.0, 0.6, 0.28)},
}
## Un oggetto posato che si inclina oltre questo (coseno) si spegne: la candela rovesciata.
const UPRIGHT := 0.5
## La cera accesa lascia passare un po' di luce: un velo caldo sul modello (la luce sta sopra
## la punta, senza questo il fusto resterebbe nero).
const WAX_GLOW := Color(1.0, 0.7, 0.4, 0.4)
## In mano la luce sta un po' verso chi guarda, così rischiara anche la mano.
const TOWARDS_EYES := 0.55
## Oltre questi metri la luce sfuma e poi non si calcola.
const LIGHT_FAR := 40.0

var item: ItemInstance
## Vero per un oggetto posato: se si rovescia si spegne.
var falls_over := false
var _light: OmniLight3D
var _look: Dictionary
var _time := 0.0


## Mette la fiamma su `holder` se `item` è acceso e non c'è già.
static func attach(holder: Node3D, p_item: ItemInstance, p_falls_over := false) -> void:
	if holder == null or not FireRules.is_lit(p_item, GameClock.time.total_hours) or holder.has_node(NODE_NAME):
		return
	var flame := Flame.new()
	flame.name = String(NODE_NAME)
	flame.item = p_item
	flame.falls_over = p_falls_over
	holder.add_child(flame)


func _ready() -> void:
	_look = LOOKS[FireRules.CANDLE if FireRules.is_candle(item) else FireRules.TORCH]
	_time = float(item.uid % 97)  # due candele vicine non tremano insieme
	var height: float = _look["height"]
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = _look["radius"]
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = _look["top"] + height * 0.5
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	_light = OmniLight3D.new()
	_light.light_color = _look["color"]
	_light.light_energy = _look["energy"]
	_light.omni_range = _look["range"]
	_light.omni_attenuation = 1.3
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = LIGHT_FAR - 10.0
	_light.distance_fade_length = 10.0
	_light.position.y = _look["top"] + height
	add_child(_light)
	if FireRules.is_candle(item):
		_set_wax_glow(true)


func _exit_tree() -> void:
	_set_wax_glow(false)


## Il velo caldo sulla cera, messo e tolto con la fiamma.
func _set_wax_glow(on: bool) -> void:
	var veil: StandardMaterial3D = null
	if on:
		veil = StandardMaterial3D.new()
		veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		veil.albedo_color = WAX_GLOW
	for node in get_parent().find_children("Modello", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = veil


func _process(delta: float) -> void:
	var now := GameClock.time.total_hours
	if falls_over and FireRules.is_lit(item, now) and global_basis.y.normalized().y < UPRIGHT:
		FireRules.put_out(item, now)
	if not FireRules.is_lit(item, now):
		FireRules.put_out(item, now)  # finita da sola: la cera è zero
		queue_free()
		return
	_time += delta
	if not falls_over:
		var camera := get_viewport().get_camera_3d()
		var tip := to_global(Vector3.UP * (float(_look["top"]) + float(_look["height"])))
		if camera != null:
			_light.global_position = tip.lerp(camera.global_position, TOWARDS_EYES)
	var energy: float = _look["energy"]
	_light.light_energy = energy * (1.0 + 0.1 * sin(_time * 9.0) + 0.07 * sin(_time * 17.0 + 1.3))
