class_name LockRules
extends RefCounted
## Regole pure di chiavi e serrature: quale attrezzo scassina o forza, con che
## probabilità, quanto rumore fa, come si copia una chiave e quando un
## proprietario si accorge che una sua chiave non c'è più.

## Attrezzi per scassinare (id oggetto -> bravura 0..1).
## TODO(0.11): spostarli in ItemDefinition quando il generatore degli oggetti li supporta.
const PICK_TOOLS := {&"grimaldello": 1.0, &"cacciavite": 0.4, &"coltello": 0.25}
## Attrezzi per forzare (id oggetto -> forza 0..1): più forza, meno tempo.
const FORCE_TOOLS := {&"piccone": 1.0, &"accetta": 0.9, &"martello": 0.75, &"pala": 0.6, &"chiave_inglese": 0.5, &"forcone": 0.4}
## Secondi per un tentativo di scasso con un attrezzo di bravura 1.
const PICK_SECONDS := 4.0
## Secondi per forzare con un attrezzo di forza 1.
const FORCE_SECONDS := 3.0
## Raggio (metri) entro cui gli NPC sentono il rumore.
const PICK_NOISE_RADIUS := 4.0
const FORCE_NOISE_RADIUS := 25.0
## Probabilità che un attrezzo da scasso si rompa a ogni tentativo fallito.
const PICK_BREAK_CHANCE := 0.2
## Chi ha fatto qualcosa che nessuno ha visto.
const SOMEONE := &"qualcuno"


## Una chiave di `lock_id` in questo inventario, o null.
static func key_in(inventory: Inventory, lock_id: StringName) -> ItemInstance:
	if inventory == null or lock_id == &"":
		return null
	for item in inventory.items:
		if item.definition != null and item.definition.opens_lock == lock_id:
			return item
	return null


static func pick_skill(tool: ItemInstance) -> float:
	return PICK_TOOLS.get(tool.item_id, 0.0) if tool != null else 0.0


static func force_power(tool: ItemInstance) -> float:
	return FORCE_TOOLS.get(tool.item_id, 0.0) if tool != null else 0.0


## Probabilità che un tentativo di scasso riesca.
static func pick_chance(difficulty: float, skill: float) -> float:
	if skill <= 0.0:
		return 0.0
	return clampf((1.0 - difficulty) * skill + 0.1, 0.05, 0.95)


## Un tentativo di scasso. Risultato: {"ok": bool, "tool_broken": bool}.
## Se riesce, la serratura si apre.
static func try_pick(locks: LockRegistry, lock_id: StringName, tool: ItemInstance, rng: RandomNumberGenerator) -> Dictionary:
	var def := locks.definition(lock_id)
	var skill := pick_skill(tool)
	if def == null or skill <= 0.0:
		return {"ok": false, "tool_broken": false}
	if rng.randf() < pick_chance(def.difficulty, skill):
		locks.set_locked(lock_id, false)
		return {"ok": true, "tool_broken": false}
	return {"ok": false, "tool_broken": rng.randf() < PICK_BREAK_CHANCE}


## Forzare riesce sempre se l'attrezzo è adatto, ma rompe la serratura.
static func force(locks: LockRegistry, lock_id: StringName, tool: ItemInstance) -> bool:
	if not locks.has_lock(lock_id) or force_power(tool) <= 0.0:
		return false
	locks.break_lock(lock_id)
	return true


## Il fabbro fa una copia: nuova istanza dello stesso tipo, di proprietà di chi la chiede.
static func copy_key(original: ItemInstance, registry: ItemRegistry, new_owner: StringName) -> ItemInstance:
	if original == null or original.definition == null or not original.definition.is_key():
		return null
	return registry.create(original.definition, new_owner)


## Le chiavi di `owner_id` che non sono né addosso a lui né in un suo contenitore.
## `container_owners`: id contenitore -> id proprietario (WorldState.containers).
## Le copie fatte fare da altri (proprietario diverso) non contano: lui non le conosce.
static func missing_keys(owner_id: StringName, locks: LockRegistry, registry: ItemRegistry, container_owners: Dictionary) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for lock_id in locks.owned_by(owner_id):
		for key in registry.keys_for(lock_id):
			if key.owner_id != owner_id or key.history.is_empty():
				continue
			var holder := key.last_holder()
			if holder == owner_id or container_owners.get(holder, &"") == owner_id:
				continue
			out.append(key)
	return out


## Fra le chiavi mancanti, quelle di cui il proprietario si accorge adesso.
## Se ne accorge quando è a casa (controlla tasche e cassetti); `noticed`
## (uid -> true) evita di accorgersene due volte e si svuota se la chiave torna.
static func newly_noticed(missing: Array[ItemInstance], at_home: bool, noticed: Dictionary) -> Array[ItemInstance]:
	var still_missing := {}
	for key in missing:
		still_missing[key.uid] = true
	for uid: Variant in noticed.keys():
		if not still_missing.has(uid):
			noticed.erase(uid)
	var out: Array[ItemInstance] = []
	if not at_home:
		return out
	for key in missing:
		if not noticed.has(key.uid):
			noticed[key.uid] = true
			out.append(key)
	return out


## Una porta chiusa a chiave ferma il viaggio di chi ci è arrivato davanti solo se è la
## porta dell'edificio dove deve arrivare, o di quello da cui sta uscendo. Una porta
## d'altri incontrata lungo la strada non conta: si tira dritto. `door_building` vuoto
## (un cancello, una porta che non è di nessun edificio) vale come prima: ferma.
static func door_stops_trip(door_building: StringName, target_building: StringName, here_building: StringName) -> bool:
	if door_building == &"":
		return true
	return door_building == target_building or door_building == here_building
