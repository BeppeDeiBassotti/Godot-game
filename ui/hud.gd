class_name GameHud
extends CanvasLayer
## L'HUD in gioco, sobrio come chiede docs/STILE.md:
## - in basso al centro la barra rapida (tasti 1–6, sim/inventory/hotbar.gd) con
##   icone, quantità e colpi, più la mano sinistra e lo zaino;
## - sopra la barra la salute, solo quando si è feriti, il fiato quando non è pieno, e per un attimo il nome
##   dell'oggetto appena preso in mano con i tasti per usarlo;
## - a sinistra gli avvisi brevi ("+ Porcino"), che svaniscono;
## - in alto a destra data, ora e tempo.
## Sparisce quando un'interfaccia blocca i comandi (inventario, dialogo...).
## Lo crea actors/player/player.gd; legge tutto da Character/AgentState e dalle mani.

const TOAST_SECONDS := 3.0
const MAX_TOASTS := 4
const NAME_SECONDS := 2.2
const WEATHER_NAMES := ["sereno", "velato", "nebbioso"]

var _player: Character
var _hands: Node
var _bar_cells: Array[ItemCell] = []
var _off_cell: ItemCell
var _back_cell: ItemCell
var _health_row: Control
var _health: ProgressBar
var _stamina_row: Control
var _stamina: ProgressBar
var _name_label: Label
var _name_left := 0.0
var _toasts: VBoxContainer
var _clock: Label
var _dirty := true


func _init() -> void:
	name = "Hud"
	layer = 5


func _ready() -> void:
	_player = get_parent() as Character
	_build()
	if _player != null:
		_player.picked_up.connect(func(item: ItemInstance) -> void: toast("+ %s" % item.display_name))
		_player.dropped.connect(func(item: ItemInstance) -> void: toast("− %s" % item.display_name, true))
		_player.equipped_changed.connect(_on_equipped_changed)
		_player.equipment_changed.connect(func(_s: StringName, _i: ItemInstance) -> void: _dirty = true)
	WorldState.overheard.connect(func(m: Memory, _who: StringName) -> void: toast("Hai sentito: %s" % MemoryText.describe(m, {})))
	SaveSystem.saved.connect(func(slot: String) -> void:
		toast("Partita salvata" if slot == SaveSystem.SLOT_MANUAL else "Salvataggio automatico", slot != SaveSystem.SLOT_MANUAL))
	SaveSystem.loaded.connect(func(_slot: String) -> void: toast("Partita caricata"))
	SaveSystem.failed.connect(func(message: String) -> void: toast(message, true))
	ItemIcons.shared(get_tree()).icon_ready.connect(func(_id: StringName) -> void: _dirty = true)


func _build() -> void:
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -16
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)

	_name_label = UiStyle.label("", 14, UiStyle.TEXT)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_name_label.add_theme_constant_override("outline_size", 4)
	bottom.add_child(_name_label)

	_health_row = HBoxContainer.new()
	_health_row.add_theme_constant_override("separation", 8)
	_health_row.custom_minimum_size = Vector2(360, 0)
	_health_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hl := UiStyle.label("salute", 11, UiStyle.TEXT_DIM)
	_health_row.add_child(hl)
	_health = UiStyle.bar(UiStyle.HEALTH, 5.0)
	_health.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_health.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_health_row.add_child(_health)
	bottom.add_child(_health_row)

	# fiato: solo quando non è pieno (correre, colpire, parare)
	_stamina_row = HBoxContainer.new()
	_stamina_row.add_theme_constant_override("separation", 8)
	_stamina_row.custom_minimum_size = Vector2(360, 0)
	_stamina_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stamina_row.add_child(UiStyle.label("fiato", 11, UiStyle.TEXT_DIM))
	_stamina = UiStyle.bar(UiStyle.STAMINA, 4.0)
	_stamina.max_value = BlockRules.STAMINA_MAX
	_stamina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stamina.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stamina_row.add_child(_stamina)
	bottom.add_child(_stamina_row)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(row)
	for i in Hotbar.SIZE:
		var cell := ItemCell.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.set_key(str(i + 1))
		row.add_child(cell)
		_bar_cells.append(cell)
	var sep := ColorRect.new()
	sep.color = UiStyle.EDGE
	sep.custom_minimum_size = Vector2(1, 40)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sep)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	row.add_child(gap)
	_off_cell = ItemCell.new()
	_off_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_off_cell.set_key("sx")
	row.add_child(_off_cell)
	_back_cell = ItemCell.new()
	_back_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_back_cell)

	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_left = 24
	_toasts.offset_bottom = -110
	_toasts.add_theme_constant_override("separation", 4)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)

	_clock = UiStyle.label("", 13, UiStyle.TEXT)
	_clock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock.offset_right = -20
	_clock.offset_top = 14
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_clock.add_theme_constant_override("outline_size", 4)
	add_child(_clock)


func _process(delta: float) -> void:
	var locked: bool = _player != null and _player.has_method("controls_locked") and _player.call("controls_locked")
	visible = not locked
	if locked or _player == null or _player.agent == null:
		return
	if _hands == null:
		_hands = get_tree().get_first_node_in_group(&"mani")
		if _hands != null:
			_hands.connect(&"hud_changed", func() -> void: _dirty = true)
		if _player.inventory != null:
			_player.inventory.changed.connect(func() -> void: _dirty = true)
	if _dirty:
		_dirty = false
		_refresh_bar()
	var health := _player.agent.condition.health
	_health_row.visible = health < 99.5
	_health.value = health
	var breath := _player.stamina()
	_stamina_row.visible = breath < BlockRules.STAMINA_MAX - 0.5
	_stamina.value = breath
	# senza fiato la barra si fa rossiccia: non si corre finché non torna
	_stamina.modulate = UiStyle.WARNING if breath < BlockRules.SPRINT_FROM else Color.WHITE
	_name_left = maxf(0.0, _name_left - delta)
	_name_label.modulate.a = clampf(_name_left / 0.5, 0.0, 1.0)
	var t := GameClock.time
	var h := t.hour()
	_clock.text = "%s · %02d:%02d\n%s" % [t.date_string(), int(h), int(fmod(h, 1.0) * 60.0), WEATHER_NAMES[Weather.for_day(t.day())]]


func _refresh_bar() -> void:
	var agent := _player.agent
	var held := _player.equipped
	for i in Hotbar.SIZE:
		var item := agent.hotbar.item_at(i)
		var cell := _bar_cells[i]
		cell.show_item(item, _count_of(item), _ammo(item))
		cell.set_selected(item != null and item == held)
	var off := agent.equipped_in(AgentState.SLOT_OFF)
	_off_cell.show_item(off)
	_off_cell.visible = off != null
	var back := agent.equipped_in(AgentState.SLOT_BACK)
	_back_cell.show_item(back)
	_back_cell.visible = back != null


## Quanti oggetti dello stesso tipo ci sono nell'inventario (la mela "×3").
func _count_of(item: ItemInstance) -> int:
	return _player.inventory.count(item.item_id) if item != null else 0


func _ammo(item: ItemInstance) -> String:
	return _hands.call(&"ammo_text", item) if _hands != null and item != null else ""


func _on_equipped_changed(item: ItemInstance) -> void:
	_dirty = true
	_name_left = NAME_SECONDS if item != null else 0.0
	if item != null:
		_name_label.text = "%s   ·   %s" % [item.display_name, _use_hint(item)]


## I tasti per usare l'oggetto appena preso in mano.
static func _use_hint(item: ItemInstance) -> String:
	var def := item.definition
	if def == null:
		return "G: posa"
	if def.has_tag(&"arma_da_fuoco"):
		return "clic: spara · R: ricarica"
	if def.has_tag(&"arma_bianca"):
		return "clic: colpisci"
	if def.has_tag(&"cibo"):
		return "clic: mangia"
	if def.is_key():
		return "F sulla porta: chiudi o apri"
	return "G: posa"


## Un avviso breve a sinistra, che svanisce da solo.
func toast(text: String, faded := false) -> void:
	var panel := PanelContainer.new()
	var style := UiStyle.panel_box(0, UiStyle.PANEL)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	style.border_width_left = 2
	style.border_color = UiStyle.TEXT_DIM if faded else UiStyle.WEAR
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(UiStyle.label(text, 13, UiStyle.TEXT))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_child(panel)
	while _toasts.get_child_count() > MAX_TOASTS:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var tw := panel.create_tween()
	tw.tween_interval(TOAST_SECONDS)
	tw.tween_property(panel, "modulate:a", 0.0, 0.6)
	tw.tween_callback(panel.queue_free)
