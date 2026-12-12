class_name InventoryItemView
extends RefCounted
## Come si presenta un oggetto nell'interfaccia: colore di fondo della casella,
## categoria, scheda e descrizione. Solo aspetto, nessuna azione: la casella è
## ui/item_cell.gd, i gesti li collega ui/inventory_screen.gd.

## Colore di fondo delle caselle per categoria (prima tag che corrisponde): toni
## spenti della stessa famiglia, come chiede docs/STILE.md.
const CATEGORY_COLORS := {
	&"cibo": Color(0.18, 0.22, 0.16, 0.92),
	&"arma_da_fuoco": Color(0.24, 0.16, 0.15, 0.92),
	&"arma_bianca": Color(0.23, 0.17, 0.15, 0.92),
	&"munizioni": Color(0.24, 0.21, 0.14, 0.92),
	&"attrezzo": Color(0.2, 0.2, 0.21, 0.92),
	&"zaino": Color(0.19, 0.22, 0.16, 0.92),
	&"combustibile": Color(0.23, 0.18, 0.13, 0.92),
	&"chiave": Color(0.23, 0.21, 0.14, 0.92),
}
## Nome della categoria nella scheda dell'oggetto.
const CATEGORY_NAMES := {
	&"cibo": "Cibo",
	&"arma_da_fuoco": "Arma da fuoco",
	&"arma_bianca": "Arma",
	&"munizioni": "Munizioni",
	&"attrezzo": "Attrezzo",
	&"zaino": "Zaino",
	&"combustibile": "Combustibile",
	&"chiave": "Chiave",
}
const DEFAULT_COLOR := Color(0.18, 0.19, 0.21, 0.92)
## Come si chiamano i posti addosso.
const SLOT_LABELS := {
	&"mano_principale": "Mano destra",
	&"mano_secondaria": "Mano sinistra",
	&"schiena": "Schiena",
}


## Colore di fondo secondo la categoria dell'oggetto.
static func color_for(item: ItemInstance) -> Color:
	if item.definition == null:
		return DEFAULT_COLOR
	if item.definition.is_key():
		return CATEGORY_COLORS[&"chiave"]
	for tag: StringName in CATEGORY_COLORS:
		if item.definition.has_tag(tag):
			return CATEGORY_COLORS[tag]
	return DEFAULT_COLOR


## Categoria leggibile ("Cibo", "Arma"...), o "" se non ne ha una nota.
static func category_name(item: ItemInstance) -> String:
	if item.definition == null:
		return ""
	if item.definition.is_key():
		return CATEGORY_NAMES[&"chiave"]
	for tag: StringName in CATEGORY_NAMES:
		if item.definition.has_tag(tag):
			return CATEGORY_NAMES[tag]
	return ""


## Il testo della scheda che compare passando sopra una casella: prima riga il
## nome, poi categoria, peso, padrone e usura, poi la descrizione.
static func tooltip(item: ItemInstance) -> String:
	var meta: PackedStringArray = []
	var cat := category_name(item)
	if cat != "":
		meta.append(cat)
	meta.append("%.1f kg" % item.weight)
	if item.owner_id != &"" and item.owner_id != AgentState.PLAYER_ID:
		meta.append("di %s" % String(item.owner_id).capitalize().replace("_", " "))
	if item.condition < 99.5:
		meta.append("stato %d%%" % roundi(item.condition))
	var text := "%s\n%s" % [MushroomLore.shown_name(item.definition, WorldState.player_knowledge), " · ".join(meta)]
	var about := MushroomLore.shown_text(item.definition, WorldState.player_knowledge)
	if about != "":
		text += "\n" + about
	return text


## Il testo sotto il nome dell'oggetto selezionato. `viewer_id` è chi guarda:
## se l'oggetto è di un altro lo si dice.
static func describe(item: ItemInstance, viewer_id: StringName) -> String:
	var lines: PackedStringArray = []
	var about := MushroomLore.shown_text(item.definition, WorldState.player_knowledge)
	if about != "":
		lines.append(about)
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
