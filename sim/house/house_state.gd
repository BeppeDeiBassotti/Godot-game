class_name HouseState
extends RefCounted
## A che punto sono i lavori della casa della zia (scheda 21): per ogni lavoro i
## materiali già portati al cantiere, le ore messe dal giocatore, quelle di chi è venuto
## a dare una mano, e quando è finito. Sta in WorldState.house e si salva nella sezione
## `casa` (autoload/world_save.gd). Solo numeri e id: i modelli dei lavori sono in
## RenovationCatalog, le regole in RenovationRules, che è l'unica porta per cambiarlo.

## id del lavoro -> {item_id (StringName) -> pezzi portati}
var delivered: Dictionary = {}
## id del lavoro -> ore di lavoro del giocatore.
var player_hours: Dictionary = {}
## id del lavoro -> {npc_id (StringName) -> ore che il suo aiuto è valso}
var help_hours: Dictionary = {}
## id del lavoro -> ora di gioco totale in cui è stato finito.
var done_at: Dictionary = {}


func is_done(job_id: StringName) -> bool:
	return done_at.has(job_id)


## Quanti pezzi di `item_id` sono già al cantiere per il lavoro.
func delivered_of(job_id: StringName, item_id: StringName) -> int:
	return int((delivered.get(job_id, {}) as Dictionary).get(item_id, 0))


func player_hours_on(job_id: StringName) -> float:
	return float(player_hours.get(job_id, 0.0))


## Le ore che l'aiuto degli abitanti è valso in tutto su un lavoro.
func help_hours_on(job_id: StringName) -> float:
	var total := 0.0
	for h: float in (help_hours.get(job_id, {}) as Dictionary).values():
		total += h
	return total


## Chi ha dato una mano a un lavoro (id, in ordine alfabetico).
func helpers_of(job_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in (help_hours.get(job_id, {}) as Dictionary):
		out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


## Tutti quelli che hanno dato una mano alla casa, su qualunque lavoro.
func all_helpers() -> Array[StringName]:
	var out: Array[StringName] = []
	for job_id: StringName in help_hours:
		for id in helpers_of(job_id):
			if not out.has(id):
				out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


func to_dict() -> Dictionary:
	return {"delivered": SaveCodec.plain(delivered), "player_hours": SaveCodec.plain(player_hours),
		"help_hours": SaveCodec.plain(help_hours), "done_at": SaveCodec.plain(done_at)}


func load_dict(d: Dictionary) -> void:
	delivered.clear()
	player_hours.clear()
	help_hours.clear()
	done_at.clear()
	var saved: Dictionary = d.get("delivered", {})
	for job: Variant in saved:
		delivered[StringName(job)] = SaveCodec.ints_by_id(saved[job])
	player_hours = SaveCodec.floats_by_id(d.get("player_hours", {}))
	saved = d.get("help_hours", {})
	for job: Variant in saved:
		help_hours[StringName(job)] = SaveCodec.floats_by_id(saved[job])
	done_at = SaveCodec.floats_by_id(d.get("done_at", {}))


static func from_dict(d: Dictionary) -> HouseState:
	var s := HouseState.new()
	s.load_dict(d)
	return s
