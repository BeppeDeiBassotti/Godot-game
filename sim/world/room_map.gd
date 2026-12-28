class_name RoomMap
extends RefCounted
## La pianta del paese stanza per stanza: risponde a "in che stanza è questo punto?".
## Le stanze (RoomInfo) arrivano da `data/terreno/stanze.json`, scritto dal generatore
## del paese; la posizione di ogni edificio nel mondo la registra la scena all'avvio,
## come per BuildingZones. Logica pura: niente nodi, niente fisica (un punto dentro una
## scatola). Sta in `WorldState.rooms`. Vedi docs/schede/20_case_e_stanze.md.

## Versione del formato di stanze.json che questo codice sa leggere.
const FORMAT := 1
## Il punto che si prova sta a quest'altezza dai piedi: così un gradino o una soglia
## non cambiano stanza, e chi è al piano di sopra non risulta in quella di sotto.
const CHEST := 0.9
## Due stanze al chiuso dello stesso edificio si possono toccare, non sovrapporre: oltre
## questo volume in comune (m³) check() lo segnala, a meno che una stia dentro l'altra.
const OVERLAP_TOLERANCE := 0.05

## id -> RoomInfo.
var rooms: Dictionary = {}
## edificio -> Array[RoomInfo].
var by_building: Dictionary = {}
## Il file scritto da tools/modelli/genera_paese.py.
const FILE := "res://data/terreno/stanze.json"

## edificio -> Transform3D dal mondo all'edificio. Senza, vale l'identità (prove).
var frames: Dictionary = {}


func is_empty() -> bool:
	return rooms.is_empty()


func add(info: RoomInfo) -> void:
	if info == null or info.id == &"":
		return
	if rooms.has(info.id):
		(by_building[(rooms[info.id] as RoomInfo).building] as Array).erase(rooms[info.id])
	rooms[info.id] = info
	if not by_building.has(info.building):
		by_building[info.building] = []
	(by_building[info.building] as Array).append(info)


## Dove sta l'edificio nel mondo (`to_world` = la sua trasformazione nella scena).
func set_frame(building: StringName, to_world: Transform3D) -> void:
	frames[building] = to_world.affine_inverse()


func room(id: StringName) -> RoomInfo:
	return rooms.get(id)


func rooms_of(building: StringName) -> Array[RoomInfo]:
	var out: Array[RoomInfo] = []
	out.assign(by_building.get(building, []))
	return out


## Le stanze della casa `place_id` (Household.house_id).
func rooms_of_house(place_id: StringName) -> Array[RoomInfo]:
	var out: Array[RoomInfo] = []
	for r: RoomInfo in rooms.values():
		if r.place_id == place_id:
			out.append(r)
	return out


## La stanza in cui sta `pos` (coordinate del mondo, ai piedi del personaggio); null =
## nessuna. Se più scatole lo contengono vince una stanza al chiuso su una all'aperto,
## e tra due dello stesso tipo la più piccola (il bagno dentro la camera).
func room_at(pos: Vector3, lift: float = CHEST) -> RoomInfo:
	var at := pos + Vector3(0.0, lift, 0.0)
	var best: RoomInfo = null
	for building: StringName in by_building:
		var local := at
		if frames.has(building):
			local = (frames[building] as Transform3D) * at
		for r: RoomInfo in by_building[building]:
			if r.has_local_point(local) and _beats(r, best):
				best = r
	return best


static func _beats(r: RoomInfo, best: RoomInfo) -> bool:
	if best == null:
		return true
	if r.outdoor != best.outdoor:
		return not r.outdoor
	return r.volume() < best.volume()


## Il centro di una stanza nel mondo, a terra (per mandarci qualcuno a guardare).
func center_of(id: StringName) -> Vector3:
	var r: RoomInfo = rooms.get(id)
	if r == null:
		return Vector3.ZERO
	var local := Vector3(r.box.get_center().x, r.box.position.y, r.box.get_center().z)
	if frames.has(r.building):
		return (frames[r.building] as Transform3D).affine_inverse() * local
	return local


## Legge il contenuto di stanze.json: {"format": 1, "rooms": [ {…RoomInfo.to_dict()} ]}.
## Restituisce quante stanze ha letto.
func load_data(d: Dictionary) -> int:
	rooms.clear()
	by_building.clear()
	if int(d.get("format", FORMAT)) > FORMAT:
		return 0
	for entry: Variant in d.get("rooms", []):
		if entry is Dictionary:
			add(RoomInfo.from_dict(entry))
	return rooms.size()


## Legge il file scritto dal generatore; 0 se manca o non si legge.
func load_file(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var d: Variant = JSON.parse_string(f.get_as_text())
	return load_data(d) if d is Dictionary else 0


func to_data() -> Dictionary:
	var list: Array = []
	for r: RoomInfo in rooms.values():
		list.append(r.to_dict())
	return {"format": FORMAT, "rooms": list}


## I difetti dei dati, uno per riga (vuoto = tutto a posto): lo usa il test che legge
## stanze.json, così un errore del generatore si vede prima di giocare.
func check() -> PackedStringArray:
	var out := PackedStringArray()
	for r: RoomInfo in rooms.values():
		if r.box.size.x <= 0.0 or r.box.size.y <= 0.0 or r.box.size.z <= 0.0:
			out.append("%s: scatola vuota" % r.id)
		if r.building == &"":
			out.append("%s: senza edificio" % r.id)
		if r.access >= RoomInfo.Access.GUESTS and r.owner_id == &"":
			out.append("%s: riservata ma senza padrone" % r.id)
		if r.outdoor != (r.access == RoomInfo.Access.OPEN):
			out.append("%s: solo le zone all'aperto hanno accesso OPEN, e viceversa" % r.id)
	for building: StringName in by_building:
		var list: Array = by_building[building]
		for i in list.size():
			for j in range(i + 1, list.size()):
				var a: RoomInfo = list[i]
				var b: RoomInfo = list[j]
				if a.outdoor or b.outdoor or a.box.encloses(b.box) or b.box.encloses(a.box):
					continue
				var shared := a.box.intersection(b.box)
				if shared.size.x * shared.size.y * shared.size.z > OVERLAP_TOLERANCE:
					out.append("%s e %s si sovrappongono" % [a.id, b.id])
	return out
