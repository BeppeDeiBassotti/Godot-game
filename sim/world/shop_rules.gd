class_name ShopRules
extends RefCounted
## Le botteghe (logica pura): l'osteria, il negozio. Una bottega è un luogo con il tag
## &"bottega"; è aperta solo se è l'orario (PlaceInfo.open_hour..close_hour) E dentro
## c'è, sveglio e in piedi, qualcuno che ci lavora (NpcDefinition.workplaces, ruolo
## "lavoro" di RoleRules). Senza di lui è chiusa: la porta si chiude (a chiave, se ha
## una serratura con lo stesso id del luogo), gli abitanti non ci vanno a mangiare né a
## fare la spesa (WorldContext.locked_places), e il giocatore non ci entra.
## Lo stato vivo sta in WorldState.shops e si salva con il mondo (WorldSave); al
## caricamento torna com'era senza toccare le serrature (WorldState.restore_shops). Vedi docs/sistemi/percezione_e_proprieta.md, "Botteghe".

const TAG := &"bottega"


## Vero se il luogo è una bottega.
static func is_shop(place: PlaceInfo) -> bool:
	return place != null and place.has_tag(TAG)


## Chi lavora nella bottega `place_id`, tra le menti date (id -> NpcMind).
static func keepers(place_id: StringName, minds: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in minds:
		if (minds[id] as NpcMind).workplaces.has(place_id):
			out.append(id)
	return out


## Chi di loro è al banco adesso (al lavoro lì, sveglio, in piedi).
static func keepers_on_duty(place_id: StringName, minds: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in keepers(place_id, minds):
		if RoleRules.on_duty(minds[id], place_id):
			out.append(id)
	return out


## Aperta adesso? Orario del luogo e almeno uno al banco. Un luogo che non è una
## bottega segue solo l'orario.
static func is_open(place: PlaceInfo, hour: float, on_duty: Array[StringName]) -> bool:
	if place == null or not place.is_open(hour):
		return false
	return not is_shop(place) or not on_duty.is_empty()


## Lo stato di tutte le botteghe tra `places` (place_id -> PlaceInfo): place_id -> aperta.
static func states(places: Dictionary, hour: float, minds: Dictionary) -> Dictionary:
	var out := {}
	for id: StringName in places:
		var p: PlaceInfo = places[id]
		if is_shop(p):
			out[id] = is_open(p, hour, keepers_on_duty(id, minds))
	return out


## Cosa si legge sulla porta di una bottega chiusa ("Chiuso: Rosa non c'è").
static func closed_text(place: PlaceInfo, hour: float, names: Array[String]) -> String:
	if place != null and not place.is_open(hour):
		return "Chiuso. Apre alle %d." % int(place.open_hour)
	if names.is_empty():
		return "Chiuso. Non c'è nessuno al banco."
	return "Chiuso: %s non c'è." % " e ".join(names)
