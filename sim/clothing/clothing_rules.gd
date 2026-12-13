class_name ClothingRules
extends RefCounted
## I vestiti sono oggetti veri (ItemDefinition con `wear_slot`): ognuno ha un padrone, si
## può rubare, regalare, vendere, e chiunque lo può indossare, giocatore compreso.
## Ognuno ha addosso un inventario a parte (AgentState.worn: un capo per posto del corpo) e
## il resto del suo guardaroba (NpcDefinition.clothes) nel baule di casa. Qui le regole
## pure: com'è vestito uno dai capi che ha addosso, cosa vuol dire cambiarsi, chi nasce
## con cosa. Niente nodi: il corpo lo ridisegna actors/npc/npc_look.gd.

const HEAD := &"testa"
const TORSO := &"busto"
const LEGS := &"gambe"
const FEET := &"piedi"
const SLOTS: Array[StringName] = [HEAD, TORSO, LEGS, FEET]

## Pezzi che sono il corpo e non un vestito: restano sempre, chiunque sia vestito come.
const BODY_PARTS: Array[StringName] = [&"pancia", &"nasone", &"orecchie", &"occhiali"]
## A quale posto del corpo va ogni pezzo (CharacterOutfit.GARMENTS).
const PART_SLOT := {
	&"gilet": TORSO, &"gilet_v": TORSO, &"grembiule": TORSO, &"sciarpa": TORSO, &"tonaca": TORSO,
	&"camice": TORSO, &"fascia": TORSO, &"colletto": TORSO, &"bretelle": TORSO, &"maniche_su": TORSO,
	&"pigiama": TORSO, &"gonna": LEGS, &"contadino": LEGS, &"stivali": FEET,
}
## Senza niente addosso in quel posto: canottiera, mutandoni, piedi scalzi.
const UNDERSHIRT := Color(0.88, 0.86, 0.8)
const UNDERPANTS := Color(0.8, 0.78, 0.72)


## Il capo che ha addosso in `slot`, o null.
static func worn_in(worn: Inventory, slot: StringName) -> ItemInstance:
	if worn == null:
		return null
	for item in worn.items:
		if item.definition != null and item.definition.wear_slot == slot:
			return item
	return null


## La scheda con i capi che ha addosso (una copia: la risorsa condivisa non si tocca).
## Chi non ha un guardaroba (`clothes` vuoto) e niente addosso resta com'è.
static func compose(base: NpcDefinition, worn: Array[ItemInstance]) -> NpcDefinition:
	if base == null or (base.clothes.is_empty() and worn.is_empty()):
		return base
	var d := base.duplicate() as NpcDefinition
	var parts: Array[StringName] = []
	for g in base.outfit:
		if BODY_PARTS.has(g):
			parts.append(g)
	var colors := {}
	d.shirt_color = UNDERSHIRT
	d.pants_color = UNDERPANTS
	d.shoes_color = base.skin_color.darkened(0.15)
	d.headwear = &""
	for slot in SLOTS:
		for item in worn:
			var def := item.definition
			if def == null or def.wear_slot != slot:
				continue
			match slot:
				TORSO:
					d.shirt_color = def.wear_color
				LEGS:
					d.pants_color = def.wear_color
				FEET:
					d.shoes_color = def.wear_color
				HEAD:
					d.headwear = def.wear_headwear
					colors[def.wear_headwear] = def.wear_accent
			for g in def.wear_parts:
				if not parts.has(g):
					parts.append(g)
				colors[g] = def.wear_accent
			break
	d.outfit = parts
	d.garment_colors = colors
	return d


## I capi (id dei tipi) dell'abito `look` di questa scheda; vuoto se non ce l'ha.
static func set_items(def: NpcDefinition, look: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var row: Variant = def.clothes.get(String(look), def.clothes.get(look, []))
	if row is Array:
		for id: Variant in row:
			out.append(StringName(id))
	return out


## Tutti i capi del guardaroba, una volta sola per tipo (lo stesso paio di scarpe può
## stare in più abiti).
static func all_items(def: NpcDefinition) -> Array[StringName]:
	var out: Array[StringName] = []
	for look: Variant in def.clothes:
		for id in set_items(def, StringName(look)):
			if not out.has(id):
				out.append(id)
	return out


## La prima volta: crea i capi del guardaroba, suoi; quelli di tutti i giorni addosso,
## gli altri in `wardrobe` (il baule di casa; null = se li tiene addosso solo quelli di
## tutti i giorni). Torna quanti capi ha creato.
static func dress_first_time(def: NpcDefinition, owner_id: StringName, worn: Inventory, wardrobe: Inventory, items: ItemRegistry, hour: float) -> int:
	var everyday := set_items(def, &"")
	var made := 0
	for id in all_items(def):
		var type := ItemDefinition.find(id)
		if type == null or not type.is_garment():
			continue
		var on_body := everyday.has(id) and worn_in(worn, type.wear_slot) == null
		if not on_body and wardrobe == null:
			continue
		var item := items.create(type, owner_id)
		made += 1
		Inventory.transfer(item, null, worn if on_body else wardrobe, owner_id, hour)
	return made


## Si cambia per l'abito `look`: per ogni posto del corpo, se nell'abito c'è un capo
## diverso da quello che ha addosso e lo trova (suo) in `wardrobe`, li scambia. Un posto
## che l'abito lascia scoperto (in casa niente cappello) si libera. Quello che manca
## (rubato, prestato) non si mette: resta com'è. Torna true se ha cambiato qualcosa.
static func change_to(def: NpcDefinition, look: StringName, owner_id: StringName, worn: Inventory, wardrobe: Inventory, hour: float) -> bool:
	if wardrobe == null:
		return false
	var wanted := set_items(def, look)
	if wanted.is_empty() and look != &"":
		wanted = set_items(def, &"")
	if wanted.is_empty():
		return false
	var changed := false
	for slot in SLOTS:
		var want: ItemInstance = null
		var needed := false
		for id in wanted:
			var type := ItemDefinition.find(id)
			if type == null or type.wear_slot != slot:
				continue
			needed = true
			var on := worn_in(worn, slot)
			if on != null and on.item_id == id:
				want = on
				break
			want = _find_own(wardrobe, id, owner_id)
			if want != null:
				break
		var current := worn_in(worn, slot)
		if not needed and current != null:
			changed = Inventory.transfer(current, worn, wardrobe, owner_id, hour) or changed
			continue
		if want == null or want == current:
			continue
		if current != null and not Inventory.transfer(current, worn, wardrobe, owner_id, hour):
			continue
		Inventory.transfer(want, wardrobe, worn, owner_id, hour)
		changed = true
	return changed


static func _find_own(inv: Inventory, item_id: StringName, owner_id: StringName) -> ItemInstance:
	for item in inv.items:
		if item.item_id == item_id and item.owner_id == owner_id:
			return item
	for item in inv.items:
		if item.item_id == item_id:
			return item  # di uno di casa, uguale: va bene lo stesso
	return null


## Mette addosso `item` (dall'inventario `from`): quello che c'era in quel posto torna in
## `from`. False se non è un capo o non c'è posto per quello tolto.
static func put_on(item: ItemInstance, from: Inventory, worn: Inventory, by: StringName, hour: float) -> bool:
	if item == null or item.definition == null or not item.definition.is_garment() or not from.has(item):
		return false
	var current := worn_in(worn, item.definition.wear_slot)
	if current != null:
		if not Inventory.transfer(item, from, worn, by, hour):
			return false
		if not Inventory.transfer(current, worn, from, by, hour):
			Inventory.transfer(item, worn, from, by, hour)  # non ci sta: rimette com'era
			return false
		return true
	return Inventory.transfer(item, from, worn, by, hour)


## Si toglie `item` e lo mette in `to`. False se non c'è posto.
static func take_off(item: ItemInstance, worn: Inventory, to: Inventory, by: StringName, hour: float) -> bool:
	if item == null or not worn.has(item):
		return false
	return Inventory.transfer(item, worn, to, by, hour)


## Dove sta `item` di `agent`: addosso o nell'inventario.
static func holder_of(agent: AgentState, item: ItemInstance) -> Inventory:
	if agent != null and agent.worn != null and agent.worn.has(item):
		return agent.worn
	return agent.inventory if agent != null else null


## Chi è vestito con roba di `owner_id` (il capo più in vista: testa, busto, gambe, piedi).
static func wearing_of(worn: Inventory, owner_id: StringName) -> ItemInstance:
	if worn == null:
		return null
	for slot: StringName in [TORSO, HEAD, LEGS, FEET]:
		var item := worn_in(worn, slot)
		if item != null and item.owner_id == owner_id:
			return item
	return null
