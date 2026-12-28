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
## Chi dorme adesso (npc_id -> true): chi dorme non vede e non fa compagnia.
var asleep: Dictionary = {}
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
## Il Lungo e il giocatore (StalkerState): chi gli parla sa se l'ha visto stanotte
## (WorldTalk). Null nei test che non ne hanno bisogno.
var stalker: StalkerState
## Chi è al banco di ogni bottega adesso (ShopRules.keepers_on_duty): place_id ->
## Array[StringName]. Chi paga un bicchiere o la spesa paga uno di loro (Livelihood).
var on_duty: Dictionary = {}
## Il registro dei debiti (chi segna sul quaderno, chi deve a chi) e le menti di tutti
## (id -> NpcMind): chi non ha i soldi chiede a chi incassa se gli fa credito, e quello
## decide con la sua testa (Livelihood, DebtRules). Null / vuoto nei test che non ne
## hanno bisogno: allora nessuno segna niente.
var debts: DebtBook
## I patti sui segreti con il giocatore (SecretTalk: silenzio promesso, ricatto in corso).
## Null nei test che non ne hanno bisogno: allora i patti durano una conversazione.
var secrets: SecretBook
## Le emergenze in corso (scheda 26): chi sa cosa. Null nei test che non le usano.
var alarms: AlarmBook
## Lo stato della legge (LawBook): il colloquio aperto dall'appuntato (LawTalk). Null nei
## test che non lo usano.
var law: LawBook
var minds: Dictionary = {}
## Chi è in cella adesso (id -> true, da LawBook): non va da nessuna parte.
var jailed: Dictionary = {}
## Le ordinanze del sindaco e il registro dei patentini (scheda 17): il sindaco ci scrive
## chi ha fatto il patentino (PermitTalk). Null nei test che non ne hanno bisogno.
var ordinances: OrdinanceBook
## Le missioni del giocatore (QuestLog) e i loro modelli (id -> QuestDefinition): chi le
## dà le propone e le chiude nel dialogo (QuestTalk). Null / vuoto nei test che non ne
## hanno bisogno.
var quests: QuestLog
var quest_defs: Dictionary = {}
## Il registro delle scene scritte a mano (SceneBook): le missioni leggono come sono
## finite (QuestFacts). Null nei test che non ne hanno bisogno.
var scenes: SceneBook
## La casa della zia (scheda 21): a che punto sono i lavori e i loro modelli, per i
## dialoghi (chiedere una mano). Null nei test che non ne hanno bisogno.
var house: HouseState
var house_jobs: RenovationCatalog


## 0 = lunedì ... 6 = domenica (vedi GameTime).
func weekday() -> int:
	return GameTime.weekday_of(day)


## La casa in cui abita `npc_id`, da solo o in famiglia (null se nessuna).
func household_of(npc_id: StringName) -> Household:
	return Household.of(npc_id, households)


## Vero se `place` è di `npc_id` o di qualcuno che abita con lui (casa sua).
func lives_at(npc_id: StringName, place: PlaceInfo) -> bool:
	return place != null and Household.same_home(place.owner_id, npc_id, households)


## Luoghi chiusi a chiave adesso (place_id -> padrone): la porta di casa ha lo
## stesso id del luogo. Solo chi ci abita, che ha la chiave, ci entra.
var locked_places: Dictionary = {}
## La pianta degli edifici (WorldState.buildings): chi è tra i muri e chi all'aperto.
## Null nei test che non la danno: lì ogni posto di casa conta come dentro.
var buildings: BuildingZones


## Vero se `npc_id` non può entrare in `place`: porta chiusa a chiave e non è casa sua.
func is_shut_out(npc_id: StringName, place: StringName) -> bool:
	return locked_places.has(place) and not Household.same_home(locked_places[place], npc_id, households)


## Vero se il padrone, o qualcuno che abita con lui, è in casa: si può bussare.
func owner_at_home(owner_id: StringName) -> bool:
	var h := household_of(owner_id)
	var people: Array[StringName] = [owner_id]
	if h != null:
		people.append_array(h.members)
	for id in people:
		if lives_at(id, places.get(place_of(id))):
			return true
	return false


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
