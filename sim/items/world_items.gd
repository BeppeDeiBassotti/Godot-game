class_name WorldItems
extends RefCounted
## Gli oggetti per terra, visti dalla simulazione: dove sono, da quando, chi li ha messi
## lì, e qual è il loro posto. Chiude il debito S-a di docs/ARCHITETTURA.md: prima
## esistevano solo come nodi Pickup, e una mente non poteva sapere che la sua accetta è
## sparita dal ceppo o che in piazza c'è un fucile. Starà in `WorldState.world_items`; il
## nodo Pickup scrive qui quando si posa, si ferma o viene raccolto (R6).
## Gli oggetti si indicano per uid (ItemRegistry, R7); il tempo è in ore di gioco.
## Vedi docs/schede/20_case_e_stanze.md.

## Un oggetto è "al suo posto" entro questi metri dal punto dove sta di solito.
const HOME_TOLERANCE := 0.8

## uid -> {"pos": Vector3, "place": StringName, "room": StringName, "since": float, "by": StringName}
var entries: Dictionary = {}
## uid -> {"pos": Vector3, "room": StringName, "owner": StringName}: dove sta di solito
## una cosa che ha un posto (l'accetta sul ceppo, la sedia al tavolo).
var homes: Dictionary = {}


func is_empty() -> bool:
	return entries.is_empty()


## L'oggetto `uid` adesso è per terra in `pos`. `by` = chi ce l'ha messo (&"" = c'era
## già, o è caduto da solo); `place` e `room` li ricava chi chiama dalla posizione (R9).
func put(uid: int, pos: Vector3, now: float, by: StringName = &"", place: StringName = &"", room: StringName = &"") -> void:
	if uid <= 0:
		return
	entries[uid] = {"pos": pos, "place": place, "room": room, "since": now, "by": by}


## L'oggetto si è spostato senza cambiare mano (rotolato, spinto): tiene chi e quando.
func move(uid: int, pos: Vector3, place: StringName = &"", room: StringName = &"") -> void:
	if not entries.has(uid):
		return
	var e: Dictionary = entries[uid]
	e["pos"] = pos
	e["place"] = place
	e["room"] = room


## Qualcuno l'ha raccolto (o è stato distrutto): non è più per terra. Il suo posto resta.
func take(uid: int) -> void:
	entries.erase(uid)


func has(uid: int) -> bool:
	return entries.has(uid)


## Dov'è (Vector3.INF = non è per terra).
func position_of(uid: int) -> Vector3:
	return (entries[uid] as Dictionary)["pos"] if entries.has(uid) else Vector3.INF


func room_of(uid: int) -> StringName:
	return (entries[uid] as Dictionary)["room"] if entries.has(uid) else &""


func place_of(uid: int) -> StringName:
	return (entries[uid] as Dictionary)["place"] if entries.has(uid) else &""


## Chi l'ha lasciato lì, e da quante ore.
func dropped_by(uid: int) -> StringName:
	return (entries[uid] as Dictionary)["by"] if entries.has(uid) else &""


func hours_there(uid: int, now: float) -> float:
	return now - float((entries[uid] as Dictionary)["since"]) if entries.has(uid) else 0.0


## Gli oggetti per terra entro `radius` metri da `pos`, dal più vicino.
func near(pos: Vector3, radius: float) -> Array[int]:
	var found: Array = []
	for uid: int in entries:
		var d := ((entries[uid] as Dictionary)["pos"] as Vector3).distance_to(pos)
		if d <= radius:
			found.append([d, uid])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array[int] = []
	for f: Array in found:
		out.append(f[1])
	return out


func in_room(room: StringName) -> Array[int]:
	return _where("room", room)


func in_place(place: StringName) -> Array[int]:
	return _where("place", place)


func _where(key: String, value: StringName) -> Array[int]:
	var out: Array[int] = []
	if value == &"":
		return out
	for uid: int in entries:
		if (entries[uid] as Dictionary)[key] == value:
			out.append(uid)
	out.sort()
	return out


## Il posto di una cosa: dove sta di solito, in che stanza, di chi è.
func set_home(uid: int, pos: Vector3, room: StringName = &"", owner: StringName = &"") -> void:
	if uid > 0:
		homes[uid] = {"pos": pos, "room": room, "owner": owner}


func has_home(uid: int) -> bool:
	return homes.has(uid)


func home_of(uid: int) -> Vector3:
	return (homes[uid] as Dictionary)["pos"] if homes.has(uid) else Vector3.INF


## È al suo posto? Chi non ha un posto lo è sempre; chi ce l'ha, solo se è per terra lì vicino.
func is_home(uid: int) -> bool:
	if not homes.has(uid):
		return true
	return entries.has(uid) and position_of(uid).distance_to(home_of(uid)) <= HOME_TOLERANCE


## Le cose di `owner` che non sono al loro posto: sparite (non sono per terra da nessuna
## parte: qualcuno le ha addosso) o spostate. È quello che il padrone nota passando
## davanti al posto vuoto. Con `room` si guarda solo quella stanza.
func out_of_place(owner: StringName, room: StringName = &"") -> Array[int]:
	var out: Array[int] = []
	for uid: int in homes:
		var h: Dictionary = homes[uid]
		if h["owner"] != owner or (room != &"" and h["room"] != room):
			continue
		if not is_home(uid):
			out.append(uid)
	out.sort()
	return out


## È sparita del tutto (non è per terra da nessuna parte), o solo spostata?
func is_gone(uid: int) -> bool:
	return homes.has(uid) and not entries.has(uid)


func to_dict() -> Dictionary:
	var rows := {}
	for uid: int in entries:
		var e: Dictionary = entries[uid]
		var p: Vector3 = e["pos"]
		rows[str(uid)] = {"pos": [p.x, p.y, p.z], "place": String(e["place"]), "room": String(e["room"]), "since": float(e["since"]), "by": String(e["by"])}
	var spots := {}
	for uid: int in homes:
		var h: Dictionary = homes[uid]
		var hp: Vector3 = h["pos"]
		spots[str(uid)] = {"pos": [hp.x, hp.y, hp.z], "room": String(h["room"]), "owner": String(h["owner"])}
	return {"items": rows, "homes": spots}


func load_dict(d: Dictionary) -> void:
	entries.clear()
	homes.clear()
	var rows := SaveCodec.by_uid(d.get("items", {}))
	for uid: int in rows:
		var e: Dictionary = rows[uid]
		entries[uid] = {"pos": SaveCodec.vec3(e.get("pos", null)), "place": StringName(e.get("place", "")), "room": StringName(e.get("room", "")),
			"since": float(e.get("since", 0.0)), "by": StringName(e.get("by", ""))}
	var spots := SaveCodec.by_uid(d.get("homes", {}))
	for uid: int in spots:
		var h: Dictionary = spots[uid]
		homes[uid] = {"pos": SaveCodec.vec3(h.get("pos", null)), "room": StringName(h.get("room", "")), "owner": StringName(h.get("owner", ""))}
