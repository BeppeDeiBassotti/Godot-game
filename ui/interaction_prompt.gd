extends CanvasLayer
## Mirino (un puntino) e, appena sotto, il suggerimento contestuale con il tasto
## disegnato ("[E] raccogli Mela"); sotto ancora, se la roba è di qualcuno, di chi è.
## Mostra anche per qualche secondo i messaggi delle serrature.
## Gli oggetti guardati danno il testo con interaction_hint() nella forma
## "E: fai qualcosa", più parti separate da "·"; qui il tasto diventa un tasto disegnato.
## Raccolto e posato li annuncia l'HUD (ui/hud.gd).

const MESSAGE_SECONDS := 3.5

var _player: Node
var _message := ""
var _message_left := 0.0
var _shown := ""

var _dot: Panel
var _panel: PanelContainer
var _row: HBoxContainer
var _note: Label


func _ready() -> void:
	# I nodi della scena (il "+" e la vecchia etichetta) restano ma non si vedono più.
	for old: Node in [get_node_or_null(^"Center"), get_node_or_null(^"Suggerimento")]:
		if old != null:
			(old as CanvasItem).visible = false
	_build()
	_player = get_tree().get_first_node_in_group(&"player")
	if _player is Character:
		(_player as Character).lock_message.connect(_show)


func _build() -> void:
	_dot = Panel.new()
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(0.91, 0.89, 0.82, 0.85)
	ds.set_corner_radius_all(3)
	ds.border_color = Color(0, 0, 0, 0.5)
	ds.set_border_width_all(1)
	_dot.add_theme_stylebox_override("panel", ds)
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.offset_left = -3
	_dot.offset_top = -3
	_dot.offset_right = 3
	_dot.offset_bottom = 3
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)

	var holder := VBoxContainer.new()
	holder.set_anchors_preset(Control.PRESET_CENTER)
	holder.grow_horizontal = Control.GROW_DIRECTION_BOTH
	holder.offset_top = 26
	holder.offset_bottom = 26
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_panel = PanelContainer.new()
	var ps := UiStyle.panel_box(0, Color(0.07, 0.08, 0.09, 0.72))
	ps.content_margin_left = 10
	ps.content_margin_right = 10
	ps.content_margin_top = 5
	ps.content_margin_bottom = 5
	ps.set_border_width_all(0)
	ps.set_corner_radius_all(4)
	_panel.add_theme_stylebox_override("panel", ps)
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	_panel.add_child(col)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 6)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_row)
	_note = UiStyle.label("", 11, UiStyle.TEXT_DIM)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_note)
	_panel.visible = false


func _process(delta: float) -> void:
	# Durante un dialogo (o un'altra interfaccia che blocca i comandi) mirino e suggerimenti spariscono.
	var locked: bool = _player != null and _player.has_method("controls_locked") and _player.controls_locked()
	visible = not locked
	if locked:
		return
	# mirando con un'arma si guarda solo nelle sue tacche (o nel cannocchiale): niente puntino
	var aim_fov: Variant = _player.get("aim_fov") if _player != null else null
	_dot.visible = not (aim_fov is float and aim_fov > 0.0)
	if _message_left > 0.0:
		_message_left -= delta
		_set_text(_message, "")
		return
	_set_text(_hint_text(), _owner_note())


func _hint_text() -> String:
	if _player == null or not _player.has_method("looked_at"):
		return ""
	var target: Node = _player.looked_at()
	var text := ""
	if target != null and target.has_method("interaction_hint"):
		text = target.interaction_hint()
	elif target != null and target.has_method("interact"):
		text = "E: parla" if target.is_in_group(&"npc") else "E: usa"
	if target != null and _player is Character:
		var lock_text := (_player as Character).lock_hint(target)
		if lock_text != "":
			text = lock_text if text == "" else "%s   ·   %s" % [text, lock_text]
	return text


## Per un oggetto da raccogliere che ha un padrone: di chi è.
func _owner_note() -> String:
	var target: Node = _player.looked_at() if _player != null and _player.has_method("looked_at") else null
	if target is Pickup:
		var owner_id := (target as Pickup).owner_id
		if (target as Pickup).instance != null:
			owner_id = (target as Pickup).instance.owner_id
		if owner_id != &"" and owner_id != AgentState.PLAYER_ID:
			var bulky := not GrabRules.can_pocket((target as Pickup).definition)
			return "di %s · %s è un furto" % [String(owner_id).capitalize().replace("_", " "), "portarlo via" if bulky else "prenderlo"]
	return ""


## Ricostruisce il riquadro solo se il testo è cambiato.
func _set_text(text: String, note: String) -> void:
	var key := text + "|" + note
	if key == _shown:
		return
	_shown = key
	for child in _row.get_children():
		child.queue_free()
	_panel.visible = text != ""
	_note.text = note
	_note.visible = note != ""
	if text == "":
		return
	var first := true
	for part in text.split("·", false):
		var p := part.strip_edges()
		if p == "":
			continue
		if not first:
			_row.add_child(UiStyle.label("·", 13, UiStyle.TEXT_DIM))
		first = false
		var colon := p.find(": ")
		if colon > 0 and colon <= 8:  # "E", "Clic", "Tieni E"
			_row.add_child(UiStyle.keycap(p.substr(0, colon), 12))
			_row.add_child(UiStyle.label(p.substr(colon + 2), 14, UiStyle.TEXT))
		else:
			_row.add_child(UiStyle.label(p, 14, UiStyle.TEXT))


func _show(text: String, seconds := MESSAGE_SECONDS) -> void:
	_message = text
	_message_left = seconds
