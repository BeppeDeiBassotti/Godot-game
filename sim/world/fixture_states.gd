class_name FixtureStates
extends RefCounted
## Lo stato vivo delle cose fisse del paese che non sono serrature né contenitori:
## quali porte sono aperte e fino a quando brucia ogni stufa (docs/ARCHITETTURA.md, R1).
## I nodi (world/porta.gd, world/stufa.gd) lo scrivono qui e lo rileggono dopo un
## caricamento; sta in WorldState.fixtures e si salva nella sezione "mobili".
## Logica pura: il tempo è in ore di gioco totali.

## Com'è una porta: chiusa (non c'è nell'elenco), aperta da qualcuno che la lascia
## così, aperta da un abitante di passaggio (si richiude da sola).
enum DoorState { CLOSED, OPEN, OPEN_BY_NPC }

## door_id -> DoorState (solo quelle aperte).
var doors: Dictionary = {}
## id della stufa -> ora di gioco totale in cui si spegne.
var fires: Dictionary = {}
## Un numero per le cose che si consumano o si contano: quanto sono forzate le sbarre
## della finestrella della cella (0..1, 1 = rotte), quante tacche ci sono sul suo muro.
## id -> float; 0 non sta nell'elenco.
var levels: Dictionary = {}


func set_door(id: StringName, state: DoorState) -> void:
	if id == &"":
		return
	if state == DoorState.CLOSED:
		doors.erase(id)
	else:
		doors[id] = state


func door(id: StringName) -> DoorState:
	return doors.get(id, DoorState.CLOSED)


func is_door_open(id: StringName) -> bool:
	return door(id) != DoorState.CLOSED


## La stufa `id` brucia fino a `until` (ore di gioco totali).
func set_fire(id: StringName, until: float) -> void:
	if id != &"":
		fires[id] = until


func fire_until(id: StringName) -> float:
	return float(fires.get(id, -1.0))


func is_lit(id: StringName, now: float) -> bool:
	return now < fire_until(id)


func set_level(id: StringName, value: float) -> void:
	if id == &"":
		return
	if is_zero_approx(value):
		levels.erase(id)
	else:
		levels[id] = value


func level(id: StringName) -> float:
	return float(levels.get(id, 0.0))


## Toglie i fuochi spenti (da chiamare ogni tanto: l'elenco non cresce).
func forget_cold(now: float) -> void:
	for id: StringName in fires.keys():
		if float(fires[id]) <= now:
			fires.erase(id)


func to_dict() -> Dictionary:
	var open := {}
	for id: StringName in doors:
		open[String(id)] = DoorState.keys()[int(doors[id])]
	var burning := {}
	for id: StringName in fires:
		burning[String(id)] = float(fires[id])
	var counted := {}
	for id: StringName in levels:
		counted[String(id)] = float(levels[id])
	return {"doors": open, "fires": burning, "levels": counted}


func load_dict(d: Dictionary) -> void:
	doors.clear()
	fires.clear()
	levels.clear()
	var open: Dictionary = d.get("doors", {})
	for key: Variant in open:
		var at := DoorState.keys().find(String(open[key]))
		if at > 0:
			doors[StringName(key)] = at
	var burning: Dictionary = d.get("fires", {})
	for key: Variant in burning:
		fires[StringName(key)] = float(burning[key])
	var counted: Dictionary = d.get("levels", {})
	for key: Variant in counted:
		levels[StringName(key)] = float(counted[key])
