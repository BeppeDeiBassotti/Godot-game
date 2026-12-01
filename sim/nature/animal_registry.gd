class_name AnimalRegistry
extends RefCounted
## Gli animali che hanno un nome e un padrone (Ginevra, la capra di Ottavio): dove
## stanno di casa e se in questo momento mancano. È lo stato che conta per la
## simulazione e per il salvataggio; il corpo (actors/animal/animal.gd con `animal_id`)
## lo legge e si nasconde o ricompare, non decide niente. Sta in WorldState.animals.

## id -> {"owner": String, "home": String, "missing_since": float, "missing_until": float,
##        "dead": bool, "killed_by": String}
var animals: Dictionary = {}


func register(id: StringName, owner_id: StringName, home_place: StringName) -> void:
	if not animals.has(id):
		animals[id] = {"owner": String(owner_id), "home": String(home_place), "missing_since": -1.0, "missing_until": -1.0, "dead": false, "killed_by": ""}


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
func kill(id: StringName, killer_id: StringName = &"") -> void:
	if animals.has(id):
		animals[id]["dead"] = true
		animals[id]["killed_by"] = String(killer_id)
		animals[id]["missing_since"] = -1.0
		animals[id]["missing_until"] = -1.0


func is_dead(id: StringName) -> bool:
	return animals.has(id) and bool(animals[id].get("dead", false))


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
			"dead": bool(a.get("dead", false)), "killed_by": String(a.get("killed_by", ""))}
