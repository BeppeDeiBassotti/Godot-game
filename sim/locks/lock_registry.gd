class_name LockRegistry
extends RefCounted
## Stato vivo di tutte le serrature (in WorldState.locks): chiusa o aperta,
## forzata o intatta. Porte e contenitori chiedono qui se si possono aprire.
## Un id mai registrato è una porta senza serratura: risulta sempre aperta.
## Chiudere, aprire, scassinare e forzare passano da qui (R6); le regole
## (attrezzi, probabilità, chiavi mancanti) sono in LockRules.

signal changed(lock_id: StringName)

var _locks: Dictionary = {}  # lock_id -> {definition, locked, broken}


func register(def: LockDefinition) -> void:
	if def == null or def.id == &"":
		return
	_locks[def.id] = {"definition": def, "locked": def.starts_locked, "broken": false}


## Id delle serrature chiuse a chiave adesso (per WorldContext.locked_places).
func locked_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in _locks:
		if _locks[id]["locked"]:
			result.append(id)
	return result


func has_lock(lock_id: StringName) -> bool:
	return _locks.has(lock_id)


func definition(lock_id: StringName) -> LockDefinition:
	return _locks[lock_id]["definition"] if _locks.has(lock_id) else null


func is_locked(lock_id: StringName) -> bool:
	return _locks.has(lock_id) and _locks[lock_id]["locked"]


## Forzata: non si chiude più a chiave (finché qualcuno non la ripara).
func is_broken(lock_id: StringName) -> bool:
	return _locks.has(lock_id) and _locks[lock_id]["broken"]


## Chiude o apre. Restituisce false se non si può (serratura forzata o inesistente).
func set_locked(lock_id: StringName, value: bool) -> bool:
	if not _locks.has(lock_id):
		return not value
	if value and is_broken(lock_id):
		return false
	if _locks[lock_id]["locked"] != value:
		_locks[lock_id]["locked"] = value
		changed.emit(lock_id)
	return true


## Vero se `agent` ha addosso una chiave di questa serratura.
func can_unlock(agent: AgentState, lock_id: StringName) -> bool:
	return agent != null and LockRules.key_in(agent.inventory, lock_id) != null


## La serratura viene rotta: resta aperta per sempre.
func break_lock(lock_id: StringName) -> void:
	if not _locks.has(lock_id):
		return
	_locks[lock_id]["locked"] = false
	_locks[lock_id]["broken"] = true
	changed.emit(lock_id)


## Una serratura forzata viene aggiustata (resta aperta: poi si chiude con set_locked).
func repair(lock_id: StringName) -> void:
	if not is_broken(lock_id):
		return
	_locks[lock_id]["broken"] = false
	changed.emit(lock_id)


## Serrature di cui `owner_id` è il proprietario.
func owned_by(owner_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _locks:
		if (_locks[id]["definition"] as LockDefinition).owner_id == owner_id:
			out.append(id)
	return out


func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in _locks:
		out[id] = {"locked": _locks[id]["locked"], "broken": _locks[id]["broken"]}
	return out


func from_dict(data: Dictionary) -> void:
	for key: Variant in data:
		var id := StringName(key)
		if _locks.has(id):
			_locks[id]["locked"] = bool(data[key].get("locked", false))
			_locks[id]["broken"] = bool(data[key].get("broken", false))
