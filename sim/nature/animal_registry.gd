class_name AnimalRegistry
extends RefCounted
## Gli animali che hanno un nome e un padrone (Ginevra, la capra di Ottavio): dove
## stanno di casa e se in questo momento mancano. È lo stato che conta per la
## simulazione e per il salvataggio; il corpo (actors/animal/animal.gd con `animal_id`)
## lo legge e si nasconde o ricompare, non decide niente. Sta in WorldState.animals.

## id -> {"owner": String, "home": String, "missing_since": float, "missing_until": float,
##        "dead": bool, "killed_by": String, "owner_knows": bool, "saddled": bool,
##        "hurt_unseen": bool}
var animals: Dictionary = {}


func register(id: StringName, owner_id: StringName, home_place: StringName) -> void:
	if not animals.has(id):
		animals[id] = {"owner": String(owner_id), "home": String(home_place), "missing_since": -1.0, "missing_until": -1.0, "dead": false, "killed_by": "", "owner_knows": false, "saddled": false, "hurt_unseen": false}


func has(id: StringName) -> bool:
	return animals.has(id)


func owner_of(id: StringName) -> StringName:
	return StringName(animals[id]["owner"]) if animals.has(id) else &""


## L'animale sparisce da adesso per `hours` ore (poi torna da solo).
func go_missing(id: StringName, now: float, hours: float) -> void:
	if animals.has(id) and not is_dead(id):
		animals[id]["missing_since"] = now
		animals[id]["missing_until"] = now + hours


func come_back(id: StringName) -> void:
	# un animale morto non torna (il regista non lo resuscita con l'effetto `return`)
	if animals.has(id) and not is_dead(id):
		animals[id]["missing_since"] = -1.0
		animals[id]["missing_until"] = -1.0


func is_missing(id: StringName, now: float) -> bool:
	return animals.has(id) and float(animals[id]["missing_until"]) > now


## L'animale è morto (per sempre): chi l'ha ucciso, se si sa.
func kill(id: StringName, killer_id: StringName = &"", pos: Variant = null) -> void:
	if animals.has(id):
		if pos is Vector3:
			animals[id]["dead_at"] = [(pos as Vector3).x, (pos as Vector3).y, (pos as Vector3).z]
		animals[id]["dead"] = true
		animals[id]["killed_by"] = String(killer_id)
		animals[id]["owner_knows"] = false
		animals[id]["missing_since"] = -1.0
		animals[id]["missing_until"] = -1.0
		animals[id]["hurt_unseen"] = false


## L'hanno ferita e il padrone non c'era: la ferita resta da scoprire (AnimalHarm.notice_hurt).
func wound_unseen(id: StringName) -> void:
	if animals.has(id) and not is_dead(id):
		animals[id]["hurt_unseen"] = true


## Il padrone ha visto la ferita (o ha visto ferirla).
func wound_seen(id: StringName) -> void:
	if animals.has(id):
		animals[id]["hurt_unseen"] = false


## Le bestie vive di `owner_id` con una ferita che lui non ha ancora visto.
func hurt_unknown_to(owner_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in animals:
		var a: Dictionary = animals[id]
		if bool(a.get("hurt_unseen", false)) and not bool(a.get("dead", false)) and StringName(a["owner"]) == owner_id:
			out.append(id)
	return out


## Dove è morta (null se non si sa: salvataggi vecchi).
func dead_at(id: StringName) -> Variant:
	var at: Array = animals[id].get("dead_at", []) if animals.has(id) else []
	if at.size() != 3:
		return null
	return Vector3(float(at[0]), float(at[1]), float(at[2]))


func is_dead(id: StringName) -> bool:
	return animals.has(id) and bool(animals[id].get("dead", false))


## Le bestie morte di `owner_id` di cui lui non sa ancora niente.
func dead_unknown_to(owner_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in animals:
		var a: Dictionary = animals[id]
		if bool(a.get("dead", false)) and not bool(a.get("owner_knows", false)) and StringName(a["owner"]) == owner_id:
			out.append(id)
	return out


## Il padrone l'ha saputo (l'ha visto succedere, o l'ha trovata morta).
func owner_learned(id: StringName) -> void:
	if animals.has(id):
		animals[id]["owner_knows"] = true


## La sella è sul cavallo (RideRules): si mette una volta e resta.
func set_saddled(id: StringName, value: bool) -> void:
	if animals.has(id):
		animals[id]["saddled"] = value


func is_saddled(id: StringName) -> bool:
	return animals.has(id) and bool(animals[id].get("saddled", false))


func home_of(id: StringName) -> StringName:
	return StringName(animals[id]["home"]) if animals.has(id) else &""


func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in animals:
		out[String(id)] = (animals[id] as Dictionary).duplicate()
	return out


func load_dict(d: Dictionary) -> void:
	animals.clear()
	for id: String in d:
		var a: Dictionary = d[id]
		animals[StringName(id)] = {"owner": String(a.get("owner", "")), "home": String(a.get("home", "")),
			"missing_since": float(a.get("missing_since", -1.0)), "missing_until": float(a.get("missing_until", -1.0)),
			"dead": bool(a.get("dead", false)), "killed_by": String(a.get("killed_by", "")),
			"owner_knows": bool(a.get("owner_knows", false)),
			"saddled": bool(a.get("saddled", false)),
			"hurt_unseen": bool(a.get("hurt_unseen", false))}
		if a.get("dead_at", []) is Array and (a.get("dead_at", []) as Array).size() == 3:
			animals[StringName(id)]["dead_at"] = (a["dead_at"] as Array).duplicate()
