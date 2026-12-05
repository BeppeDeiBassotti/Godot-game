class_name Hotbar
extends RefCounted
## La barra rapida: SIZE posti numerati (tasti 1–6) che indicano oggetti
## dell'inventario. Non è un contenitore: gli oggetti restano nell'Inventory (peso e
## caselle li conta lui) e la barra dice solo quali stanno "a portata di mano".
## Sta nell'AgentState, quindi ce l'hanno anche gli NPC (per ora non la usano).
##
## Regole:
## - un oggetto che entra nell'inventario va da solo nel primo posto libero
##   (gli zaini no: si indossano);
## - un oggetto che esce lascia il posto, e se nell'inventario c'è un altro oggetto
##   dello stesso tipo prende il suo posto (mangi una mela, arriva la successiva);
## - un oggetto sta in un posto solo: assegnarlo altrove scambia i due posti;
## - un posto indica una pila intera (Inventory.stacks(): 8 mele in una casella): la
##   seconda mela raccolta va nella pila della prima e non prende un altro posto, e due
##   posti non indicano mai la stessa pila;
## - un posto si può scegliere anche se è vuoto (`selected`): vuol dire mani vuote.

const SIZE := 6

var slots: Array[ItemInstance] = []
## Il posto scelto adesso (−1 = nessuno). Può essere vuoto: si sta a mani vuote.
var selected := -1
var inventory: Inventory
## L'oggetto nella mano sinistra (lo tiene aggiornato AgentState): la sua pila sta lì e
## non nella barra.
var apart: ItemInstance
## Gli oggetti che l'inventario aveva all'ultimo controllo: serve a capire chi è nuovo.
var _known: Array[ItemInstance] = []


static func create(p_inventory: Inventory) -> Hotbar:
	var bar := Hotbar.new()
	bar.slots.resize(SIZE)
	bar.inventory = p_inventory
	if p_inventory != null:
		bar._known = p_inventory.items.duplicate()
		p_inventory.changed.connect(bar.sync)
	return bar


func item_at(index: int) -> ItemInstance:
	return slots[index] if index >= 0 and index < SIZE else null


## Posto dell'oggetto nella barra, o -1.
func index_of(item: ItemInstance) -> int:
	return slots.find(item) if item != null else -1


func has(item: ItemInstance) -> bool:
	return index_of(item) >= 0


## Vero se la pila dell'oggetto è già nella barra (l'oggetto stesso o uno della sua pila).
func covers(item: ItemInstance) -> bool:
	if pile_index(item) >= 0:
		return true
	if apart == null or item == null:
		return false
	return item == apart or (inventory != null and inventory.stack_of(item).has(apart))


## La pila indicata dal posto `index` (vuota se il posto è vuoto).
func pile_at(index: int) -> Array:
	var item := item_at(index)
	if item == null:
		return []
	if inventory == null:
		return [item]
	var pile := inventory.stack_of(item)
	return pile if not pile.is_empty() else [item]


## Primo posto libero, o -1.
func first_free() -> int:
	return slots.find(null)


## Mette l'oggetto (che deve essere nell'inventario) al posto `index`. Se era già
## in un altro posto, i due posti si scambiano. Restituisce false se non si può.
func assign(item: ItemInstance, index: int) -> bool:
	if index < 0 or index >= SIZE or item == null or inventory == null or not inventory.has(item):
		return false
	var old := pile_index(item)  # un altro della stessa pila già nella barra: si sposta la pila
	if old == index:
		return true
	var there := slots[index]
	slots[index] = item
	if old >= 0:
		slots[old] = there
	return true


## Sceglie il posto `index` (tasti 1–6, rotellina) e dice cosa va in mano: l'oggetto che
## c'è, o null se il posto è vuoto. Scegliere di nuovo il posto dell'oggetto che si ha
## già in mano (`held`) lo rimette via: mani vuote, nessun posto scelto.
func choose(index: int, held: ItemInstance) -> ItemInstance:
	if index < 0 or index >= SIZE:
		return held
	var item := slots[index]
	if item != null and item == held:
		selected = -1
		return null
	selected = index
	return item


## Il posto dopo (step = 1) o prima (−1) di quello scelto, vuoti compresi.
func step_from(step: int) -> int:
	var from := selected
	if from < 0:
		from = -1 if step > 0 else SIZE
	return posmod(from + step, SIZE)


## Qualcuno ha cambiato l'oggetto in mano (anche dall'inventario): il posto scelto segue.
## A mani vuote resta scelto un posto vuoto; uno con dentro un oggetto non vale più.
func note_held(item: ItemInstance) -> void:
	if item != null:
		selected = index_of(item)
	elif item_at(selected) != null:
		selected = -1


## Libera il posto (l'oggetto resta nell'inventario).
func clear(index: int) -> void:
	if index >= 0 and index < SIZE:
		slots[index] = null


func remove(item: ItemInstance) -> void:
	clear(pile_index(item))


## Il posto che indica la pila dell'oggetto (l'oggetto stesso o un altro della pila), o -1.
func pile_index(item: ItemInstance) -> int:
	var at := index_of(item)
	if at >= 0 or inventory == null or item == null:
		return at
	for other: ItemInstance in inventory.stack_of(item):
		if has(other):
			return index_of(other)
	return -1


## Rimette la barra d'accordo con l'inventario (chiamata a ogni suo cambiamento).
func sync() -> void:
	if inventory == null:
		return
	# chi è uscito lascia il posto, o lo passa a un altro dello stesso tipo
	for i in SIZE:
		var item := slots[i]
		if item == null or inventory.has(item):
			continue
		slots[i] = _same_kind_off_bar(item.item_id)
	# due posti sulla stessa pila (due mele raccolte prima delle pile): ne resta uno
	var piles := inventory.stacks()
	var seen: Array = []
	for i in SIZE:
		if slots[i] == null:
			continue
		var pile := _pile_in(piles, slots[i])
		if seen.has(pile) or (apart != null and pile.has(apart)):
			slots[i] = null
		else:
			seen.append(pile)
	# chi è entrato va nel primo posto libero, se la sua pila non c'è già
	for item in inventory.items:
		if _known.has(item) or covers(item):
			continue
		if item.definition != null and item.definition.is_backpack():
			continue
		var free := first_free()
		if free < 0:
			break
		slots[free] = item
	_known = inventory.items.duplicate()


func _same_kind_off_bar(item_id: StringName) -> ItemInstance:
	for other in inventory.items:
		if other.item_id == item_id and not covers(other):
			return other
	return null


static func _pile_in(piles: Array[Array], item: ItemInstance) -> Array:
	for pile: Array in piles:
		if pile.has(item):
			return pile
	return [item]


## Per il salvataggio: gli uid degli oggetti (0 = posto vuoto).
func to_dict() -> Dictionary:
	var uids: Array[int] = []
	for item in slots:
		uids.append(item.uid if item != null else 0)
	return {"slots": uids}


## Rimette la barra dagli uid salvati, cercando gli oggetti nell'inventario.
func load_dict(data: Dictionary) -> void:
	slots.fill(null)
	var uids: Array = data.get("slots", [])
	for i in mini(uids.size(), SIZE):
		var uid := int(uids[i])
		if uid == 0 or inventory == null:
			continue
		for item in inventory.items:
			if item.uid == uid:
				slots[i] = item
	if inventory != null:
		_known = inventory.items.duplicate()
