extends CanvasLayer
## Finestra dell'inventario (Tab): le caselle in griglia, peso e caselle usate,
## cosa c'è nella mano principale, nella mano secondaria e sulla schiena (zaino).
## Mostra l'inventario del Character di cui è figlia (il giocatore), ma funziona
## con qualsiasi Character: tutto passa da Character.equip() / drop() e da
## AgentState, che sono gli stessi per gli NPC.
##
## Comandi: Tab o Esc chiude · clic su una casella la seleziona · tasto destro la
## mette nella mano principale · i pulsanti in basso fanno il resto.
##
## Aperta da un contenitore (open_container, chiamata da Player.show_container)
## mostra a destra anche le sue caselle: si prende e si mette dentro.
## "Esamina" apre la vista 3D dell'oggetto (ItemInspector).

const LOCK_SOURCE := &"inventario"
const CELL_SIZE := Vector2(68, 68)
const COLUMNS := 6

## Colore di fondo delle caselle per categoria (prima tag che corrisponde).
const CATEGORY_COLORS := {
	&"cibo": Color(0.28, 0.4, 0.22),
	&"arma_da_fuoco": Color(0.45, 0.2, 0.18),
	&"arma_bianca": Color(0.42, 0.26, 0.2),
	&"munizioni": Color(0.45, 0.38, 0.16),
	&"attrezzo": Color(0.32, 0.3, 0.28),
	&"zaino": Color(0.3, 0.35, 0.22),
	&"combustibile": Color(0.38, 0.27, 0.16),
}
const DEFAULT_COLOR := Color(0.26, 0.27, 0.3)
const EMPTY_COLOR := Color(0.18, 0.18, 0.2, 0.9)
## Bordo delle caselle che sono anche in uno slot.
const SLOT_COLORS := {
	&"mano_principale": Color(1.0, 0.7, 0.25),
	&"mano_secondaria": Color(0.45, 0.7, 1.0),
	&"schiena": Color(0.55, 0.9, 0.45),
}
const SLOT_LABELS := {
	&"mano_principale": "Mano principale",
	&"mano_secondaria": "Mano secondaria",
	&"schiena": "Zaino",
}
## Come si dice nel dettaglio dove si trova l'oggetto.
const SLOT_WHERE := {
	&"mano_principale": "in mano (principale)",
	&"mano_secondaria": "in mano (secondaria)",
	&"schiena": "indossato",
}

var character: Character
var is_open := false

var _selected: ItemInstance
var _root: Control
var _grid: GridContainer
var _slot_buttons: Dictionary = {}  # slot -> Button
var _capacity_label: Label
var _weight_bar: ProgressBar
var _hint_backpack: Label
var _detail_title: Label
var _detail_text: Label
var _status: Label
var _btn_main: Button
var _btn_off: Button
var _btn_back: Button
var _btn_drop: Button
var _status_left := 0.0
var _title: Label
var _btn_take: Button
## Presa speciale per le tasche degli NPC (vedi open_container()).
var _take_hook: Callable = Callable()
var _btn_put: Button
var _btn_inspect: Button
var _btn_copy: Button
var _inspector: ItemInspector
## Contenitore aperto (comodino, baule...) o null.
var _container: Inventory
var _container_title := ""
var _selected_in_container := false
var _container_box: VBoxContainer
var _container_label: Label
var _container_grid: GridContainer
var _container_capacity: Label


func _ready() -> void:
	layer = 10
	character = get_parent() as Character
	_build()
	_root.visible = false


func _process(delta: float) -> void:
	if _status_left > 0.0:
		_status_left -= delta
		if _status_left <= 0.0:
			_status.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if is_open and _inspector.visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"inventory")):
		_inspector.close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"inventory"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	if character == null or character.agent == null:
		return
	# Non aprirla sopra un'altra interfaccia (es. un dialogo) che ha già bloccato i comandi.
	if character.has_method("controls_locked") and character.controls_locked():
		return
	is_open = true
	_root.visible = true
	if not character.inventory.changed.is_connected(_refresh):
		character.inventory.changed.connect(_refresh)
		character.equipment_changed.connect(_on_equipment_changed)
	if character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, true)
	_title.text = "Inventario" if _container == null else "Inventario  ·  %s" % _container_title
	_container_box.visible = _container != null
	_refresh()


## Apre l'inventario affiancato a un contenitore (comodino, baule, frigo...).
## `take_hook` (facoltativo) sostituisce la presa normale: riceve l'oggetto e
## restituisce un messaggio ("" = fatto). Lo usano le tasche degli NPC (furto),
## dove non si può neanche mettere dentro niente.
func open_container(inventory: Inventory, title: String, take_hook: Callable = Callable()) -> void:
	if is_open:
		close()
	_container = inventory
	_container_title = title
	_take_hook = take_hook
	if not _container.changed.is_connected(_refresh):
		_container.changed.connect(_refresh)
	open()
	if not is_open:
		_forget_container()


func close() -> void:
	is_open = false
	_root.visible = false
	_inspector.close()
	_forget_container()
	if character != null and character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, false)


# --- Costruzione dell'interfaccia --------------------------------------------

func _forget_container() -> void:
	if _container != null and _container.changed.is_connected(_refresh):
		_container.changed.disconnect(_refresh)
	_container = null
	_take_hook = Callable()
	if _selected_in_container:
		_selected = null
		_selected_in_container = false


func _build() -> void:
	_root = Control.new()
	_root.name = "Schermo"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.09, 0.1, 0.94)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	panel.add_child(main)

	_title = Label.new()
	_title.text = "Inventario"
	_title.add_theme_font_size_override("font_size", 20)
	main.add_child(_title)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	main.add_child(body)

	# Colonna sinistra: cosa si ha addosso.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)
	var worn := Label.new()
	worn.text = "Addosso"
	worn.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	left.add_child(worn)
	for slot in AgentState.SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 52)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.pressed.connect(_on_slot_pressed.bind(slot))
		left.add_child(b)
		_slot_buttons[slot] = b

	# Colonna destra: le caselle.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	body.add_child(right)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	right.add_child(_grid)
	_weight_bar = ProgressBar.new()
	_weight_bar.custom_minimum_size = Vector2(COLUMNS * (CELL_SIZE.x + 4), 8)
	_weight_bar.show_percentage = false
	right.add_child(_weight_bar)
	_capacity_label = Label.new()
	right.add_child(_capacity_label)
	_hint_backpack = Label.new()
	_hint_backpack.text = "Trova uno zaino per avere più caselle."
	_hint_backpack.add_theme_color_override("font_color", Color(0.7, 0.7, 0.6))
	_hint_backpack.add_theme_font_size_override("font_size", 13)
	right.add_child(_hint_backpack)

	# Colonna del contenitore aperto (nascosta se non c'è).
	_container_box = VBoxContainer.new()
	_container_box.add_theme_constant_override("separation", 6)
	body.add_child(_container_box)
	_container_label = Label.new()
	_container_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	_container_box.add_child(_container_label)
	_container_grid = GridContainer.new()
	_container_grid.columns = 4
	_container_grid.add_theme_constant_override("h_separation", 4)
	_container_grid.add_theme_constant_override("v_separation", 4)
	_container_box.add_child(_container_grid)
	_container_capacity = Label.new()
	_container_box.add_child(_container_capacity)

	main.add_child(HSeparator.new())

	# Dettaglio dell'oggetto selezionato e azioni.
	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 17)
	main.add_child(_detail_title)
	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size = Vector2(560, 0)
	_detail_text.add_theme_font_size_override("font_size", 13)
	_detail_text.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	main.add_child(_detail_text)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	main.add_child(actions)
	_btn_main = _action_button(actions, "In mano (principale)", _on_main_pressed)
	_btn_off = _action_button(actions, "In mano (secondaria)", _on_off_pressed)
	_btn_back = _action_button(actions, "Indossa", _on_back_pressed)
	_btn_drop = _action_button(actions, "Posa a terra", _on_drop_pressed)
	_btn_take = _action_button(actions, "Prendi", func() -> void: _take(_selected))
	_btn_put = _action_button(actions, "Metti dentro", func() -> void: _put(_selected))
	_btn_inspect = _action_button(actions, "Esamina", _on_inspect_pressed)
	_btn_copy = _action_button(actions, "Fai una copia", _on_copy_pressed)

	_status = Label.new()
	_status.add_theme_color_override("font_color", Color(1.0, 0.75, 0.4))
	main.add_child(_status)
	var help := Label.new()
	help.text = "Tab o Esc: chiudi  ·  clic: seleziona  ·  tasto destro: in mano (o prendi dal contenitore)  ·  Esamina: vista 3D"
	help.add_theme_font_size_override("font_size", 12)
	help.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	main.add_child(help)

	_inspector = ItemInspector.new()
	_root.add_child(_inspector)


func _action_button(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


# --- Aggiornamento ------------------------------------------------------------

func _refresh() -> void:
	if not is_open or character == null or character.agent == null:
		return
	var inv := character.inventory
	if _selected != null and not (_container.has(_selected) if _selected_in_container and _container != null else inv.has(_selected)):
		_selected = null
		_selected_in_container = false
	# Caselle: una per posto disponibile, piene o vuote.
	for child in _grid.get_children():
		child.queue_free()
	for i in inv.max_slots:
		var item: ItemInstance = inv.items[i] if i < inv.items.size() else null
		_grid.add_child(_make_cell(item))
	# Slot addosso.
	for slot: StringName in _slot_buttons:
		var b: Button = _slot_buttons[slot]
		var item := character.agent.equipped_in(slot)
		b.text = "%s\n%s" % [SLOT_LABELS[slot], item.display_name if item != null else "—"]
		b.add_theme_color_override("font_color", SLOT_COLORS[slot] if item != null else Color(0.6, 0.6, 0.6))
	_weight_bar.max_value = inv.max_weight
	_weight_bar.value = inv.total_weight()
	_capacity_label.text = "%d / %d caselle   ·   %.1f / %.0f kg" % [inv.items.size(), inv.max_slots, inv.total_weight(), inv.max_weight]
	_hint_backpack.visible = character.agent.equipped_in(AgentState.SLOT_BACK) == null
	if _container != null:
		for child in _container_grid.get_children():
			child.queue_free()
		for i in maxi(_container.max_slots, _container.items.size()):
			var item: ItemInstance = _container.items[i] if i < _container.items.size() else null
			_container_grid.add_child(_make_cell(item, true))
		_container_label.text = _container_title
		_container_capacity.text = "%d / %d caselle" % [_container.items.size(), _container.max_slots]
	_refresh_detail()


func _make_cell(item: ItemInstance, in_container := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = CELL_SIZE
	b.clip_text = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 12)
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.set_border_width_all(2)
	style.border_color = Color(0, 0, 0, 0)
	if item == null:
		style.bg_color = EMPTY_COLOR
		b.disabled = true
	else:
		style.bg_color = _color_for(item)
		b.text = item.display_name
		b.tooltip_text = "%s (%.1f kg)" % [item.display_name, item.weight]
		var slot := character.slot_of(item) if not in_container else &""
		if slot != &"":
			style.border_color = SLOT_COLORS[slot]
		if item == _selected:
			style.border_color = Color.WHITE
			style.set_border_width_all(3)
		b.gui_input.connect(_on_cell_input.bind(item, in_container))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var st := style.duplicate() as StyleBoxFlat
		if state == "hover" and item != null:
			st.bg_color = style.bg_color.lightened(0.15)
		b.add_theme_stylebox_override(state, st)
	return b


func _color_for(item: ItemInstance) -> Color:
	if item.definition == null:
		return DEFAULT_COLOR
	for tag: StringName in CATEGORY_COLORS:
		if item.definition.has_tag(tag):
			return CATEGORY_COLORS[tag]
	return DEFAULT_COLOR


func _refresh_detail() -> void:
	var item := _selected
	var has_item := item != null
	var mine := not _selected_in_container
	_btn_main.disabled = not has_item
	_btn_off.disabled = not has_item
	_btn_drop.disabled = not has_item
	_btn_main.visible = mine
	_btn_off.visible = mine
	_btn_drop.visible = mine
	_btn_take.visible = has_item and not mine
	_btn_put.visible = has_item and mine and _container != null
	_btn_inspect.disabled = not has_item or item.definition == null or item.definition.scene_path == ""
	_btn_back.visible = has_item and mine and item.definition != null and item.definition.is_backpack()
	_btn_copy.visible = has_item and mine and item.definition != null and item.definition.is_key() and character.can_copy_keys_here()
	if not has_item:
		_detail_title.text = "Nessun oggetto selezionato"
		_detail_text.text = "Clicca una casella per vedere l'oggetto e decidere cosa farne."
		return
	var slot := character.slot_of(item) if mine else &""
	var where := " — %s" % SLOT_WHERE[slot] if slot != &"" else (" — nel contenitore" if not mine else "")
	_detail_title.text = "%s%s" % [item.display_name, where]
	var lines: PackedStringArray = []
	if item.definition != null and item.definition.description != "":
		lines.append(item.definition.description)
	lines.append("Peso %.1f kg" % item.weight)
	if item.definition != null and item.definition.is_backpack():
		lines.append("Indossato dà +%d caselle e +%.0f kg." % [item.definition.extra_slots, item.definition.extra_weight])
	if item.definition != null and item.definition.is_key():
		lines.append("Tienila addosso e premi F guardando la porta per chiudere o aprire a chiave. Il fabbro ne fa le copie.")
	elif LockRules.pick_skill(item) > 0.0 or LockRules.force_power(item) > 0.0:
		lines.append("In mano, col tasto F su una serratura chiusa: %s." % ("prova a scassinarla" if LockRules.pick_skill(item) > 0.0 else "la forza, ma fa molto rumore"))
	if item.owner_id != &"" and item.owner_id != character.character_id:
		lines.append("Non è tuo: appartiene a %s." % String(item.owner_id).capitalize())
	_detail_text.text = "   ".join(lines)
	_btn_main.text = "Togli di mano" if slot == AgentState.SLOT_MAIN else "In mano (principale)"
	_btn_off.text = "Togli di mano" if slot == AgentState.SLOT_OFF else "In mano (secondaria)"
	_btn_back.text = "Togli lo zaino" if slot == AgentState.SLOT_BACK else "Indossa"


func _show_status(text: String) -> void:
	_status.text = text
	_status_left = 3.0


# --- Azioni -------------------------------------------------------------------

func _on_cell_input(event: InputEvent, item: ItemInstance, in_container: bool) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_selected = item
		_selected_in_container = in_container
		_refresh()
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		_selected = item
		_selected_in_container = in_container
		if in_container:
			_take(item)
		else:
			_toggle_slot(item, AgentState.SLOT_MAIN)


## Dal contenitore all'inventario.
func _take(item: ItemInstance) -> void:
	if item == null or _container == null:
		return
	if _take_hook.is_valid():
		var msg: String = _take_hook.call(item)
		if msg != "":
			_show_status(msg)
		if is_open:
			_selected_in_container = false
			_refresh()
		return
	if Inventory.transfer(item, _container, character.inventory, character.character_id, character._game_hour()):
		_selected_in_container = false
		if item.definition != null and item.definition.is_backpack() and character.agent.equipped_in(AgentState.SLOT_BACK) == null:
			character.equip(item, AgentState.SLOT_BACK)
	else:
		_show_status("Non ci sta: posa qualcosa o trova uno zaino.")
	_refresh()


## Dall'inventario al contenitore.
func _put(item: ItemInstance) -> void:
	if item == null or _container == null:
		return
	if _take_hook.is_valid():
		# TODO(milestone 3): infilare oggetti nelle tasche altrui (incastrare qualcuno).
		_show_status("Non puoi mettere niente nelle sue tasche.")
		return
	if Inventory.transfer(item, character.inventory, _container, character.character_id, character._game_hour()):
		_selected_in_container = true
	elif not character.inventory.can_remove(item):
		_show_status("Senza zaino non ci sta tutto: posa prima qualcosa.")
	else:
		_show_status("Dentro non c'è più posto.")
	_refresh()


func _on_copy_pressed() -> void:
	if character.copy_key(_selected) == null:
		_show_status("Non c'è posto per la copia.")
	_refresh()


func _on_inspect_pressed() -> void:
	if _selected != null and _selected.definition != null:
		_inspector.show_item(_selected.definition)


func _on_slot_pressed(slot: StringName) -> void:
	var item := character.agent.equipped_in(slot)
	if item != null:
		_selected = item
		_selected_in_container = false
		_refresh()


func _on_main_pressed() -> void:
	_toggle_slot(_selected, AgentState.SLOT_MAIN)


func _on_off_pressed() -> void:
	_toggle_slot(_selected, AgentState.SLOT_OFF)


func _on_back_pressed() -> void:
	_toggle_slot(_selected, AgentState.SLOT_BACK)


## Mette l'oggetto nello slot, o lo toglie se c'è già.
func _toggle_slot(item: ItemInstance, slot: StringName) -> void:
	if item == null:
		return
	var ok := character.equip(null, slot) if character.slot_of(item) == slot else character.equip(item, slot)
	if not ok:
		if slot == AgentState.SLOT_BACK or character.slot_of(item) == AgentState.SLOT_BACK:
			_show_status("Senza zaino non ci sta tutto: posa prima qualcosa.")
		else:
			_show_status("Non si può.")
	_refresh()


func _on_drop_pressed() -> void:
	if _selected == null:
		return
	if character.drop(_selected) == null:
		_show_status("Non si può posare adesso." if character.slot_of(_selected) != AgentState.SLOT_BACK else "Senza zaino non ci sta tutto: posa prima qualcosa.")
	_refresh()


func _on_equipment_changed(_slot: StringName, _item: ItemInstance) -> void:
	_refresh()
