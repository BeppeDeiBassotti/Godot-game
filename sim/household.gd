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

var house_id: StringName       # place_id della casa, es. &"casa_rosa"
var owner_id: StringName
var key_habit: KeyHabit = KeyHabit.OPEN_BY_DAY
## Dove sta la chiave di scorta: &"cassapanca", &"cassetto", &"sotto_zerbino", ...
var spare_key_spot: StringName = &"cassapanca"
## Porzioni di cibo in dispensa (frigo/credenza).
## TODO: quando ci saranno i contenitori veri, diventano oggetti nel contenitore "frigo".
var pantry: int = 4
var pantry_capacity: int = 6
var lights_on: bool = false
var door_locked: bool = false
## Ore di gioco di prudenza rimaste dopo un furto in casa: intanto la porta resta
## sempre chiusa a chiave, qualunque sia l'abitudine (HomeTheft.CAUTION_HOURS).
var cautious_hours_left: float = 0.0


static func create(house: StringName, owner: StringName, habit: KeyHabit, spare_spot: StringName, portions := 4) -> Household:
	var h := Household.new()
	h.house_id = house
	h.owner_id = owner
	h.key_habit = habit
	h.spare_key_spot = spare_spot
	h.pantry = portions
	return h


func take_portion() -> bool:
	if pantry <= 0:
		return false
	pantry -= 1
	return true


func restock(portions: int) -> void:
	pantry = mini(pantry + portions, pantry_capacity)


## 0 = piena, 1 = vuota: input per la voglia di fare la spesa.
func pantry_need() -> float:
	return 1.0 - float(pantry) / float(pantry_capacity)


## Chi può aprire la porta adesso: il padrone (chiave addosso), chiunque se la porta
## non è chiusa a chiave, o chi ha trovato la chiave di scorta.
func can_open(agent_id: StringName, has_spare_key: bool = false) -> bool:
	return not door_locked or agent_id == owner_id or has_spare_key


## Aggiorna luci e serratura in base a dove è il padrone, a cosa fa e all'ora.
## owner_home: il padrone è dentro casa; asleep: sta dormendo.
func update(hour: float, owner_home: bool, asleep: bool) -> void:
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
	if is_cautious():
		door_locked = true


## Dopo un furto: per `hours` ore di gioco la porta resta chiusa a chiave.
func become_cautious(hours: float) -> void:
	cautious_hours_left = maxf(cautious_hours_left, hours)


func is_cautious() -> bool:
	return cautious_hours_left > 0.0


## Il tempo passa (chiamata dal tick della mente del padrone).
func cool_down(delta_hours: float) -> void:
	cautious_hours_left = maxf(0.0, cautious_hours_left - delta_hours)


func to_dict() -> Dictionary:
	return {"house_id": house_id, "owner_id": owner_id, "key_habit": KeyHabit.keys()[key_habit], "spare_key_spot": spare_key_spot,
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
	cautious_hours_left = float(d.get("cautious_hours_left", 0.0))
