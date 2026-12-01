class_name WorldContext
extends RefCounted
## Fotografia del mondo passata alla mente di un NPC a ogni tick cognitivo.
## La costruisce WorldState.make_context(); nei test si costruisce a mano.

var day: int = 1
var hour: float = 8.0            # 0..24, con frazioni
## npc_id -> luogo in cui si trova ora (&"" se in cammino).
var npc_places: Dictionary = {}
## npc_id -> posizione nel mondo (serve a scegliere il luogo più vicino).
var npc_positions: Dictionary = {}
## place_id -> PlaceInfo
var places: Dictionary = {}
var rng := RandomNumberGenerator.new()
## place_id della casa -> Household (dispensa, luci, porta).
var households: Dictionary = {}
## Il registro degli oggetti del mondo, per chi ne crea (il passo di un obiettivo che
## dà la legna). Null nei test che non ne hanno bisogno: allora non nasce niente.
var items: ItemRegistry
## Gli animali con un nome e un padrone (null nei test che non ne hanno bisogno).
var animals: AnimalRegistry
## L'umore che ognuno ha in faccia (npc_id -> soddisfazione 0..100): chi è nello
## stesso luogo lo vede. Vuoto nei test che non ne hanno bisogno.
var moods: Dictionary = {}
## Il luogo in cui si trova il giocatore (&"" = da nessuna parte / non si sa). Non sta
## in npc_places: gli NPC non lo contano come compagnia per chiacchierare da soli.
var player_place: StringName = &""
## id dell'abitante -> età (per Bonds: l'intesa tra due persone).
var ages: Dictionary = {}
## Il giocatore (inventario, cosa ha in mano e alla cintura): chi gli parla vede se è
## armato (ArmedRules). Null nei test che non ne hanno bisogno.
var player: AgentState
## id -> AgentState di tutti (soldi e tasche): chi paga un bicchiere li dà a Rosa
## (Livelihood). Vuoto nei test che non ne hanno bisogno: i soldi escono dal paese.
var agents: Dictionary = {}


## 0 = lunedì ... 6 = domenica (vedi GameTime).
func weekday() -> int:
	return GameTime.weekday_of(day)


func household_of(npc_id: StringName) -> Household:
	for h: Household in households.values():
		if h.owner_id == npc_id:
			return h
	return null


## Luoghi chiusi a chiave adesso (place_id -> padrone): la porta di casa ha lo
## stesso id del luogo. Solo il padrone, che ha la chiave, ci entra.
var locked_places: Dictionary = {}


## Vero se `npc_id` non può entrare in `place`: porta chiusa a chiave e non è casa sua.
func is_shut_out(npc_id: StringName, place: StringName) -> bool:
	return locked_places.has(place) and locked_places[place] != npc_id


## Vero se il padrone è in uno dei suoi luoghi (casa, letto): si può bussare.
func owner_at_home(owner_id: StringName) -> bool:
	var p: PlaceInfo = places.get(place_of(owner_id))
	return p != null and p.owner_id == owner_id


## Ore di gioco totali dall'inizio (come GameTime.total_hours).
func total_hours() -> float:
	return (day - 1) * 24.0 + hour


func place_of(npc_id: StringName) -> StringName:
	return npc_places.get(npc_id, &"")


func is_at(npc_id: StringName, place: StringName) -> bool:
	return place == &"" or place_of(npc_id) == place


## Luoghi aperti adesso che hanno il tag richiesto (es. &"acqua").
func open_places_with_tag(tag: StringName) -> Array[PlaceInfo]:
	var result: Array[PlaceInfo] = []
	for p: PlaceInfo in places.values():
		if p.has_tag(tag) and p.is_open(hour):
			result.append(p)
	return result


## Altri NPC nello stesso luogo di `npc_id`.
func others_at_same_place(npc_id: StringName) -> Array[StringName]:
	var here := place_of(npc_id)
	var result: Array[StringName] = []
	if here == &"":
		return result
	for other: StringName in npc_places:
		if other != npc_id and npc_places[other] == here:
			result.append(other)
	return result


## Chi c'è in `place`, giocatore compreso, tranne `except`.
func people_at(place: StringName, except: StringName = &"") -> Array[StringName]:
	var result: Array[StringName] = []
	if place == &"":
		return result
	for other: StringName in npc_places:
		if other != except and npc_places[other] == place:
			result.append(other)
	if player_place == place and except != AgentState.PLAYER_ID:
		result.append(AgentState.PLAYER_ID)
	return result
