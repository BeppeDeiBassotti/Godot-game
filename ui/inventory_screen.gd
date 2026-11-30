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
var character: Character
var is_open := false

## Tutti i pezzi della finestra (ui/inventory_layout.gd).
var _ui: InventoryLayout

var _selected: ItemInstance
var _status_left := 0.0
## Presa speciale per le tasche degli NPC (vedi open_container()).
var _take_hook: Callable = Callable()
## Contenitore aperto (comodino, baule...) o null.
var _container: Inventory
var _container_title := ""
var _selected_in_container := false


func _ready() -> void:
	layer = 10
	character = get_parent() as Character
	_ui = InventoryLayout.new()
	add_child(_ui)
	_ui.root.visible = false
	for slot: StringName in _ui.slot_buttons:
		(_ui.slot_buttons[slot] as Button).pressed.connect(_on_slot_pressed.bind(slot))
	_ui.btn_main.pressed.connect(_on_main_pressed)
	_ui.btn_off.pressed.connect(_on_off_pressed)
	_ui.btn_back.pressed.connect(_on_back_pressed)
	_ui.btn_drop.pressed.connect(_on_drop_pressed)
	_ui.btn_take.pressed.connect(func() -> void: _take(_selected))
	_ui.btn_put.pressed.connect(func() -> void: _put(_selected))
	_ui.btn_inspect.pressed.connect(_on_inspect_pressed)
	_ui.btn_copy.pressed.connect(_on_copy_pressed)


func _process(delta: float) -> void:
	if _status_left > 0.0:
		_status_left -= delta
		if _status_left <= 0.0:
			_ui.status.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if is_open and _ui.inspector.visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"inventory")):
		_ui.inspector.close()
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
	_ui.root.visible = true
	if not character.inventory.changed.is_connected(_refresh):
		character.inventory.changed.connect(_refresh)
		character.equipment_changed.connect(_on_equipment_changed)
	if character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, true)
	_ui.title.text = "Inventario" if _container == null else "Inventario  ·  %s" % _container_title
	_ui.container_box.visible = _container != null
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
	_ui.root.visible = false
	_ui.inspector.close()
	_forget_container()
	if character != null and character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, false)


func _forget_container() -> void:
	if _container != null and _container.changed.is_connected(_refresh):
		_container.changed.disconnect(_refresh)
	_container = null
	_take_hook = Callable()
	if _selected_in_container:
		_selected = null
		_selected_in_container = false


# --- Aggiornamento ------------------------------------------------------------

func _refresh() -> void:
	if not is_open or character == null or character.agent == null:
		return
	var inv := character.inventory
	if _selected != null and not (_container.has(_selected) if _selected_in_container and _container != null else inv.has(_selected)):
		_selected = null
		_selected_in_container = false
	# Caselle: una per posto disponibile, piene o vuote.
	for child in _ui.grid.get_children():
		child.queue_free()
	for i in inv.max_slots:
		var item: ItemInstance = inv.items[i] if i < inv.items.size() else null
		_ui.grid.add_child(_make_cell(item))
	# Slot addosso.
	for slot: StringName in _ui.slot_buttons:
		var b: Button = _ui.slot_buttons[slot]
		var item := character.agent.equipped_in(slot)
		b.text = "%s\n%s" % [InventoryItemView.SLOT_LABELS[slot], item.display_name if item != null else "—"]
		b.add_theme_color_override("font_color", InventoryItemView.SLOT_COLORS[slot] if item != null else Color(0.6, 0.6, 0.6))
	_ui.weight_bar.max_value = inv.max_weight
	_ui.weight_bar.value = inv.total_weight()
	_ui.capacity_label.text = "%d / %d caselle   ·   %.1f / %.0f kg" % [inv.items.size(), inv.max_slots, inv.total_weight(), inv.max_weight]
	_ui.hint_backpack.visible = character.agent.equipped_in(AgentState.SLOT_BACK) == null
	if _container != null:
		for child in _ui.container_grid.get_children():
			child.queue_free()
		for i in maxi(_container.max_slots, _container.items.size()):
			var item: ItemInstance = _container.items[i] if i < _container.items.size() else null
			_ui.container_grid.add_child(_make_cell(item, true))
		_ui.container_label.text = _container_title
		_ui.container_capacity.text = "%d / %d caselle" % [_container.items.size(), _container.max_slots]
	_refresh_detail()


## Una casella: l'aspetto lo decide InventoryItemView, qui si aggancia il clic.
func _make_cell(item: ItemInstance, in_container := false) -> Button:
	var slot := character.slot_of(item) if item != null and not in_container else &""
	var b := InventoryItemView.make_cell(item, slot, item != null and item == _selected)
	if item != null:
		b.gui_input.connect(_on_cell_input.bind(item, in_container))
	return b


func _refresh_detail() -> void:
	var item := _selected
	var has_item := item != null
	var mine := not _selected_in_container
	_ui.btn_main.disabled = not has_item
	_ui.btn_off.disabled = not has_item
	_ui.btn_drop.disabled = not has_item
	_ui.btn_main.visible = mine
	_ui.btn_off.visible = mine
	_ui.btn_drop.visible = mine
	_ui.btn_take.visible = has_item and not mine
	_ui.btn_put.visible = has_item and mine and _container != null
	_ui.btn_inspect.disabled = not has_item or item.definition == null or item.definition.scene_path == ""
	_ui.btn_back.visible = has_item and mine and item.definition != null and item.definition.is_backpack()
	_ui.btn_copy.visible = has_item and mine and item.definition != null and item.definition.is_key() and character.can_copy_keys_here()
	if not has_item:
		_ui.detail_title.text = "Nessun oggetto selezionato"
		_ui.detail_text.text = "Clicca una casella per vedere l'oggetto e decidere cosa farne."
		return
	var slot := character.slot_of(item) if mine else &""
	var where := " — %s" % InventoryItemView.SLOT_WHERE[slot] if slot != &"" else (" — nel contenitore" if not mine else "")
	_ui.detail_title.text = "%s%s" % [item.display_name, where]
	_ui.detail_text.text = InventoryItemView.describe(item, character.character_id)
	_ui.btn_main.text = "Togli di mano" if slot == AgentState.SLOT_MAIN else "In mano (principale)"
	_ui.btn_off.text = "Togli di mano" if slot == AgentState.SLOT_OFF else "In mano (secondaria)"
	_ui.btn_back.text = "Togli lo zaino" if slot == AgentState.SLOT_BACK else "Indossa"


func _show_status(text: String) -> void:
	_ui.status.text = text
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
	if Inventory.transfer(item, _container, character.inventory, character.character_id, character.game_hour()):
		_selected_in_container = false
		character.took_item(item)  # roba di un NPC: è un furto (HomeTheft)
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
	if Inventory.transfer(item, character.inventory, _container, character.character_id, character.game_hour()):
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
		_ui.inspector.show_item(_selected.definition)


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
