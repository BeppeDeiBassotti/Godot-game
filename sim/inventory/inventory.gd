class_name Inventory
extends RefCounted
## Inventario unico per tutti: giocatore, NPC e, in futuro, contenitori e negozio.
## Ha un limite di peso e di posti. Gli oggetti si spostano SOLO con
## Inventory.transfer(), che registra il passaggio nella storia dell'oggetto.
## TODO(milestone 3): far passare transfer() dalla percezione (furti e prestiti visti da qualcuno).

signal changed

## Di chi è l'inventario: &"player", &"ernesto", &"cassapanca_rosa", ...
var owner_id: StringName
## Capacità senza zaino: peso in kg e numero di caselle.
var base_weight: float = 20.0
var base_slots: int = 12
## Lo zaino indossato (è anche tra gli oggetti): aggiunge caselle e peso
## (ItemDefinition.extra_slots / extra_weight). null = nessuno.
## Lo imposta AgentState.equip(zaino, AgentState.SLOT_BACK).
var capacity_item: ItemInstance
var items: Array[ItemInstance] = []

## Peso massimo in kg, zaino compreso.
var max_weight: float:
	get:
		return base_weight + (capacity_item.definition.extra_weight if capacity_item != null and capacity_item.definition != null else 0.0)

## Numero massimo di oggetti (caselle), zaino compreso.
var max_slots: int:
	get:
		return base_slots + (capacity_item.definition.extra_slots if capacity_item != null and capacity_item.definition != null else 0)


static func create(p_owner_id: StringName, p_max_weight: float = 20.0, p_max_slots: int = 12) -> Inventory:
	var inv := Inventory.new()
	inv.owner_id = p_owner_id
	inv.base_weight = p_max_weight
	inv.base_slots = p_max_slots
	return inv


## Vero se l'oggetto si può togliere. Lo zaino indossato si può togliere solo
## se tutto il resto entra nella capacità senza zaino.
func can_remove(item: ItemInstance) -> bool:
	if not has(item):
		return false
	if item != capacity_item:
		return true
	return _slots_without(item) <= base_slots and total_weight() - item.weight <= base_weight + 0.0001


## Indossa (o toglie, con null) lo zaino. Toglierlo fallisce se le cose non ci starebbero più.
func set_capacity_item(item: ItemInstance) -> bool:
	if item != null and not has(item):
		return false
	if item == null and capacity_item != null and (used_slots() > base_slots or total_weight() > base_weight + 0.0001):
		return false
	capacity_item = item
	changed.emit()
	return true


## Caselle libere.
func free_slots() -> int:
	return max_slots - used_slots()


## Le pile: gli oggetti piccoli dello stesso tipo e padrone stanno insieme in una
## casella, fino a ItemSize.stack_max() (8 mele, 2 bottiglie). Ogni pila è una casella.
func stacks() -> Array[Array]:
	return ItemSize.group(items)


## Caselle occupate (le pile, non gli oggetti).
func used_slots() -> int:
	return stacks().size()


## La pila in cui sta l'oggetto (vuota se non c'è).
func stack_of(item: ItemInstance) -> Array:
	for pile: Array in stacks():
		if pile.has(item):
			return pile
	return []


## Ci starebbe un oggetto di questo tipo (di `owner`)? Peso e caselle, pile comprese.
func has_room_for(def: ItemDefinition, p_owner: StringName = &"") -> bool:
	if def == null:
		return false
	var probe := ItemInstance.create(def, -1, p_owner)
	return can_add(probe)


func _slots_without(item: ItemInstance) -> int:
	var rest: Array[ItemInstance] = items.duplicate()
	rest.erase(item)
	return ItemSize.group(rest).size()


func _slots_with(item: ItemInstance) -> int:
	var more: Array[ItemInstance] = items.duplicate()
	more.append(item)
	return ItemSize.group(more).size()


func total_weight() -> float:
	var total := 0.0
	for item in items:
		total += item.weight
	return total


## Vero se c'è posto e il peso non supera il limite.
func can_add(item: ItemInstance) -> bool:
	# le cose ingombranti (sedie, casse) non stanno in tasca né nei cassetti: si spostano afferrandole
	if item != null and item.definition != null and item.definition.is_bulky():
		return false
	return item != null and not items.has(item) and _slots_with(item) <= max_slots and total_weight() + item.weight <= max_weight + 0.0001


func has(item: ItemInstance) -> bool:
	return items.has(item)


## Quanti oggetti di un certo tipo.
func count(item_id: StringName) -> int:
	var n := 0
	for item in items:
		if item.item_id == item_id:
			n += 1
	return n


## Il primo oggetto di un certo tipo, o null.
func find(item_id: StringName) -> ItemInstance:
	for item in items:
		if item.item_id == item_id:
			return item
	return null


## L'ultimo oggetto preso (quello che si posa per primo), o null.
func last() -> ItemInstance:
	return items[-1] if not items.is_empty() else null


## Sposta un oggetto. `from` o `to` possono essere null (= il mondo: per terra).
## `by` è chi compie il gesto, `hour` l'ora di gioco totale.
## Restituisce false (e non cambia nulla) se l'oggetto non c'è o non entra.
static func transfer(item: ItemInstance, from: Inventory, to: Inventory, by: StringName, hour: float) -> bool:
	if item == null:
		return false
	if from != null and not from.can_remove(item):
		return false
	if to != null and not to.can_add(item):
		return false
	if from != null:
		from.items.erase(item)
		if from.capacity_item == item:
			from.capacity_item = null
		from.changed.emit()
	if to != null:
		to.items.append(item)
		to.changed.emit()
	item.history.append({
		"by": by,
		"from": from.owner_id if from != null else &"mondo",
		"to": to.owner_id if to != null else &"mondo",
		"hour": hour,
	})
	return true


## L'oggetto viene usato e sparisce (legna intagliata, mela mangiata).
## Resta nella sua storia come passato a &"consumato".
static func consume(item: ItemInstance, from: Inventory, by: StringName, hour: float) -> bool:
	if item == null or from == null or not from.can_remove(item):
		return false
	from.items.erase(item)
	if from.capacity_item == item:
		from.capacity_item = null
	from.changed.emit()
	item.history.append({"by": by, "from": from.owner_id, "to": &"consumato", "hour": hour})
	return true


## Testo breve per la modalità debug: "mela x2, legna (1.4/20 kg)".
func summary() -> String:
	if items.is_empty():
		return "vuoto"
	var counts: Dictionary = {}
	var order: Array[String] = []
	for item in items:
		if not counts.has(item.display_name):
			counts[item.display_name] = 0
			order.append(item.display_name)
		counts[item.display_name] += 1
	var parts: PackedStringArray = []
	for name in order:
		var n: int = counts[name]
		parts.append(name if n == 1 else "%s x%d" % [name, n])
	return "%s (%.1f/%.0f kg)" % [", ".join(parts), total_weight(), max_weight]


## Per il salvataggio: gli oggetti interi (con id e storia) e quale fa da zaino.
func to_dict() -> Dictionary:
	return {"items": items.map(func(i: ItemInstance) -> Dictionary: return i.to_dict()),
		"backpack": capacity_item.uid if capacity_item != null else 0}


## Sostituisce il contenuto con quello salvato (gli oggetti di tipo sconosciuto si perdono).
func load_dict(d: Dictionary) -> void:
	items.clear()
	capacity_item = null
	var back := int(d.get("backpack", 0))
	for row: Variant in d.get("items", []):
		if not row is Dictionary:
			continue
		var item := ItemInstance.from_dict(row)
		if item.definition == null:
			continue
		items.append(item)
		if back != 0 and item.uid == back:
			capacity_item = item
	changed.emit()
