extends CanvasLayer
## Indicatore "visto / nascosto" in alto al centro: quanto gli NPC si stanno
## accorgendo del giocatore (Awareness in sim/perception/). Compare solo quando
## sei accovacciato (scelta dell'utente, 13/12/2026); resta visibile anche mentre
## frughi nelle tasche di qualcuno (chi fruga resta accovacciato). Creato da codice dal giocatore (player.gd).

const HIDDEN_COLOR := Color(0.55, 0.75, 0.6)
const SUSPICIOUS_COLOR := Color(0.95, 0.8, 0.3)
const SEEN_COLOR := Color(0.95, 0.35, 0.3)

var _player: Character
var _label: Label
var _bar: ProgressBar


func _ready() -> void:
	layer = 11  # sopra la finestra dell'inventario (le tasche)
	_player = get_parent() as Character
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.position = Vector2(-90, 14)
	box.custom_minimum_size = Vector2(180, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	box.add_child(_label)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(180, 6)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_bar)
	visible = false


func _process(_delta: float) -> void:
	if _player == null:
		return
	var best := WorldState.strongest_awareness_of(_player.character_id)
	var aw: Awareness = best.get("awareness")
	var level := aw.level if aw != null else 0.0
	var pockets: bool = _player.get(&"pocket_victim") != null
	var locked: bool = _player.has_method("controls_locked") and _player.controls_locked()
	visible = (not locked or pockets) and (_player.is_crouching or pockets)
	if not visible:
		return
	var text := ""
	var color := HIDDEN_COLOR
	if aw != null and aw.detected:
		var seer := best["mind"] as NpcMind
		text = "VISTO  ·  %s" % Acquaintance.shown_name(WorldState.player_knowledge, seer.npc_id, seer.display_name)
		color = SEEN_COLOR
	elif aw != null and aw.state() == Awareness.State.SUSPICIOUS:
		text = "TI SENTONO..."
		color = SUSPICIOUS_COLOR
	else:
		text = "NASCOSTO"
	var h: Household = WorldState.household_of(_player.current_house)
	if PerceptionRules.light_at(GameClock.time.hour(), _player.is_indoor, h != null and h.lights_on) < 0.3:
		text += "  ·  buio"
	if _player.current_house != &"" and _player.current_house != _player.character_id:
		text += "  ·  casa d'altri"
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	_bar.value = level
	_bar.modulate = color
