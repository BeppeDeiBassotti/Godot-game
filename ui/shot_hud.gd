class_name ShotHud
extends CanvasLayer
## Quando qualcuno ti spara (o ti picchia), lo devi capire al volo. Lo crea player.gd.
##   - un colpo preso: archi rossi attorno al mirino dalla parte da cui è arrivato (girano
##     con te), bordi dello schermo rossi che si spengono, scossone alla camera, botto sordo
##   - un proiettile che ti passa vicino: arco giallo dalla parte dello sparo, fischio,
##     piccolo sobbalzo, bordi gialli appena accennati
## I conti stanno in sim/combat/shot_feedback.gd; chi spara chiama shot_passed()
## (world/effects/shot_fx.gd). Solo interfaccia: la camera la sposta lo scossone, niente
## di più. Superfici piatte e linee sono solo di schermo (HUD), non sui modelli 3D.

const RING_RADIUS := 0.2        # raggio dell'arco, in frazione dell'altezza dello schermo
const ARC_HALF := 0.32          # mezza apertura dell'arco di un colpo preso (radianti)
const ARC_HALF_NEAR := 0.2
const HIT_COLOR := Color(0.9, 0.12, 0.1)
const NEAR_COLOR := Color(1.0, 0.82, 0.25)
const MAX_INDICATORS := 6
const KICK_RECOVER := 9.0

const EDGE_SHADER := """
shader_type canvas_item;
uniform vec4 color : source_color = vec4(0.9, 0.1, 0.1, 1.0);
uniform float amount = 0.0;
void fragment() {
	float v = smoothstep(0.18, 0.78, length(UV - 0.5) * 1.5);
	COLOR = vec4(color.rgb, v * amount);
}
"""

class Indicator:
	var source: Vector3     # direzione, nel mondo, da cui arriva (dal giocatore verso la fonte)
	var life := 0.0
	var strength := 1.0
	var hit := true

var _wounds_said := ""  # le ferite già dette con un avviso
var _player: Character
var _cam: Camera3D
var _draw: Control
var _edge: ColorRect
var _edge_mat: ShaderMaterial
var _indicators: Array[Indicator] = []
var _edge_left := 0.0
var _edge_total := 0.5
var _edge_strength := 0.0
var _kick := Vector2.ZERO  # beccheggio e rollio della camera (radianti)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 8
	add_to_group(&"shot_hud")
	_player = get_parent() as Character
	_cam = _player.get(&"camera") as Camera3D if _player != null else null
	_rng.randomize()
	_edge = ColorRect.new()
	_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = EDGE_SHADER
	_edge_mat = ShaderMaterial.new()
	_edge_mat.shader = shader
	_edge.material = _edge_mat
	add_child(_edge)
	_draw = Control.new()
	_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_on_draw)
	add_child(_draw)
	if _player != null:
		_player.got_hit.connect(_on_got_hit)


## Un colpo preso: da dove, quanto forte.
func _on_got_hit(attacker_id: StringName, damage: float, down: bool) -> void:
	var dir := _player.last_hit_dir
	var from := -dir
	if from.length() < 0.01:
		var who := _find(attacker_id)
		from = who.global_position - _player.global_position if who != null else Vector3.BACK
	var strength := ShotFeedback.hit_strength(damage, 100.0)
	_add(from, strength, true)
	_flash(HIT_COLOR, strength, 0.45 + 0.4 * strength)
	kick(2.0 + 5.0 * strength, _rng.randf_range(-3.0, 3.0) * (0.5 + strength))
	if damage >= 6.0 or down:
		Audio.play_ui(&"colpo_subito", -3.0 + 3.0 * strength)
	_say_wounds()


## Dice con un avviso le ferite nuove (Wounds): "Ferita: gamba destra grave".
func _say_wounds() -> void:
	if _player.agent == null:
		return
	var w := _player.agent.condition.wounds
	var now := w.describe()
	if now != "" and now != _wounds_said:
		var text := "Ferite: %s" % now
		if not w.can_stand():
			text += ". Le gambe non ti reggono."
		elif w.limps():
			text += ". Zoppichi."
		if w.working_arms() == 0:
			text += " Non riesci a usare le braccia."
		elif w.working_arms() == 1:
			text += " Il %s non lo usi più." % Wounds.NAMES[Wounds.ARM_R if w.arm_out(Wounds.ARM_R) else Wounds.ARM_L]
		if w.is_bleeding():
			text += " Perdi sangue: fasciati con delle bende, o vai dal medico."
		for c in _player.get_children():
			if c.has_method(&"toast"):
				c.toast(text)
				break
	_wounds_said = now


## Un proiettile è partito da `origin` e finisce in `end`: se è passato vicino lo fai sentire.
func shot_passed(origin: Vector3, end: Vector3) -> void:
	if _player == null or _cam == null:
		return
	var eye := _cam.global_position
	var c := ShotFeedback.closeness(origin, end, eye)
	if c <= 0.0:
		return
	_add(origin - eye, c, false)
	_flash(NEAR_COLOR, 0.35 * c, 0.3)
	kick(0.6 + 1.6 * c, _rng.randf_range(-1.0, 1.0))
	# il fischio nasce dal punto della traiettoria più vicino a te
	var ab := end - origin
	var t := clampf((eye - origin).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	Audio.play_at(&"fischio_proiettile", origin + ab * t, -2.0 + 4.0 * c, 40.0, 0.1)


## Scossone alla camera: `pitch_deg` verso l'alto, `roll_deg` di lato.
func kick(pitch_deg: float, roll_deg: float) -> void:
	_kick += Vector2(deg_to_rad(pitch_deg), deg_to_rad(roll_deg))
	_kick = _kick.clamp(Vector2(-0.2, -0.12), Vector2(0.2, 0.12))


func _add(from: Vector3, strength: float, hit: bool) -> void:
	var ind := Indicator.new()
	ind.source = from
	ind.strength = strength
	ind.hit = hit
	ind.life = ShotFeedback.INDICATOR_SECONDS if hit else ShotFeedback.INDICATOR_SECONDS * 0.6
	_indicators.append(ind)
	while _indicators.size() > MAX_INDICATORS:
		_indicators.pop_front()


func _flash(color: Color, strength: float, seconds: float) -> void:
	if strength < _edge_strength * (_edge_left / maxf(_edge_total, 0.01)):
		return  # c'è già un lampo più forte in corso
	_edge_mat.set_shader_parameter(&"color", color)
	_edge_strength = strength
	_edge_left = seconds
	_edge_total = seconds


func _process(delta: float) -> void:
	if _edge_left > 0.0:
		_edge_left = maxf(0.0, _edge_left - delta)
		var k := _edge_left / maxf(_edge_total, 0.01)
		_edge_mat.set_shader_parameter(&"amount", _edge_strength * k * k)
	for ind in _indicators:
		ind.life -= delta
	_indicators = _indicators.filter(func(i: Indicator) -> bool: return i.life > 0.0)
	_draw.queue_redraw()
	if _player != null and _cam != null:
		_kick = _kick.move_toward(Vector2.ZERO, delta * KICK_RECOVER * maxf(_kick.length(), 0.02))
		_cam.rotation.x = _kick.x
		_cam.rotation.z = _kick.y


func _on_draw() -> void:
	if _player == null or _cam == null:
		return
	var c := _draw.size / 2.0
	var forward := -_cam.global_basis.z
	var radius := _draw.size.y * RING_RADIUS
	for ind in _indicators:
		var fade := clampf(ind.life / (ShotFeedback.INDICATOR_SECONDS * 0.5), 0.0, 1.0)
		var b := ShotFeedback.bearing(forward, ind.source)
		var base := HIT_COLOR if ind.hit else NEAR_COLOR
		var half := ARC_HALF if ind.hit else ARC_HALF_NEAR
		var thick := (18.0 + 22.0 * ind.strength) if ind.hit else (8.0 + 8.0 * ind.strength)
		var col := Color(base.r, base.g, base.b, (0.55 + 0.4 * ind.strength) * fade)
		_wedge(c, radius, thick, b - half, b + half, col)
		# la punta, verso l'esterno: dice "da lì"
		var dir := Vector2(sin(b), -cos(b))
		var tip := c + dir * (radius + thick + 14.0)
		var side := Vector2(-dir.y, dir.x) * (7.0 + 4.0 * ind.strength)
		_draw.draw_colored_polygon(PackedVector2Array([tip, c + dir * (radius + thick) + side, c + dir * (radius + thick) - side]), col)


## Un pezzo di corona tra due angoli (0 = in alto, in senso orario), pieno.
func _wedge(c: Vector2, radius: float, thick: float, a0: float, a1: float, col: Color) -> void:
	var steps := 10
	var pts := PackedVector2Array()
	for i in steps + 1:
		var a := lerpf(a0, a1, float(i) / steps)
		pts.append(c + Vector2(sin(a), -cos(a)) * (radius + thick))
	for i in steps + 1:
		var a := lerpf(a1, a0, float(i) / steps)
		pts.append(c + Vector2(sin(a), -cos(a)) * radius)
	_draw.draw_colored_polygon(pts, col)


func _find(id: StringName) -> Node3D:
	for n in get_tree().get_nodes_in_group(&"character"):
		if n is Character and (n as Character).character_id == id:
			return n as Node3D
	return null
