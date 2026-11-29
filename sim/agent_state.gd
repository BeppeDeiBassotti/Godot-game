class_name AgentState
extends RefCounted
## La parte comune a giocatore e NPC nella simulazione (vedi docs/ARCHITETTURA.md, R1 e R2):
## chi è, cosa porta con sé e cosa ha in mano. Vive in sim/ ed è registrata in
## WorldState, così la mente dell'NPC la vede e il salvataggio la trova. Il corpo
## (Character) tiene solo un riferimento e mostra ciò che c'è qui.
## TODO(milestone 2): spostare qui anche needs e satisfaction da NpcMind,
## quando il giocatore avrà i suoi bisogni.

signal equipment_changed(slot: StringName, item: ItemInstance)

## Id del giocatore: usare sempre questa costante invece di scrivere &"player".
const PLAYER_ID := &"player"

## Dove si può tenere un oggetto. Gli oggetti in mano o sulla schiena restano
## anche nell'inventario (occupano una casella e pesano).
const SLOT_MAIN := &"mano_principale"
const SLOT_OFF := &"mano_secondaria"
const SLOT_BACK := &"schiena"
const SLOTS: Array[StringName] = [SLOT_MAIN, SLOT_OFF, SLOT_BACK]

## Capacità senza zaino.
const BASE_SLOTS := 8
const BASE_WEIGHT := 20.0

## &"player", &"ernesto", ...
var id: StringName
var inventory: Inventory
## Salute e malesseri (avvelenamenti da funghi): sim/nature/agent_condition.gd.
var condition := AgentCondition.new()
## Cosa c'è in ciascuna mano (null = vuota). Lo zaino è inventory.capacity_item.
var _hands: Dictionary = {SLOT_MAIN: null, SLOT_OFF: null}
var _last_back: ItemInstance  # per accorgersi quando lo zaino cambia


static func create(p_id: StringName, max_weight: float = BASE_WEIGHT, max_slots: int = BASE_SLOTS) -> AgentState:
	var a := AgentState.new()
	a.id = p_id
	a.inventory = Inventory.create(p_id, max_weight, max_slots)
	a.inventory.changed.connect(a._on_inventory_changed)
	return a


## L'oggetto in uno slot (mano principale, mano secondaria, schiena), o null.
func equipped_in(slot: StringName) -> ItemInstance:
	if slot == SLOT_BACK:
		return inventory.capacity_item
	return _hands.get(slot)


## In quale slot si trova l'oggetto (&"" = solo nell'inventario).
func slot_of(item: ItemInstance) -> StringName:
	if item == null:
		return &""
	for slot in SLOTS:
		if equipped_in(slot) == item:
			return slot
	return &""


## Mette un oggetto dell'inventario in uno slot (null = svuota lo slot).
## Un oggetto sta in un solo slot alla volta: se era altrove, si sposta.
## Sulla schiena vanno solo gli zaini. Restituisce false se non si può.
func equip(item: ItemInstance, slot: StringName) -> bool:
	if not SLOTS.has(slot):
		return false
	if item != null and not inventory.has(item):
		return false
	if item == equipped_in(slot):
		return true
	if slot == SLOT_BACK:
		if item != null and (item.definition == null or not item.definition.is_backpack()):
			return false
		var old_slot := slot_of(item)
		# set_capacity_item emette inventory.changed: _on_inventory_changed avvisa del cambio.
		if not inventory.set_capacity_item(item):
			return false  # togliendo lo zaino le cose non ci starebbero più
		if old_slot != &"" and old_slot != SLOT_BACK:
			_hands[old_slot] = null
			equipment_changed.emit(old_slot, null)
		return true
	var previous := slot_of(item)
	if previous == SLOT_BACK:
		if not inventory.set_capacity_item(null):
			return false
	elif previous != &"":
		_hands[previous] = null
		equipment_changed.emit(previous, null)
	_hands[slot] = item
	equipment_changed.emit(slot, item)
	return true


## Svuota lo slot. Per lo zaino fallisce se le cose non ci starebbero più.
func unequip(slot: StringName) -> bool:
	return equip(null, slot)


## Un oggetto uscito dall'inventario (posato, dato, consumato) lascia la mano;
## e se lo zaino è cambiato, lo si dice a chi ascolta (il corpo, l'interfaccia).
func _on_inventory_changed() -> void:
	if inventory.capacity_item != _last_back:
		_last_back = inventory.capacity_item
		equipment_changed.emit(SLOT_BACK, _last_back)
	for slot: StringName in _hands:
		var item: ItemInstance = _hands[slot]
		if item != null and not inventory.has(item):
			_hands[slot] = null
			equipment_changed.emit(slot, null)
