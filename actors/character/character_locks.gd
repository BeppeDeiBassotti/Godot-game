class_name CharacterLocks
extends RefCounted
## I gesti di un Character sulle serrature (porte, cantine, bauli): chiave, scasso,
## forzatura, copia dal fabbro. Tolti da character.gd per tenerlo leggibile: il
## corpo li espone con use_lock(), lock_hint(), copy_key(). Le regole stanno in
## sim/locks/ (LockRules, LockRegistry); qui ci sono tempi, suoni e messaggi.

## Secondi per chiudere o aprire a chiave.
const KEY_TIME := 0.8
## Le copie delle chiavi si fanno vicino a un luogo con questo tag.
const LOCKSMITH_TAG := &"fabbro"
const LOCKSMITH_RADIUS := 6.0

var _body: Character


func _init(body: Character) -> void:
	_body = body


## Il gesto giusto sulla serratura di `target` (una porta o un contenitore con
## `lock_id`, o un suo figlio): con la chiave la chiude o la apre; senza chiave,
## se è chiusa, la scassina con un grimaldello in mano o la forza con un
## attrezzo (piccone, accetta, martello...). Vale per giocatore e NPC.
## Restituisce false se non può fare niente (il motivo arriva con lock_message).
func use(target: Node) -> bool:
	var locks := _lock_registry()
	var lock_id := lock_id_of(target)
	if _body.is_busy() or locks == null or lock_id == &"" or not locks.has_lock(lock_id):
		return false
	var def := locks.definition(lock_id)
	var holder := _lock_holder(target)
	if locks.is_broken(lock_id):
		_body.lock_message.emit("La serratura di %s è rotta: non si chiude più." % def.display_name)
		return false
	if locks.can_unlock(_body.agent, lock_id):
		var lock_it := not locks.is_locked(lock_id)
		if lock_it and holder != null and holder.has_method(&"is_open") and holder.call(&"is_open"):
			if holder.has_method(&"close"):
				holder.call(&"close")
		_body.play_sound(&"chiave", holder)
		_body.start_long_action(&"armeggiare", KEY_TIME, _finish_key.bind(lock_id, lock_it))
		return true
	if not locks.is_locked(lock_id):
		_body.lock_message.emit("Non hai la chiave di %s." % def.display_name)
		return false
	var tool := _body.equipped
	if LockRules.pick_skill(tool) > 0.0:
		_body.play_sound(&"scasso", holder)
		_body.start_long_action(&"armeggiare", LockRules.PICK_SECONDS / LockRules.pick_skill(tool), _finish_pick.bind(lock_id, tool, holder))
		return true
	if LockRules.force_power(tool) > 0.0:
		_body.start_long_action(&"forzare", LockRules.FORCE_SECONDS / LockRules.force_power(tool), _finish_force.bind(lock_id, tool, holder))
		return true
	_body.play_sound(&"porta_bloccata", holder)
	var what := def.display_name
	_body.lock_message.emit("%s è chiusa a chiave. Serve la chiave, un grimaldello in mano o un attrezzo per forzarla." % (what.left(1).to_upper() + what.substr(1)))
	return false


## Vero se qui vicino c'è un fabbro (un luogo con tag &"fabbro").
func can_copy_keys_here() -> bool:
	var world := _body.get_node_or_null(^"/root/WorldState")
	return world != null and world.place_with_tag_near(_body.global_position, LOCKSMITH_TAG, LOCKSMITH_RADIUS) != null


## Fa fare dal fabbro una copia di una chiave che ha addosso. La copia è sua.
func copy_key(original: ItemInstance) -> ItemInstance:
	if original == null or not _body.inventory.has(original) or not can_copy_keys_here():
		return null
	var world := _body.get_node_or_null(^"/root/WorldState")
	var copy := LockRules.copy_key(original, world.items, _body.character_id)
	if copy == null or not Inventory.transfer(copy, null, _body.inventory, _body.character_id, _body.game_hour()):
		return null
	_body.lock_message.emit("Il fabbro ti ha fatto una copia: %s." % original.display_name)
	return copy


## Suggerimento a schermo per la serratura di `target` ("" se non ce l'ha).
func hint(target: Node) -> String:
	var locks := _lock_registry()
	var lock_id := lock_id_of(target)
	if locks == null or lock_id == &"" or not locks.has_lock(lock_id):
		return ""
	if locks.is_broken(lock_id):
		return "serratura rotta"
	if locks.can_unlock(_body.agent, lock_id):
		return "F: apri con la chiave" if locks.is_locked(lock_id) else "F: chiudi a chiave"
	if not locks.is_locked(lock_id):
		return ""
	if LockRules.pick_skill(_body.equipped) > 0.0:
		return "chiusa a chiave  ·  F: scassina"
	if LockRules.force_power(_body.equipped) > 0.0:
		return "chiusa a chiave  ·  F: forza (rumoroso)"
	return "chiusa a chiave"


## Il `lock_id` di un nodo o del primo dei suoi genitori che ce l'ha (&"" se nessuno).
static func lock_id_of(target: Node) -> StringName:
	var holder := _lock_holder(target)
	return StringName(holder.get(&"lock_id")) if holder != null else &""


static func _lock_holder(target: Node) -> Node:
	var n := target
	for i in 4:
		if n == null:
			return null
		var v: Variant = n.get(&"lock_id")
		if v != null and StringName(v) != &"":
			return n
		n = n.get_parent()
	return null


func _finish_key(lock_id: StringName, lock_it: bool) -> void:
	var locks := _lock_registry()
	if locks.set_locked(lock_id, lock_it):
		_body.lock_message.emit(("Hai chiuso a chiave %s." if lock_it else "Hai aperto %s.") % locks.definition(lock_id).display_name)


func _finish_pick(lock_id: StringName, tool: ItemInstance, holder: Node) -> void:
	var locks := _lock_registry()
	var world := _body.get_node_or_null(^"/root/WorldState")
	var result := LockRules.try_pick(locks, lock_id, tool, world.rng if world != null else RandomNumberGenerator.new())
	_noise(LockRules.PICK_NOISE_RADIUS, &"scasso", &"picked_lock", lock_id, holder)
	if result["ok"]:
		_body.lock_message.emit("Click. Hai aperto %s." % locks.definition(lock_id).display_name)
	elif result["tool_broken"]:
		Inventory.consume(tool, _body.inventory, _body.character_id, _body.game_hour())
		_body.lock_message.emit("Il %s si è spezzato." % tool.display_name.to_lower())
	else:
		_body.lock_message.emit("Niente da fare, la serratura resiste. Riprova.")


func _finish_force(lock_id: StringName, tool: ItemInstance, holder: Node) -> void:
	var locks := _lock_registry()
	if LockRules.force(locks, lock_id, tool):
		# TODO(milestone 4): un suono dedicato allo scasso con un attrezzo.
		_body.play_sound(&"scasso", holder)
		_body.play_sound(&"porta_apri", holder)
		_noise(LockRules.FORCE_NOISE_RADIUS, &"forzare", &"forced_lock", lock_id, holder)
		_body.lock_message.emit("Hai sfondato %s. Il rumore si è sentito lontano." % locks.definition(lock_id).display_name)


## Un rumore sentito dagli NPC vicini: chi lo sente non sa chi è stato.
## TODO(milestone 3): con la percezione, chi vede la scena saprà chi è stato.
func _noise(radius: float, kind: StringName, verb: StringName, lock_id: StringName, holder: Node) -> void:
	var world := _body.get_node_or_null(^"/root/WorldState")
	var bus := _body.get_node_or_null(^"/root/RumorBus")
	if world == null or bus == null:
		return
	var pos: Vector3 = (holder as Node3D).global_position if holder is Node3D else _body.global_position
	var place: StringName = world.locks.definition(lock_id).place_id
	var fact: Memory = bus.make_fact(LockRules.SOMEONE, verb, lock_id, place, -40.0 if verb == &"forced_lock" else -15.0)
	world.make_noise(pos, radius, kind, fact)


func _lock_registry() -> LockRegistry:
	var world := _body.get_node_or_null(^"/root/WorldState")
	return world.locks if world != null else null
