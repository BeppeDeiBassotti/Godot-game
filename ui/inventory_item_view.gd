class_name InventoryItemView
extends RefCounted
## Come appare un oggetto nella finestra dell'inventario: la casella colorata e
## il testo di descrizione. Solo aspetto, nessuna azione: i clic li collega
## ui/inventory_screen.gd. Tolto da inventory_screen.gd per tenerlo leggibile.

const CELL_SIZE := Vector2(68, 68)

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


## La casella di un oggetto (null = casella vuota). `slot` è dove lo si tiene
## addosso (&"" = da nessuna parte): colora il bordo; `selected` lo fa bianco.
static func make_cell(item: ItemInstance, slot: StringName = &"", selected := false) -> Button:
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
		style.bg_color = color_for(item)
		b.text = item.display_name
		b.tooltip_text = "%s (%.1f kg)" % [item.display_name, item.weight]
		if slot != &"":
			style.border_color = SLOT_COLORS[slot]
		if selected:
			style.border_color = Color.WHITE
			style.set_border_width_all(3)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var st := style.duplicate() as StyleBoxFlat
		if state == "hover" and item != null:
			st.bg_color = style.bg_color.lightened(0.15)
		b.add_theme_stylebox_override(state, st)
	return b


## Colore di fondo secondo la categoria dell'oggetto.
static func color_for(item: ItemInstance) -> Color:
	if item.definition == null:
		return DEFAULT_COLOR
	for tag: StringName in CATEGORY_COLORS:
		if item.definition.has_tag(tag):
			return CATEGORY_COLORS[tag]
	return DEFAULT_COLOR


## Il testo sotto il nome dell'oggetto selezionato. `viewer_id` è chi guarda:
## se l'oggetto è di un altro lo si dice.
static func describe(item: ItemInstance, viewer_id: StringName) -> String:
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
	if item.owner_id != &"" and item.owner_id != viewer_id:
		lines.append("Non è tuo: appartiene a %s." % String(item.owner_id).capitalize())
	return "   ".join(lines)
