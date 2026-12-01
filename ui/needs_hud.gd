class_name NeedsHud
extends CanvasLayer
## I bisogni del giocatore, sempre in vista in basso a destra (salute e fiato sono a
## sinistra, la barra rapida al centro): fame, sete, sonno, igiene, bagno (NeedRules.PLAYER_NEEDS). Una barra che si
## svuota diventa rossiccia sotto LOW e lampeggia sotto URGENT; quando un bisogno
## scende sotto una soglia, un avviso breve nell'HUD ("Hai sete."). Resta visibile
## anche mentre si dorme o si beve a un mobile (world/mobile_uso.gd), per vedere le
## barre che si riempiono. Lo crea actors/player/player.gd; legge l'AgentState.

const LOW := 25.0
const URGENT := 10.0
const COLORS := {
	&"fame": Color(0.78, 0.58, 0.36),
	&"sete": Color(0.45, 0.62, 0.78),
	&"energia": Color(0.62, 0.56, 0.78),
	&"igiene": Color(0.52, 0.7, 0.5),
	&"bagno": Color(0.82, 0.76, 0.42),
}
## Gli avvisi: [sotto LOW, sotto URGENT].
const WARNINGS := {
	&"fame": ["Hai fame.", "Stai morendo di fame."],
	&"sete": ["Hai sete.", "Hai la gola riarsa: devi bere."],
	&"energia": ["Hai sonno.", "Non ti reggi in piedi dal sonno."],
	&"igiene": ["Cominci a puzzare.", "Puzzi da far scappare le capre."],
	&"bagno": ["Ti scappa.", "Ti scappa forte: trova un bagno, o un secchio."],
}

var _player: Character
var _bars: Dictionary = {}    # need_id -> ProgressBar
var _labels: Dictionary = {}  # need_id -> Label
var _warned: Dictionary = {}  # need_id -> 0 niente, 1 basso, 2 urgente
var _accidents := 0
var _blink := 0.0
var _root: Control


func _init() -> void:
	name = "Bisogni"
	layer = 5


func _ready() -> void:
	_player = get_parent() as Character
	_root = VBoxContainer.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.offset_right = -24
	_root.offset_bottom = -22
	_root.add_theme_constant_override("separation", 6)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	for row: Array in NeedRules.PLAYER_NEEDS:
		var id: StringName = row[0]
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.custom_minimum_size = Vector2(200, 0)
		var label := UiStyle.label(NeedRules.LABELS[id], 11, UiStyle.TEXT_DIM)
		label.custom_minimum_size = Vector2(44, 0)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		label.add_theme_constant_override("outline_size", 3)
		cell.add_child(label)
		var bar := UiStyle.bar(COLORS[id], 4.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(bar)
		_root.add_child(cell)
		_bars[id] = bar
		_labels[id] = label


func _process(delta: float) -> void:
	var agent := _player.agent if _player != null else null
	var locked: bool = _player != null and _player.has_method("controls_locked") and _player.call("controls_locked")
	visible = agent != null and not agent.needs.is_empty() and (not locked or WorldState.player_doing != null)
	if not visible:
		return
	_blink = fmod(_blink + delta * 3.0, TAU)
	for id: StringName in _bars:
		var need: Need = agent.needs.get(id)
		var bar: ProgressBar = _bars[id]
		bar.visible = need != null
		if need == null:
			continue
		bar.value = need.value
		var low := need.value < LOW
		bar.modulate = Color.WHITE if not low else UiStyle.WARNING.lerp(Color.WHITE, 0.3)
		if need.value < URGENT:
			bar.modulate.a = 0.55 + 0.45 * absf(sin(_blink))
		(_labels[id] as Label).add_theme_color_override("font_color", UiStyle.HIGHLIGHT if low else UiStyle.TEXT_DIM)
		_warn(id, need.value)
	if agent.accidents > _accidents:
		_accidents = agent.accidents
		_toast("Non ce l'hai fatta... Ora serve proprio una lavata.")


func _warn(id: StringName, value: float) -> void:
	var level := 2 if value < URGENT else (1 if value < LOW else 0)
	var before: int = _warned.get(id, 0)
	_warned[id] = level
	if level > before and WorldState.player_doing == null:
		_toast(WARNINGS[id][level - 1])


func _toast(text: String) -> void:
	var hud := get_parent().get_node_or_null(^"Hud") if get_parent() != null else null
	if hud != null and hud.has_method("toast"):
		hud.toast(text)
