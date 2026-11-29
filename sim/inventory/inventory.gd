class_name Inventory
extends RefCounted
## Inventario unico per tutti: giocatore, NPC e, in futuro, contenitori e negozio.
## Ha un limite di peso e di posti. Gli oggetti si spostano SOLO con
## Inventory.transfer(), che registra il passaggio nella storia dell'oggetto.
## TODO(milestone 3): far passare transfer() dalla percezione (furti e prestiti visti da qualcuno).

signal changed

## Di chi è l'inventario: &"player", &"ernesto", &"cassapanca_rosa", ...
var owner_id: StringName
## Peso massimo in kg.
var max_weight: float = 20.0
## Numero massimo di oggetti.
var max_slots: int = 12
var items: Array[ItemInstance] = []


static func create(p_owner_id: StringName, p_max_weight: float = 20.0, p_max_slots: int = 12) -> Inventory:
	var inv := Inventory.new()
	inv.owner_id = p_owner_id
	inv.max_weight = p_max_weight
	inv.max_slots = p_max_slots
	return inv


func total_weight() -> float:
	var total := 0.0
	for item in items:
		total += item.weight
	return total


## Vero se c'è posto e il peso non supera il limite.
func can_add(item: ItemInstance) -> bool:
	return item != null and not items.has(item) and items.size() < max_slots and total_weight() + item.weight <= max_weight + 0.0001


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
	if from != null and not from.has(item):
		return false
	if to != null and not to.can_add(item):
		return false
	if from != null:
		from.items.erase(item)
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
	if item == null or from == null or not from.has(item):
		return false
	from.items.erase(item)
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
