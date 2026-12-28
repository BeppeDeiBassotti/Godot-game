class_name Household
extends RefCounted
## Lo stato di una casa: dispensa (il "frigo"), luci, porta e chiavi.
## Vive in sim/ (R1): le scene lo leggono (luce accesa, porta chiusa), la mente lo usa
## (mangiare a casa svuota la dispensa, la spesa la riempie). Riferimenti per id (R7).

## Abitudini con la porta di casa, decise per carattere.
enum KeyHabit {
	OPEN_BY_DAY,     ## porta aperta di giorno, chiusa a chiave la notte (Rosa, Don Livio)
	ALWAYS_LOCKED,   ## sempre chiusa a chiave, anche quando è in casa (Ernesto, Giulia)
	KEY_UNDER_MAT,   ## chiude quando esce, ma la chiave di scorta è sotto lo zerbino (Ottavio)
}

## Le due copie della chiave: una sempre addosso al padrone, l'altra in un posto della casa.
const KEY_ON_OWNER := &"addosso"
## Da quest'ora chi è in casa si chiude dentro a chiave (fino al mattino vale la notte).
const LOCK_IN_FROM := 19.0

var house_id: StringName       # place_id della casa, es. &"casa_rosa"
## Il primo abitante registrato (quello della porta e delle chiavi di partenza).
var owner_id: StringName
## Tutti quelli che ci abitano, owner_id compreso (scheda 14: famiglie). La dispensa,
## le luci e la porta sono di tutti: chi è in casa accende, l'ultimo che dorme chiude.
var members: Array[StringName] = []
var key_habit: KeyHabit = KeyHabit.OPEN_BY_DAY
## Dove sta la chiave di scorta: &"cassapanca", &"cassetto", &"sotto_zerbino", ...
var spare_key_spot: StringName = &"cassapanca"
## Porzioni di cibo in dispensa (frigo/credenza).
## TODO: quando ci saranno i contenitori veri, diventano oggetti nel contenitore "frigo".
var pantry: int = 4
## Capienza a testa: la casa ne tiene `pantry_capacity` per ogni abitante (capacity()).
var pantry_capacity: int = 6
## Porzioni che ogni abitante in più porta in dispensa quando viene a stare qui.
const PORTIONS_PER_MEMBER := 4
## Fuori è buio e qualcuno di casa è dentro sveglio. Le lampade vere sono stanza per stanza
## (RoomLights, WorldState.lights).
var lights_on: bool = false
var door_locked: bool = false
## Ore di gioco di prudenza rimaste dopo un furto in casa: intanto la porta resta
## sempre chiusa a chiave, qualunque sia l'abitudine (HomeTheft.CAUTION_HOURS).
var cautious_hours_left: float = 0.0


static func create(house: StringName, owner: StringName, habit: KeyHabit, spare_spot: StringName, portions := 4) -> Household:
	var h := Household.new()
	h.house_id = house
	h.owner_id = owner
	h.members = [owner] as Array[StringName]
	h.key_habit = habit
	h.spare_key_spot = spare_spot
	h.pantry = portions
	return h


## Qualcun altro viene ad abitare qui (moglie, figlio, marito).
func add_member(id: StringName) -> void:
	if id != &"" and not id in members:
		members.append(id)
		pantry += PORTIONS_PER_MEMBER  # una bocca in più: la dispensa parte più piena


func has_member(id: StringName) -> bool:
	return id != &"" and (id == owner_id or id in members)


## Mette la casa di `mind` in `homes` (place_id -> Household). Se qualcuno ci abita
## già (moglie, figlio), la casa è una sola: la mente va a stare in quella, con la
## dispensa comune (scheda 14, famiglie).
static func join(mind: NpcMind, homes: Dictionary) -> void:
	if mind.household == null:
		return
	var existing: Household = homes.get(mind.household.house_id)
	# se lui c'è già, è la casa della scena di prima (Ricomincia, Carica): si rifà
	if existing != null and existing != mind.household and not existing.has_member(mind.npc_id):
		existing.add_member(mind.npc_id)
		mind.household = existing
	else:
		homes[mind.household.house_id] = mind.household


## La casa in cui abita `id` (null se nessuna): `households` è place_id -> Household.
static func of(id: StringName, households: Dictionary) -> Household:
	if id == &"":
		return null
	for h: Household in households.values():
		if h.has_member(id):
			return h
	return null


## Vero se `a` e `b` sono la stessa persona o abitano sotto lo stesso tetto.
static func same_home(a: StringName, b: StringName, households: Dictionary) -> bool:
	if a == &"" or b == &"":
		return false
	if a == b:
		return true
	var h := of(a, households)
	return h != null and h.has_member(b)


func take_portion() -> bool:
	if pantry <= 0:
		return false
	pantry -= 1
	return true


## `portions` sono quelle per una persona: la spesa si fa per tutti quelli di casa.
func restock(portions: int) -> void:
	pantry = mini(pantry + portions * maxi(members.size(), 1), capacity())


## Quante porzioni ci stanno: `pantry_capacity` a testa.
func capacity() -> int:
	return pantry_capacity * maxi(members.size(), 1)


## 0 = piena, 1 = vuota: input per la voglia di fare la spesa.
func pantry_need() -> float:
	return 1.0 - float(pantry) / float(capacity())


## Chi può aprire la porta adesso: chi ci abita (chiave addosso), chiunque se la porta
## non è chiusa a chiave, o chi ha trovato la chiave di scorta.
func can_open(agent_id: StringName, has_spare_key: bool = false) -> bool:
	return not door_locked or has_member(agent_id) or has_spare_key


## Aggiorna luci e serratura in base a chi è in casa, a cosa fa e all'ora.
## owner_home: qualcuno di casa è dentro; asleep: chi è dentro dorme tutto.
## Con più abitanti li riassume `update_family()`.
## wary: qualcuno di casa, dentro, vuole la porta chiusa a chiave (HomeLock: va a letto,
## ha paura, è solo col buio).
func update(hour: float, owner_home: bool, asleep: bool, wary := false) -> void:
	var dark := hour < 7.0 or hour >= 18.5
	lights_on = owner_home and dark and not asleep
	var night := hour < 6.5 or hour >= 21.5
	match key_habit:
		KeyHabit.OPEN_BY_DAY:
			door_locked = night or asleep
		KeyHabit.ALWAYS_LOCKED:
			door_locked = true
		KeyHabit.KEY_UNDER_MAT:
			door_locked = not owner_home or asleep
	# La sera chi è in casa si chiude dentro a chiave, qualunque sia l'abitudine di
	# giorno (richiesta dell'utente del 10/12/2026); dopo un furto o uno spavento
	# (Terror.terrify -> become_cautious) la porta resta chiusa sempre.
	if (owner_home and (hour >= LOCK_IN_FROM or wary)) or is_cautious():
		door_locked = true


## Come update(), da dove sono tutti quelli di casa: `home` e `asleep` sono
## npc_id -> bool. Le luci restano accese se qualcuno in casa è sveglio; la notte la
## porta la chiude chi va a letto per ultimo (cioè quando dormono tutti quelli dentro).
## `wary` (npc_id -> bool, facoltativo): chi è dentro e vuole chiudere (HomeLock).
## Basta uno che dorme o va a letto perché la porta si chiuda a chiave.
func update_family(hour: float, home: Dictionary, asleep: Dictionary, wary := {}) -> void:
	var anyone_home := false
	var awake_home := false
	var want_lock := false
	for id: StringName in members:
		if home.get(id, false):
			anyone_home = true
			if not asleep.get(id, false):
				awake_home = true
			else:
				want_lock = true
			if wary.get(id, false):
				want_lock = true
	update(hour, anyone_home, anyone_home and not awake_home, want_lock)


## Dopo un furto: per `hours` ore di gioco la porta resta chiusa a chiave.
func become_cautious(hours: float) -> void:
	cautious_hours_left = maxf(cautious_hours_left, hours)


func is_cautious() -> bool:
	return cautious_hours_left > 0.0


## Il tempo passa (chiamata dal tick della mente del padrone).
func cool_down(delta_hours: float) -> void:
	cautious_hours_left = maxf(0.0, cautious_hours_left - delta_hours)


func to_dict() -> Dictionary:
	return {"house_id": house_id, "owner_id": owner_id, "members": members.duplicate(), "key_habit": KeyHabit.keys()[key_habit], "spare_key_spot": spare_key_spot,
		"pantry": pantry, "lights_on": lights_on, "door_locked": door_locked, "cautious_hours_left": cautious_hours_left}


## Rimette lo stato salvato (l'abitudine si legge per nome; vedi to_dict()).
func load_dict(d: Dictionary) -> void:
	var habit: Variant = d.get("key_habit", key_habit)
	if habit is String:
		key_habit = maxi(0, KeyHabit.keys().find(habit)) as KeyHabit
	else:
		key_habit = int(habit) as KeyHabit
	spare_key_spot = StringName(d.get("spare_key_spot", spare_key_spot))
	pantry = int(d.get("pantry", pantry))
	lights_on = bool(d.get("lights_on", lights_on))
	door_locked = bool(d.get("door_locked", door_locked))
	cautious_hours_left = float(d.get("cautious_hours_left", cautious_hours_left))
