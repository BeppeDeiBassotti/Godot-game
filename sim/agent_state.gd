class_name AgentState
extends RefCounted
## La parte comune a giocatore e NPC nella simulazione (vedi docs/ARCHITETTURA.md, R1 e R2):
## chi è, cosa porta con sé e cosa ha in mano. Vive in sim/ ed è registrata in
## WorldState, così la mente dell'NPC la vede e il salvataggio la trova. Il corpo
## (Character) tiene solo un riferimento e mostra ciò che c'è qui.
## Qui stanno anche bisogni e soddisfazione: NpcMind li usa per decidere, il
## giocatore li avrà uguali (basta riempire `needs`).

signal equipment_changed(slot: StringName, item: ItemInstance)
## I soldi in tasca sono cambiati (Money.pay()).
@warning_ignore("unused_signal")
signal money_changed(amount: int)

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

## Punti di soddisfazione per ora con cui l'umore insegue lo stato dei bisogni.
const SATISFACTION_RATE := 8.0
## Punti per ora con cui una spinta passeggera all'umore (mood_bonus) svanisce.
const MOOD_FADE := 1.5
## Limite della spinta passeggera, in più o in meno.
const MOOD_LIMIT := 30.0
## Sotto questa soglia un bisogno è "critico" e pesa molto di più sull'umore.
const CRITICAL_NEED := 20.0

## &"player", &"ernesto", ...
var id: StringName
var inventory: Inventory
## Bisogni (0..100, 100 = soddisfatto): StringName -> Need. Vuoto = nessun bisogno.
var needs: Dictionary = {}
## Soddisfazione generale 0..100: l'umore. Segue lentamente i bisogni
## (update_satisfaction()) e controlla il resto: voglia di parlare, tono delle
## frasi, quanto si racconta in giro (vedi satisfaction_factor()).
var satisfaction: float = 70.0
## Spinta passeggera all'umore (punti di soddisfazione, anche negativi): un impegno
## rispettato o saltato, una bella o brutta notizia. Svanisce da sola (MOOD_FADE).
var mood_bonus: float = 0.0
## Quante volte la vescica ha ceduto (NeedRules.hardship): l'HUD se ne accorge da qui.
var accidents: int = 0
## Ore da sveglio in cui ci si stanca ancora di meno dopo una buona notte (HouseComfort).
var rested_hours: float = 0.0
## Salute e malesseri (avvelenamenti da funghi): sim/nature/agent_condition.gd.
var condition := AgentCondition.new()
## La barra rapida (tasti 1–6): quali oggetti dell'inventario stanno a portata di mano.
var hotbar: Hotbar
## Euro in tasca (interi). Si cambiano solo con Money.pay() (sim/economy/money.gd).
var money: int = 0
## L'oggetto del mondo che tiene afferrato davanti a sé (tasto E tenuto, GrabRules),
## null = niente. Non è nell'inventario: resta un oggetto per terra che si muove con
## lui, e per questo non si salva (al caricamento è per terra dov'era).
var carrying: ItemInstance
## Vero se quello che porta è roba d'altri ormai portata via dal suo posto
## (GrabRules.is_taken_away): chi lo vede gliene chiede conto (Challenge.spotted).
var carrying_away := false
## Cosa c'è in ciascuna mano (null = vuota). Lo zaino è inventory.capacity_item.
var _hands: Dictionary = {SLOT_MAIN: null, SLOT_OFF: null}
var _last_back: ItemInstance  # per accorgersi quando lo zaino cambia
## I vestiti che ha addosso (ClothingRules): un capo per posto del corpo. Non occupano le
## caselle dell'inventario; si mettono e si tolgono solo con Inventory.transfer().
var worn: Inventory
## Vero dopo che il suo guardaroba è nato (ClothingRules.dress_first_time): non si rifà.
var dressed := false


static func create(p_id: StringName, max_weight: float = BASE_WEIGHT, max_slots: int = BASE_SLOTS) -> AgentState:
	var a := AgentState.new()
	a.id = p_id
	a.inventory = Inventory.create(p_id, max_weight, max_slots)
	a.inventory.changed.connect(a._on_inventory_changed)
	a.hotbar = Hotbar.create(a.inventory)
	a.worn = Inventory.create(p_id, 20.0, ClothingRules.SLOTS.size())
	return a


## Fa calare i bisogni di `delta_hours` ore di gioco. `personality` (facoltativa)
## accelera o rallenta quelli legati a un asse del carattere.
func decay_needs(delta_hours: float, personality: Personality = null) -> void:
	var at_zero := {}
	for n: Need in needs.values():
		var before := n.value
		n.decay(delta_hours, personality)
		if n.value <= 0.0 and delta_hours > 0.0:
			# quante di queste ore le ha passate a zero (prima ci stava ancora arrivando)
			var rate := n.decay_rate(personality)
			at_zero[n.id] = maxf(delta_hours - (before / rate if rate > 0.0 else 0.0), 0.0)
	NeedRules.hardship(self, at_zero)


## Il valore verso cui tende la soddisfazione: media pesata dei bisogni,
## abbassata da ogni bisogno critico (chi ha una sete terribile non è
## contento anche se tutto il resto va bene).
func satisfaction_target() -> float:
	var total := 0.0
	var weights := 0.0
	var penalty := 0.0
	for n: Need in needs.values():
		total += n.value * n.weight
		weights += n.weight
		if n.value < CRITICAL_NEED:
			penalty += (CRITICAL_NEED - n.value) * n.weight
	if weights <= 0.0:
		return satisfaction
	return clampf(total / weights - penalty + mood_bonus, 0.0, 100.0)


## Dà una spinta passeggera all'umore (negativa se `points` < 0): la soddisfazione
## la insegue e poi torna dov'era man mano che la spinta svanisce.
func add_mood(points: float) -> void:
	mood_bonus = clampf(mood_bonus + points, -MOOD_LIMIT, MOOD_LIMIT)


## L'umore insegue lentamente lo stato dei bisogni (più le spinte passeggere).
func update_satisfaction(delta_hours: float) -> void:
	mood_bonus = move_toward(mood_bonus, 0.0, MOOD_FADE * delta_hours)
	satisfaction = move_toward(satisfaction, satisfaction_target(), SATISFACTION_RATE * delta_hours)


## 0.5..1.5: moltiplicatore generico per i sistemi che dipendono dall'umore.
func satisfaction_factor() -> float:
	return lerpf(0.5, 1.5, satisfaction / 100.0)


## Il bisogno più basso (per lamentarsene o per il debug), null se non ne ha.
func lowest_need() -> Need:
	var lowest: Need = null
	for n: Need in needs.values():
		if lowest == null or n.value < lowest.value:
			lowest = n
	return lowest


## L'oggetto in uno slot (mano principale, mano secondaria, schiena), o null.
func equipped_in(slot: StringName) -> ItemInstance:
	if slot == SLOT_BACK:
		return inventory.capacity_item
	return _hands.get(slot)


## Le braccia ferite permettono di tenere `item` lì (Survival, Wounds.arm_out)? Con un
## braccio solo c'è una mano sola, la principale, e niente cose a due mani; senza
## braccia si riesce appena a stringere una benda coi denti.
func can_hold(item: ItemInstance, slot: StringName) -> bool:
	if item == null or slot == SLOT_BACK:
		return true
	match condition.wounds.working_arms():
		2:
			return true
		1:
			return slot == SLOT_MAIN and not needs_two_hands(item)
	return slot == SLOT_MAIN and FirstAid.is_medicine(item.item_id)


## Perché non lo può tenere, a parole ("" = può).
func why_not_hold(item: ItemInstance, slot: StringName) -> String:
	if can_hold(item, slot):
		return ""
	if condition.wounds.working_arms() == 0:
		return "Non riesci a usare le braccia."
	return "Ci vogliono due mani, e un braccio non lo usi." if needs_two_hands(item) else "Quel braccio non lo usi: hai una mano sola."


static func needs_two_hands(item: ItemInstance) -> bool:
	var weapon := WeaponData.for_item(item.item_id)
	return (weapon != null and weapon.two_handed) or (item.definition != null and item.definition.is_bulky())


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
	if not can_hold(item, slot):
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
	if slot == SLOT_OFF and item != null and hotbar != null:
		hotbar.remove(item)  # passa nella mano sinistra: lascia la barra (come in Minecraft)
	_note_off_hand()
	equipment_changed.emit(slot, item)
	return true


## F: l'oggetto della mano destra passa nella sinistra e viceversa, come in Minecraft.
## Quello che era a sinistra prende il posto della barra da cui veniva quello di destra
## (o il primo libero). False se le mani sono vuote.
func swap_hands() -> bool:
	var main: ItemInstance = _hands[SLOT_MAIN]
	var off: ItemInstance = _hands[SLOT_OFF]
	if main == null and off == null:
		return false
	if condition.wounds.working_arms() < 2:
		return false
	var index := hotbar.pile_index(main) if hotbar != null and main != null else (hotbar.selected if hotbar != null else -1)
	if hotbar != null and main != null:
		hotbar.clear(index)
	_hands[SLOT_MAIN] = off
	_hands[SLOT_OFF] = main
	_note_off_hand()
	if hotbar != null and off != null:
		if index < 0 or hotbar.item_at(index) != null:
			index = hotbar.first_free()
		if index >= 0:
			hotbar.slots[index] = off
		hotbar.selected = index
	equipment_changed.emit(SLOT_OFF, main)
	equipment_changed.emit(SLOT_MAIN, off)
	return true


## La barra deve sapere cosa c'è nella mano sinistra: quella pila non ci va.
func _note_off_hand() -> void:
	if hotbar != null:
		hotbar.apart = _hands[SLOT_OFF]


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
			# a sinistra resta la pila: mangiata una mela, in mano c'è la successiva
			var next := _same_pile_left(item) if slot == SLOT_OFF else null
			_hands[slot] = next
			_note_off_hand()
			equipment_changed.emit(slot, next)


func _same_pile_left(gone: ItemInstance) -> ItemInstance:
	for other in inventory.items:
		if ItemSize.stacks_with(other, gone) and slot_of(other) == &"" and (hotbar == null or not hotbar.covers(other)):
			return other
	return null


## Non tiene più niente afferrato: lo chiama chi lascia la presa, il caricamento e
## il corpo che nasce (l'AgentState del giocatore sopravvive alla scena).
func drop_carried() -> void:
	carrying = null
	carrying_away = false


## Per il salvataggio: inventario, mani, barra rapida, bisogni, umore e salute.
## Un bisogno si salva intero, così chi non ne aveva (il giocatore) li ritrova.
func to_dict() -> Dictionary:
	var hands := {}
	for slot: StringName in _hands:
		var item: ItemInstance = _hands[slot]
		hands[String(slot)] = item.uid if item != null else 0
	var need_rows := {}
	for n: Need in needs.values():
		need_rows[String(n.id)] = {"value": n.value, "decay_per_hour": n.decay_per_hour,
			"personality_axis": String(n.personality_axis), "weight": n.weight}
	return {"inventory": inventory.to_dict(), "hands": hands, "hotbar": hotbar.to_dict(),
		"needs": need_rows, "satisfaction": satisfaction, "mood_bonus": mood_bonus,
		"accidents": accidents, "rested_hours": rested_hours, "money": money, "condition": condition.to_dict(),
		"worn": worn.to_dict(), "dressed": dressed}


func load_dict(d: Dictionary) -> void:
	drop_carried()  # quello che teneva afferrato non si salva: al caricamento è per terra
	inventory.load_dict(d.get("inventory", {}))
	_last_back = inventory.capacity_item
	var hands: Dictionary = d.get("hands", {})
	for slot: StringName in _hands.keys():
		_hands[slot] = _item_with_uid(int(hands.get(String(slot), 0)))
	hotbar.load_dict(d.get("hotbar", {}))
	var rows: Dictionary = d.get("needs", {})
	for key: Variant in rows:
		var need_id := StringName(key)
		var row: Dictionary = rows[key]
		var n: Need = needs.get(need_id)
		if n == null:
			n = Need.new()
			n.id = need_id
			n.decay_per_hour = float(row.get("decay_per_hour", n.decay_per_hour))
			n.personality_axis = StringName(row.get("personality_axis", ""))
			n.weight = float(row.get("weight", n.weight))
			needs[need_id] = n
		n.value = float(row.get("value", n.value))
	satisfaction = float(d.get("satisfaction", satisfaction))
	mood_bonus = float(d.get("mood_bonus", 0.0))
	accidents = int(d.get("accidents", 0))
	rested_hours = float(d.get("rested_hours", 0.0))
	if d.has("money"):
		money = int(d["money"])
		money_changed.emit(money)
	if d.has("condition"):
		condition = AgentCondition.from_dict(d["condition"])
	if d.has("worn"):
		worn.load_dict(d["worn"])
	dressed = bool(d.get("dressed", dressed))
	for slot in SLOTS:
		equipment_changed.emit(slot, equipped_in(slot))


func _item_with_uid(uid: int) -> ItemInstance:
	if uid == 0:
		return null
	for item in inventory.items:
		if item.uid == uid:
			return item
	return null
