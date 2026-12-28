class_name InventoryLayout
extends Control
## I pezzi della finestra dell'inventario, costruiti da codice: sfondo sfocato,
## colonna "Addosso" (mani, schiena, salute, peso), lo zaino a griglia con sotto
## la barra rapida, il contenitore aperto, il menu del clic destro e il piè di
## pagina con i tasti. Qui non c'è logica: ui/inventory_screen.gd riempie le
## caselle e decide cosa fare dei gesti.

const COLUMNS := 6
const CONTAINER_COLUMNS := 4
## Altezza massima della griglia dello zaino prima che scorra.
const GRID_MAX_HEIGHT := 4 * (ItemCell.SIZE.y + 5)

## Questo stesso nodo: lo schermo intero, da mostrare o nascondere.
var root: Control
## Sfondo: la visuale sfocata. Ci si può lasciare cadere un oggetto per posarlo a terra.
var ground: DropZone
## Le tre colonne: si nascondono insieme mentre è aperta la vista 3D.
var window: Control
var body_cells: Dictionary = {}  # slot -> ItemCell
var body_names: Dictionary = {}  # slot -> Label
## I vestiti addosso (ClothingRules.SLOTS, nello stesso ordine): testa, busto, gambe, piedi.
var worn_cells: Array[ItemCell] = []
const WORN_ZONE := &"vestito"
var health_bar: ProgressBar
var weight_label: Label
var weight_bar: ProgressBar
var bag_title: Label
var capacity_label: Label
var grid: GridContainer
var bar_cells: Array[ItemCell] = []
var container_panel: PanelContainer
var container_title: Label
var container_owner: Label
var container_grid: GridContainer
var container_note: Label
## "Prendi i soldi (12 €)": c'è solo aprendo le tasche di qualcuno che ne ha.
var container_money: Button
var status: Label
var menu: PopupMenu
var inspector: ItemInspector
## "Il paese adesso", tutto a sinistra (ui/village_panel.gd).
var village: VillagePanel


## Lo sfondo che accetta un oggetto trascinato fuori dalle finestre (= posalo a terra).
class DropZone:
	extends Control
	var handler: Object

	func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
		return handler != null and handler.ground_can_drop(data)

	func _drop_data(_pos: Vector2, data: Variant) -> void:
		handler.ground_drop(data)


func _init() -> void:
	name = "Schermo"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	root = self
	root.add_child(BlurBackdrop.new(0.5))
	ground = DropZone.new()
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(ground)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	# "Il paese adesso" tutto a sinistra, fuori dalle colonne che restano al centro
	village = VillagePanel.new()
	village.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	village.grow_vertical = Control.GROW_DIRECTION_BOTH
	village.offset_left = 16
	root.add_child(village)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	center.add_child(outer)
	window = outer
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	outer.add_child(cols)
	cols.add_child(_build_body())
	cols.add_child(_build_bag())
	cols.add_child(_build_container())
	status = UiStyle.label("", 13, UiStyle.HIGHLIGHT)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(status)

	var foot := HBoxContainer.new()
	foot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	foot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.offset_bottom = -14
	foot.add_theme_constant_override("separation", 18)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair: Array in [["Trascina", "sposta"], ["Maiusc+clic", "sposta al volo"], ["Doppio clic", "in mano"],
			["Clic destro", "menu"], ["1–6", "metti in barra"], ["Tab", "chiudi"], ["F10", "tutti i tasti"]]:
		foot.add_child(UiStyle.key_hint(pair[0], pair[1]))
	root.add_child(foot)

	menu = PopupMenu.new()
	menu.add_theme_stylebox_override("panel", UiStyle.panel_box(6, Color(0.05, 0.05, 0.06, 0.97)))
	menu.add_theme_color_override("font_color", UiStyle.TEXT)
	menu.add_theme_color_override("font_hover_color", UiStyle.HIGHLIGHT)
	root.add_child(menu)

	inspector = ItemInspector.new()
	root.add_child(inspector)


func _panel(min_width := 0.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.panel_box(14))
	p.custom_minimum_size = Vector2(min_width, 0)
	return p


## Titolo di colonna con una nota a destra ("Zaino ... 11 / 20 caselle").
func _title_row(parent: Control, text: String) -> Array[Label]:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var t := UiStyle.label(text, 16, UiStyle.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var note := UiStyle.label("", 11, UiStyle.TEXT_DIM)
	note.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(note)
	return [t, note]


func _build_body() -> Control:
	var p := _panel(200)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	p.add_child(box)
	_title_row(box, "Addosso")
	for slot in AgentState.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var cell := ItemCell.new(ItemCell.BIG)
		cell.zone = slot
		row.add_child(cell)
		body_cells[slot] = cell
		var texts := VBoxContainer.new()
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.add_theme_constant_override("separation", 0)
		row.add_child(texts)
		texts.add_child(UiStyle.label(String(InventoryItemView.SLOT_LABELS[slot]).to_upper(), 10, UiStyle.TEXT_DIM))
		var n := UiStyle.label("—", 13, UiStyle.TEXT)
		n.custom_minimum_size = Vector2(110, 0)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(n)
		body_names[slot] = n
	box.add_child(UiStyle.label("VESTITI  ·  TESTA, BUSTO, GAMBE, PIEDI", 10, UiStyle.TEXT_DIM))
	var clothes := HBoxContainer.new()
	clothes.add_theme_constant_override("separation", 4)
	box.add_child(clothes)
	for i in ClothingRules.SLOTS.size():
		var cell := ItemCell.new()
		cell.zone = WORN_ZONE
		cell.index = i
		clothes.add_child(cell)
		worn_cells.append(cell)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(gap)
	box.add_child(UiStyle.label("SALUTE", 10, UiStyle.TEXT_DIM))
	health_bar = UiStyle.bar(UiStyle.HEALTH, 6.0)
	box.add_child(health_bar)
	weight_label = UiStyle.label("PESO", 10, UiStyle.TEXT_DIM)
	box.add_child(weight_label)
	weight_bar = UiStyle.bar(UiStyle.WEIGHT, 6.0)
	box.add_child(weight_bar)
	return p


func _build_bag() -> Control:
	var p := _panel()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)
	var titles := _title_row(box, "Zaino")
	bag_title = titles[0]
	capacity_label = titles[1]
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(COLUMNS * (ItemCell.SIZE.x + 5), GRID_MAX_HEIGHT)
	box.add_child(scroll)
	grid = _grid(COLUMNS)
	scroll.add_child(grid)
	box.add_child(HSeparator.new())
	box.add_child(UiStyle.label("BARRA RAPIDA (1–6)", 10, UiStyle.TEXT_DIM))
	var bar := _grid(COLUMNS)
	box.add_child(bar)
	for i in Hotbar.SIZE:
		var cell := ItemCell.new()
		cell.zone = &"barra"
		cell.index = i
		cell.set_key(str(i + 1))
		bar.add_child(cell)
		bar_cells.append(cell)
	return p


func _build_container() -> Control:
	container_panel = _panel(CONTAINER_COLUMNS * (ItemCell.SIZE.x + 5) + 28)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	container_panel.add_child(box)
	var titles := _title_row(box, "")
	container_title = titles[0]
	container_owner = titles[1]
	container_grid = _grid(CONTAINER_COLUMNS)
	box.add_child(container_grid)
	container_note = UiStyle.label("", 11, UiStyle.WARNING)
	container_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	container_note.custom_minimum_size = Vector2(CONTAINER_COLUMNS * (ItemCell.SIZE.x + 5) - 5, 0)
	box.add_child(container_note)
	container_money = Button.new()
	container_money.focus_mode = Control.FOCUS_NONE
	container_money.add_theme_font_size_override("font_size", 12)
	container_money.visible = false
	box.add_child(container_money)
	return container_panel


func _grid(columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	return g
