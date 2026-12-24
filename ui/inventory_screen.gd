extends CanvasLayer
## Finestra dell'inventario (Tab), in stile survival: a sinistra cosa si ha addosso
## (mano destra, mano sinistra, schiena, salute, peso), al centro lo zaino a griglia
## con sotto la barra rapida (sim/inventory/hotbar.gd), a destra il contenitore
## aperto. Dietro, la visuale del giocatore sfocata.
## Mostra l'inventario del Character di cui è figlia (il giocatore), ma tutto passa
## da Character.equip() / drop(), Inventory.transfer() e AgentState.hotbar, che
## sono gli stessi per gli NPC.
##
## Gesti: trascinare un oggetto tra le caselle (mani, schiena, barra, zaino,
## contenitore; fuori dalle finestre = posarlo a terra) · Maiusc+clic lo sposta al
## volo · doppio clic lo prende in mano · clic destro apre il menu (in mano, mangia,
## barra, esamina, copia, posa) · 1–6 sopra un oggetto lo mette in quel posto della
## barra · Tab o Esc chiude.
##
## Aperta da un contenitore (open_container, chiamata da Player.show_container)
## mostra a destra anche le sue caselle. "Esamina" apre la vista 3D (ItemInspector).

const LOCK_SOURCE := &"inventario"
const CONTAINER_ZONE := &"contenitore"
const GRID_ZONE := &"griglia"
const BAR_ZONE := &"barra"

enum Menu { MAIN, OFF, BACK, EAT, BAR, INSPECT, COPY, DROP, PUT, TAKE, DROP_ALL, TAKE_ONE, PUT_ONE, WEAR, UNDRESS }

var character: Character
var is_open := false

## Tutti i pezzi della finestra (ui/inventory_layout.gd).
var _ui: InventoryLayout

var _status_left := 0.0
## Presa speciale per le tasche degli NPC (vedi open_container()).
var _take_hook: Callable = Callable()
## Tasche di qualcuno: di chi sono i soldi e chi li prende (Player._take_money).
var _money_agent: AgentState
var _money_hook: Callable = Callable()
## Contenitore aperto (comodino, baule...) o null.
var _container: Inventory
var _container_title := ""
## La casella sotto il mouse (per i tasti 1–6).
var _hovered: ItemCell
## L'oggetto del menu del clic destro aperto e se sta nel contenitore.
var _menu_item: ItemInstance
var _menu_in_container := false


func _ready() -> void:
	layer = 10
	character = get_parent() as Character
	_ui = InventoryLayout.new()
	add_child(_ui)
	_ui.root.visible = false
	_ui.ground.handler = self
	for cell: ItemCell in _ui.body_cells.values():
		_hook(cell)
	for cell in _ui.bar_cells:
		_hook(cell)
	for cell in _ui.worn_cells:
		_hook(cell)
	_ui.menu.id_pressed.connect(_on_menu)
	_ui.inspector.closed.connect(func() -> void: _ui.window.visible = true)
	_ui.container_money.pressed.connect(_take_money)
	ItemIcons.shared(get_tree()).icon_ready.connect(func(_id: StringName) -> void: _refresh())


func _process(delta: float) -> void:
	if is_open and _ui.village.visible:
		_ui.village.tick(delta)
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
	elif is_open and (event.is_action_pressed(&"ui_cancel") or (_container != null and event.is_action_pressed(&"interact"))):
		# un contenitore o le tasche di qualcuno si aprono con E: con E si richiudono
		close()
		get_viewport().set_input_as_handled()
	elif is_open and event is InputEventKey and event.is_pressed() and not event.is_echo():
		for i in Hotbar.SIZE:
			if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
				_hotkey(i)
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
	Audio.play_ui(&"ui_apri", -8.0)
	_ui.root.visible = true
	_ui.window.visible = true
	if not character.inventory.changed.is_connected(_refresh):
		character.inventory.changed.connect(_refresh)
		character.equipment_changed.connect(_on_equipment_changed)
	if character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, true)
	_refresh()
	if _ui.village.visible:
		_ui.village.refresh()


## Apre l'inventario affiancato a un contenitore (comodino, baule, frigo...).
## `take_hook` (facoltativo) sostituisce la presa normale: riceve l'oggetto e
## restituisce un messaggio ("" = fatto). Lo usano le tasche degli NPC (furto),
## dove non si può neanche mettere dentro niente.
func open_container(inventory: Inventory, title: String, take_hook: Callable = Callable(), money_agent: AgentState = null, money_hook: Callable = Callable()) -> void:
	if is_open:
		close()
	_container = inventory
	_container_title = title
	_take_hook = take_hook
	_money_agent = money_agent
	_money_hook = money_hook
	if not _container.changed.is_connected(_refresh):
		_container.changed.connect(_refresh)
	open()
	if not is_open:
		_forget_container()


## Vero se la finestra è aperta e mostra proprio questo contenitore accanto all'inventario.
func shows_container(inventory: Inventory) -> bool:
	return is_open and inventory != null and _container == inventory


func close() -> void:
	if is_open:
		Audio.play_ui(&"ui_chiudi", -8.0)
	is_open = false
	_ui.root.visible = false
	_ui.menu.hide()
	_ui.inspector.close()
	_forget_container()
	_hovered = null
	if character != null and character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, false)


func _forget_container() -> void:
	if _container != null and _container.changed.is_connected(_refresh):
		_container.changed.disconnect(_refresh)
	_container = null
	_take_hook = Callable()
	_money_agent = null
	_money_hook = Callable()


# --- Aggiornamento ------------------------------------------------------------

func _refresh() -> void:
	if not is_open or character == null or character.agent == null:
		return
	var agent := character.agent
	var inv := character.inventory
	var held := character.equipped
	for slot: StringName in _ui.body_cells:
		var it := agent.equipped_in(slot)
		(_ui.body_cells[slot] as ItemCell).show_item(it, inv.stack_of(it).size(), _ammo(it))
		(_ui.body_names[slot] as Label).text = MushroomLore.shown_name(it.definition, WorldState.player_knowledge) if it != null else "—"
	for i in _ui.worn_cells.size():
		_ui.worn_cells[i].show_item(ClothingRules.worn_in(agent.worn, ClothingRules.SLOTS[i]))
	_ui.health_bar.value = agent.condition.health
	_ui.weight_label.text = "PESO %.1f / %.0f KG  ·  IN TASCA %s" % [inv.total_weight(), inv.max_weight, Money.text(agent.money)]
	_ui.weight_bar.max_value = inv.max_weight
	_ui.weight_bar.value = inv.total_weight()
	_ui.bag_title.text = "Zaino" if agent.equipped_in(AgentState.SLOT_BACK) != null else "Tasche"
	_ui.capacity_label.text = "%d / %d caselle" % [inv.used_slots(), inv.max_slots]
	# Lo zaino: le pile che non sono nella barra, in mano sinistra o sulla schiena, più le
	# caselle libere. Una pila (8 mele) è una casella sola con il numero in basso.
	for child in _ui.grid.get_children():
		_ui.grid.remove_child(child)
		child.queue_free()
	var n := 0
	for pile: Array in inv.stacks():
		if _pile_elsewhere(pile):
			continue
		var it: ItemInstance = held if pile.has(held) else pile[0]
		var cell := _new_cell(GRID_ZONE, n)
		cell.show_item(it, pile.size(), _ammo(it))
		cell.set_selected(it == held)
		n += 1
	for i in inv.free_slots():
		_new_cell(GRID_ZONE, n + i).show_item(null)
	for i in Hotbar.SIZE:
		var it := agent.hotbar.item_at(i)
		_ui.bar_cells[i].show_item(it, agent.hotbar.pile_at(i).size(), _ammo(it))
		_ui.bar_cells[i].set_selected(it != null and it == held)
	_refresh_container()


func _refresh_container() -> void:
	_ui.container_panel.visible = _container != null
	_ui.village.visible = _container == null
	for child in _ui.container_grid.get_children():
		_ui.container_grid.remove_child(child)
		child.queue_free()
	if _container == null:
		return
	_ui.container_title.text = _container_title
	_ui.container_money.visible = _money_hook.is_valid() and _money_agent != null and _money_agent.money > 0
	if _ui.container_money.visible:
		_ui.container_money.text = "Prendi i soldi (%s)" % Money.text(_money_agent.money)
	var piles := _container.stacks()
	_ui.container_owner.text = "%d / %d" % [piles.size(), _container.max_slots]
	var foreign := false
	for i in maxi(_container.max_slots, piles.size()):
		var pile: Array = piles[i] if i < piles.size() else []
		var it: ItemInstance = pile[0] if not pile.is_empty() else null
		var cell := _new_cell(CONTAINER_ZONE, i, _ui.container_grid)
		cell.show_item(it, pile.size())
		if it != null and it.owner_id != &"" and it.owner_id != character.character_id:
			foreign = true
	if _take_hook.is_valid():
		_ui.container_note.text = "Sono le sue tasche: se si accorge di te, sono guai."
	elif foreign:
		_ui.container_note.text = "Non è roba tua: prenderla conta come furto se qualcuno lo scopre."
	else:
		_ui.container_note.text = ""


## La pila è già mostrata altrove: nella barra, in mano sinistra o sulla schiena.
func _pile_elsewhere(pile: Array) -> bool:
	var agent := character.agent
	for it: ItemInstance in pile:
		var slot := character.slot_of(it)
		if agent.hotbar.has(it) or slot == AgentState.SLOT_OFF or slot == AgentState.SLOT_BACK:
			return true
	return false


## La pila di cui fa parte l'oggetto di una casella (nel contenitore o in tasca).
func _pile_of(item: ItemInstance, in_container: bool) -> Array:
	var inv := _container if in_container else character.inventory
	var pile := inv.stack_of(item) if inv != null else []
	return pile if not pile.is_empty() else [item]


func _new_cell(zone: StringName, index: int, parent: Control = null) -> ItemCell:
	var cell := ItemCell.new()
	cell.zone = zone
	cell.index = index
	(parent if parent != null else _ui.grid).add_child(cell)
	_hook(cell)
	return cell


## Collega una casella a questa finestra (gesti e casella sotto il mouse).
func _hook(cell: ItemCell) -> void:
	cell.handler = self
	cell.mouse_entered.connect(func() -> void: _hovered = cell)
	cell.mouse_exited.connect(func() -> void:
		if _hovered == cell:
			_hovered = null)


func _ammo(item: ItemInstance) -> String:
	var hands := get_tree().get_first_node_in_group(&"mani")
	return hands.call(&"ammo_text", item) if hands != null and item != null else ""


## "Prendi i soldi": decide il giocatore (Player._take_money, TheftRules).
func _take_money() -> void:
	if not _money_hook.is_valid():
		return
	var msg: String = _money_hook.call()
	if msg != "":
		_show_status(msg)
	if is_open:
		_refresh()


func _show_status(text: String) -> void:
	_ui.status.text = text
	_status_left = 3.0


# --- Gesti sulle caselle (chiamati da ItemCell) -------------------------------

func cell_clicked(cell: ItemCell, event: InputEventMouseButton) -> void:
	if cell.item == null:
		return
	var in_container := cell.zone == CONTAINER_ZONE
	if cell.zone == InventoryLayout.WORN_ZONE:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_open_worn_menu(cell.item, event.global_position)
		elif event.button_index == MOUSE_BUTTON_LEFT and (event.double_click or event.shift_pressed):
			_undress(cell.item)
			_refresh()
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_open_menu(cell.item, in_container, event.global_position)
	elif event.button_index == MOUSE_BUTTON_LEFT and event.shift_pressed:
		_quick_move(cell)
	elif event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		if in_container:
			_take_pile(cell.item)
		else:
			_toggle_slot(cell.item, AgentState.SLOT_MAIN)


func cell_can_drop(cell: ItemCell, data: Dictionary) -> bool:
	var item: ItemInstance = data["item"]
	var from_container: bool = data["zone"] == CONTAINER_ZONE
	if data["zone"] == InventoryLayout.WORN_ZONE:
		return cell.zone == GRID_ZONE or (cell.zone == CONTAINER_ZONE and _container != null and not _take_hook.is_valid())
	match cell.zone:
		CONTAINER_ZONE:
			return not from_container and _container != null and not _take_hook.is_valid()
		AgentState.SLOT_BACK:
			return item.definition != null and item.definition.is_backpack()
		BAR_ZONE:
			return item.definition == null or not item.definition.is_backpack()
		InventoryLayout.WORN_ZONE:
			return item.definition != null and item.definition.wear_slot == ClothingRules.SLOTS[cell.index]
	return true


func cell_drop(cell: ItemCell, data: Dictionary) -> void:
	var item: ItemInstance = data["item"]
	if data["zone"] == InventoryLayout.WORN_ZONE:
		if cell.zone == InventoryLayout.WORN_ZONE or not _undress(item):
			return  # si toglie e finisce in tasca; poi va dove l'hai portato
		if cell.zone == GRID_ZONE:
			_refresh()
			return
	if cell.zone == InventoryLayout.WORN_ZONE:
		if data["zone"] == CONTAINER_ZONE and not _take_pile(item):
			return
		_wear(item)
		_refresh()
		return
	if data["zone"] == CONTAINER_ZONE:
		if cell.zone == CONTAINER_ZONE or not _take_pile(item):
			return
	var hotbar := character.agent.hotbar
	match cell.zone:
		CONTAINER_ZONE:
			_put_pile(item)
		BAR_ZONE:
			if character.slot_of(item) == AgentState.SLOT_OFF or character.slot_of(item) == AgentState.SLOT_BACK:
				character.equip(null, character.slot_of(item))
			hotbar.assign(item, cell.index)
		GRID_ZONE:
			hotbar.remove(item)
			var slot := character.slot_of(item)
			if slot == AgentState.SLOT_OFF or slot == AgentState.SLOT_BACK:
				_toggle_slot(item, slot)
		_:
			if character.slot_of(item) != cell.zone:
				_toggle_slot(item, cell.zone)
	_refresh()


func ground_can_drop(data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has("item") and data["zone"] != CONTAINER_ZONE


func ground_drop(data: Variant) -> void:
	if data["zone"] == InventoryLayout.WORN_ZONE:
		var worn_item: ItemInstance = data["item"]
		if _undress(worn_item):
			character.drop(worn_item)
		_refresh()
		return
	for it: ItemInstance in _pile_of(data["item"], false):
		if not character.inventory.has(it) or character.drop(it) == null:
			break
	_refresh()


## Maiusc+clic: dal contenitore allo zaino e viceversa; senza contenitore, dentro o
## fuori dalla barra rapida.
func _quick_move(cell: ItemCell) -> void:
	var item := cell.item
	if cell.zone == CONTAINER_ZONE:
		_take_pile(item)
	elif _container != null and not _take_hook.is_valid():
		_put_pile(item)
	else:
		_toggle_bar(item)


## Tasto 1–6 con il mouse sopra un oggetto: va in quel posto della barra.
func _hotkey(index: int) -> void:
	if _hovered == null or not is_instance_valid(_hovered) or _hovered.item == null:
		return
	var data := {"item": _hovered.item, "zone": _hovered.zone, "index": _hovered.index}
	var target := _ui.bar_cells[index]
	if cell_can_drop(target, data):
		cell_drop(target, data)


# --- Menu del clic destro -----------------------------------------------------

func _open_menu(item: ItemInstance, in_container: bool, at: Vector2) -> void:
	_menu_item = item
	_menu_in_container = in_container
	var m := _ui.menu
	m.clear()
	var def := item.definition
	var many := _pile_of(item, in_container).size()
	if in_container:
		m.add_item("Prendi" if many == 1 else "Prendi tutti (%d)" % many, Menu.TAKE)
		if many > 1 and not _take_hook.is_valid():
			m.add_item("Prendine uno", Menu.TAKE_ONE)
	else:
		var slot := character.slot_of(item)
		if def != null and def.is_backpack():
			m.add_item("Togli lo zaino" if slot == AgentState.SLOT_BACK else "Indossa", Menu.BACK)
		m.add_item("Togli di mano" if slot == AgentState.SLOT_MAIN else "Prendi in mano", Menu.MAIN)
		m.add_item("Togli dalla mano sinistra" if slot == AgentState.SLOT_OFF else "Nella mano sinistra", Menu.OFF)
		if def != null and def.has_tag(&"cibo"):
			m.add_item("Mangia", Menu.EAT)
		if def != null and def.is_garment():
			m.add_item("Indossa", Menu.WEAR)
		if def == null or not def.is_backpack():
			m.add_item("Togli dalla barra" if character.agent.hotbar.has(item) else "Metti nella barra", Menu.BAR)
		if _container != null and not _take_hook.is_valid():
			m.add_item("Metti dentro" if many == 1 else "Metti dentro tutti (%d)" % many, Menu.PUT)
			if many > 1:
				m.add_item("Mettine dentro uno", Menu.PUT_ONE)
		if def != null and def.is_key() and character.can_copy_keys_here():
			m.add_item("Fai una copia", Menu.COPY)
	if ItemIcons.model_of(def) != null:
		m.add_item("Esamina", Menu.INSPECT)
	if not in_container:
		m.add_separator()
		m.add_item("Posa a terra" if many == 1 else "Posane a terra uno", Menu.DROP)
		if many > 1:
			m.add_item("Posa a terra tutti (%d)" % many, Menu.DROP_ALL)
	m.reset_size()
	m.position = Vector2i(at)
	m.popup()


func _on_menu(id: int) -> void:
	var item := _menu_item
	if item == null:
		return
	match id:
		Menu.WEAR:
			_wear(item)
		Menu.UNDRESS:
			_undress(item)
		Menu.MAIN:
			_toggle_slot(item, AgentState.SLOT_MAIN)
		Menu.OFF:
			_toggle_slot(item, AgentState.SLOT_OFF)
		Menu.BACK:
			_toggle_slot(item, AgentState.SLOT_BACK)
		Menu.EAT:
			_eat(item)
		Menu.BAR:
			_toggle_bar(item)
		Menu.INSPECT:
			_inspect(item)
		Menu.COPY:
			if character.copy_key(item) == null:
				_show_status("Non c'è posto per la copia.")
		Menu.DROP:
			_drop(item)
		Menu.DROP_ALL:
			ground_drop({"item": item})
		Menu.PUT:
			_put_pile(item)
		Menu.PUT_ONE:
			_put(item)
		Menu.TAKE:
			_take_pile(item)
		Menu.TAKE_ONE:
			_take(item)
	_refresh()


# --- Azioni -------------------------------------------------------------------

## Il menu di un vestito che hai addosso.
func _open_worn_menu(item: ItemInstance, at: Vector2) -> void:
	_menu_item = item
	_menu_in_container = false
	var m := _ui.menu
	m.clear()
	m.add_item("Togliti di dosso", Menu.UNDRESS)
	if ItemIcons.model_of(item.definition) != null:
		m.add_item("Esamina", Menu.INSPECT)
	m.reset_size()
	m.position = Vector2i(at)
	m.popup()


## Indossa un capo che hai in tasca (quello che avevi in quel posto torna in tasca).
func _wear(item: ItemInstance) -> bool:
	var agent := character.agent
	if not agent.inventory.has(item):
		return false
	agent.hotbar.remove(item)
	if character.slot_of(item) != &"":
		character.equip(null, character.slot_of(item))
	if not ClothingRules.put_on(item, agent.inventory, agent.worn, character.character_id, character.game_hour()):
		_show_status("Non c'è posto in tasca per quello che hai addosso.")
		return false
	Audio.play_ui(&"ui_apri")
	if Challenge.is_foreign(item, character.character_id):
		_show_status("Addosso hai roba d'altri: chi la riconosce te ne chiederà conto.")
	return true


## Si toglie un capo e lo mette in tasca.
func _undress(item: ItemInstance) -> bool:
	var agent := character.agent
	if not ClothingRules.take_off(item, agent.worn, agent.inventory, character.character_id, character.game_hour()):
		_show_status("Non c'è posto in tasca.")
		return false
	return true


## Dal contenitore all'inventario. Restituisce true se l'oggetto ora è nell'inventario.
func _take(item: ItemInstance) -> bool:
	if item == null or _container == null:
		return false
	if _take_hook.is_valid():
		var msg: String = _take_hook.call(item)
		if msg != "":
			_show_status(msg)
		_refresh()
		return character.inventory.has(item)
	if Inventory.transfer(item, _container, character.inventory, character.character_id, character.game_hour()):
		character.took_item(item)  # roba di un NPC: è un furto (HomeTheft)
		if item.definition != null and item.definition.is_backpack() and character.agent.equipped_in(AgentState.SLOT_BACK) == null:
			character.equip(item, AgentState.SLOT_BACK)
		_refresh()
		return true
	_show_status("Non ci sta: posa qualcosa o trova uno zaino.")
	return false


## Tutta la pila dal contenitore all'inventario (dalle tasche di un altro, uno alla volta:
## ogni presa è un tentativo di borseggio). True se almeno il primo è entrato.
func _take_pile(item: ItemInstance) -> bool:
	if _take_hook.is_valid():
		return _take(item)
	var ok := false
	for it: ItemInstance in _pile_of(item, true):
		if not _take(it):
			break
		ok = true
	return ok


## Tutta la pila dall'inventario al contenitore.
func _put_pile(item: ItemInstance) -> void:
	for it: ItemInstance in _pile_of(item, false):
		_put(it)
		if _take_hook.is_valid() or character.inventory.has(it):
			break  # non è entrato (o sono le tasche di un altro): ci si ferma


## Dall'inventario al contenitore.
func _put(item: ItemInstance) -> void:
	if item == null or _container == null:
		return
	if _take_hook.is_valid():
		# TODO(0.8, S8): infilare oggetti nelle tasche altrui (incastrare qualcuno).
		_show_status("Non puoi mettere niente nelle sue tasche.")
		return
	if not Inventory.transfer(item, character.inventory, _container, character.character_id, character.game_hour()):
		if not character.inventory.can_remove(item):
			_show_status("Senza zaino non ci sta tutto: posa prima qualcosa.")
		else:
			_show_status("Dentro non c'è più posto.")
	_refresh()


## Mette l'oggetto nello slot, o lo toglie se c'è già.
func _toggle_slot(item: ItemInstance, slot: StringName) -> void:
	if item == null:
		return
	var ok := character.equip(null, slot) if character.slot_of(item) == slot else character.equip(item, slot)
	if not ok:
		if slot == AgentState.SLOT_BACK or character.slot_of(item) == AgentState.SLOT_BACK:
			_show_status("Senza zaino non ci sta tutto: posa prima qualcosa.")
		else:
			var why := character.agent.why_not_hold(item, slot)
			_show_status(why if why != "" else "Non si può.")
	_refresh()


func _toggle_bar(item: ItemInstance) -> void:
	var hotbar := character.agent.hotbar
	if hotbar.has(item):
		hotbar.remove(item)
	elif not hotbar.assign(item, hotbar.first_free()):
		_show_status("La barra è piena: trascinaci sopra l'oggetto per sostituirne uno.")
	_refresh()


func _drop(item: ItemInstance) -> void:
	if character.drop(item) == null:
		_show_status("Non si può posare adesso." if character.slot_of(item) != AgentState.SLOT_BACK else "Senza zaino non ci sta tutto: posa prima qualcosa.")
	_refresh()


## Lo prende in mano, chiude la finestra e lo mangia (lo fanno le mani).
func _eat(item: ItemInstance) -> void:
	if not character.equip(item, AgentState.SLOT_MAIN):
		return
	close()
	var hands := get_tree().get_first_node_in_group(&"mani")
	if hands != null:
		hands.call(&"use")


func _inspect(item: ItemInstance) -> void:
	if item.definition != null and _ui.inspector.show_item(item.definition, item, character.character_id):
		_ui.window.visible = false


func _on_equipment_changed(_slot: StringName, _item: ItemInstance) -> void:
	_refresh()
