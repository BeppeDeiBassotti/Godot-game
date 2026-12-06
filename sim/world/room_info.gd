class_name RoomInfo
extends RefCounted
## Una stanza di un edificio, o un pezzo di proprietà all'aperto (cortile, orto), vista
## dalla simulazione: di chi è, che cos'è e quanto è riservata. È un dato fisso, scritto
## dal generatore del paese in `data/terreno/stanze.json` e letto da RoomMap: non cambia
## giocando e non si salva. La scatola è nelle coordinate dell'edificio, così la stanza
## segue la casa se la si sposta (R12, R13). Vedi docs/schede/20_case_e_stanze.md.

## Quanto è riservata una stanza, dal meno al più.
enum Access {
	OPEN,       ## all'aperto: cortile, orto, legnaia. Non è "casa": ci si passa
	PUBLIC,     ## bottega, ufficio, chiesa, sala dell'osteria: in orario è di tutti
	GUESTS,     ## ingresso, cucina, tinello: ci stai se ti hanno fatto entrare
	PRIVATE,    ## camera, bagno, retrobottega: solo chi è di casa o molto fidato
	FORBIDDEN,  ## la cantina di Ernesto: nessuno, nemmeno i suoi
}

## Come si chiama a schermo ogni livello (F3).
const ACCESS_NAMES := {
	Access.OPEN: "all'aperto",
	Access.PUBLIC: "pubblica",
	Access.GUESTS: "per gli ospiti",
	Access.PRIVATE: "privata",
	Access.FORBIDDEN: "proibita",
}

var id: StringName
## L'edificio (id di BuildingZones) di cui fa parte.
var building: StringName
## Il luogo-casa a cui appartiene (Household.house_id, es. &"casa_ernesto"; &"" = nessuna).
var place_id: StringName = &""
## Di chi è (&"" = di nessuno: la chiesa, la piazza coperta).
var owner_id: StringName = &""
## Che stanza è: &"ingresso", &"cucina", &"tinello", &"camera", &"bagno", &"cantina",
## &"bottega", &"retro", &"ufficio", &"stalla", &"cortile", &"orto", &"latrina"...
var kind: StringName = &""
## Il nome a schermo ("camera di Michele"); vuoto = si usa `kind`.
var label := ""
var access: Access = Access.GUESTS
## Piano: 0 terra, 1 primo piano, -1 cantina.
var storey: int = 0
## All'aperto (cortile, orto): non conta mai come "essere in casa".
var outdoor := false
## La scatola, in coordinate dell'edificio.
var box := AABB()
## Chi ci può stare oltre al padrone, qualunque sia il livello: di chi è la camera, chi
## ha il permesso per la stanza proibita. Per le stanze FORBIDDEN chi è di casa NON basta.
var keepers: Array[StringName] = []
## Orario in cui una stanza PUBLIC è aperta (0..24; se close < open scavalca la mezzanotte).
var open_hour: float = 0.0
var close_hour: float = 24.0


static func create(room_id: StringName, room_building: StringName, room_kind: StringName, room_access: Access, room_box: AABB, owner: StringName = &"", house: StringName = &"") -> RoomInfo:
	var r := RoomInfo.new()
	r.id = room_id
	r.building = room_building
	r.kind = room_kind
	r.access = room_access
	r.box = room_box
	r.owner_id = owner
	r.place_id = house
	r.outdoor = room_access == Access.OPEN
	return r


## Il nome da mostrare.
func title() -> String:
	return label if label != "" else String(kind)


## Aperta al pubblico a quest'ora? (solo l'orario: se in bottega c'è qualcuno lo sa ShopRules)
func is_open(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	if open_hour <= close_hour:
		return h >= open_hour and h < close_hour
	return h >= open_hour or h < close_hour


func volume() -> float:
	return box.size.x * box.size.y * box.size.z


## Il punto `local` (coordinate dell'edificio) è dentro la stanza?
func has_local_point(local: Vector3) -> bool:
	return box.has_point(local)


## Il formato di `stanze.json`: la scatola come i due angoli [x0, y0, z0, x1, y1, z1],
## il livello di accesso per nome.
func to_dict() -> Dictionary:
	var e := box.end
	return {
		"id": String(id), "building": String(building), "place": String(place_id), "owner": String(owner_id),
		"kind": String(kind), "label": label, "access": Access.keys()[access], "storey": storey, "outdoor": outdoor,
		"box": [box.position.x, box.position.y, box.position.z, e.x, e.y, e.z],
		"keepers": keepers.map(func(k: StringName) -> String: return String(k)),
		"open": open_hour, "close": close_hour,
	}


static func from_dict(d: Dictionary) -> RoomInfo:
	var r := RoomInfo.new()
	r.id = StringName(d.get("id", ""))
	r.building = StringName(d.get("building", ""))
	r.place_id = StringName(d.get("place", ""))
	r.owner_id = StringName(d.get("owner", ""))
	r.kind = StringName(d.get("kind", ""))
	r.label = String(d.get("label", ""))
	r.access = maxi(Access.keys().find(String(d.get("access", "GUESTS"))), 0) as Access
	r.storey = int(d.get("storey", 0))
	r.outdoor = bool(d.get("outdoor", r.access == Access.OPEN))
	var b: Array = d.get("box", [])
	if b.size() == 6:
		var lo := Vector3(minf(float(b[0]), float(b[3])), minf(float(b[1]), float(b[4])), minf(float(b[2]), float(b[5])))
		var hi := Vector3(maxf(float(b[0]), float(b[3])), maxf(float(b[1]), float(b[4])), maxf(float(b[2]), float(b[5])))
		r.box = AABB(lo, hi - lo)
	for k: Variant in d.get("keepers", []):
		r.keepers.append(StringName(k))
	r.open_hour = float(d.get("open", 0.0))
	r.close_hour = float(d.get("close", 24.0))
	return r
