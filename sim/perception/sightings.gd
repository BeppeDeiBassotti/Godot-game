class_name Sightings
extends RefCounted
## Chi ha visto il giocatore, dove e quando (in `LawBook.trail`): serve all'appuntato per
## controllare un alibi o un testimone (Defense). Per ogni abitante gli ultimi tratti
## {place, from, to}: "Rosa l'ha visto all'osteria dalle 10,2 alle 10,6".

## Due avvistamenti nello stesso posto entro tante ore sono lo stesso tratto.
const JOIN_HOURS := 0.3
## Tratti tenuti per abitante (i più vecchi si perdono).
const MAX_SPANS := 16
## Oltre tante ore un tratto non serve più a nessuno.
const KEEP_HOURS := 72.0

## npc_id -> Array[Dictionary] {place: StringName, from: float, to: float}, dal più vecchio.
var spans: Dictionary = {}


## `npc_id` vede il giocatore in `place` adesso.
func note(npc_id: StringName, place: StringName, now: float) -> void:
	if npc_id == &"" or place == &"":
		return
	var list: Array = spans.get(npc_id, [])
	if not list.is_empty():
		var last: Dictionary = list[-1]
		if last["place"] == place and now - float(last["to"]) <= JOIN_HOURS:
			last["to"] = now
			return
	list.append({"place": place, "from": now, "to": now})
	while list.size() > MAX_SPANS or (list.size() > 1 and now - float((list[0] as Dictionary)["to"]) > KEEP_HOURS):
		list.pop_front()
	spans[npc_id] = list


## Chi ha visto il giocatore in `place` attorno all'ora `hour` (± `window`).
func seen_at(place: StringName, hour: float, window: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for npc_id: StringName in spans:
		for span: Dictionary in spans[npc_id]:
			if span["place"] == place and float(span["from"]) <= hour + window and float(span["to"]) >= hour - window:
				out.append(npc_id)
				break
	return out


## Dove `npc_id` ha visto il giocatore attorno all'ora `hour`, o &"" se non l'ha visto.
func seen_by(npc_id: StringName, hour: float, window: float) -> StringName:
	for span: Dictionary in spans.get(npc_id, []):
		if float(span["from"]) <= hour + window and float(span["to"]) >= hour - window:
			return span["place"]
	return &""


## I posti dove qualcuno ha visto il giocatore attorno all'ora `hour`.
func places_around(hour: float, window: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for npc_id: StringName in spans:
		for span: Dictionary in spans[npc_id]:
			if float(span["from"]) <= hour + window and float(span["to"]) >= hour - window and not out.has(span["place"]):
				out.append(span["place"])
	return out


func to_dict() -> Dictionary:
	var out := {}
	for npc_id: StringName in spans:
		var list: Array = []
		for span: Dictionary in spans[npc_id]:
			list.append({"place": String(span["place"]), "from": span["from"], "to": span["to"]})
		out[String(npc_id)] = list
	return out


func load_dict(d: Dictionary) -> void:
	spans.clear()
	for key: String in d:
		var list: Array = []
		for raw: Dictionary in d[key]:
			list.append({"place": StringName(String(raw.get("place", ""))), "from": float(raw.get("from", 0.0)), "to": float(raw.get("to", 0.0))})
		spans[StringName(key)] = list
