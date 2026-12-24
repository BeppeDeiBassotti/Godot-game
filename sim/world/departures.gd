class_name Departures
extends RefCounted
## Chi ha lasciato il paese per sempre (scheda 19): Chiara a Torino, Giulia a Milano.
## Come la morte non si torna indietro, ma senza lutto: il paese ne parla, a chi gli
## voleva bene dispiace, la sua casa resta vuota. Logica pura; il registro sta in
## WorldState.departures e si salva, la porta unica è WorldState.scene_works.depart().

## Il fatto che gira in paese: "Chiara se n'è andata a Torino".
const VERB_LEFT := &"left_village"
const LEFT_WEIGHT := -12.0
## Umore perso da chi resta, per ogni punto di stima verso chi parte.
const SADNESS_PER_REGARD := 0.2
const SADNESS_MAX := 18.0
## Non sparisce davanti agli occhi del giocatore: se è più vicino di così si aspetta.
const UNSEEN_METRES := 35.0
## L'azione dei bambini che senza maestra non si fa più.
const SCHOOL_ACTION := &"scuola"
const TEACHING_ACTION := &"insegnare"

## id -> {where, time}
var gone: Dictionary = {}


func record(id: StringName, where: String, now: float) -> bool:
	if id == &"" or gone.has(id):
		return false
	gone[id] = {"where": where, "time": now}
	return true


func is_gone(id: StringName) -> bool:
	return gone.has(id)


func where_is(id: StringName) -> String:
	return String((gone.get(id, {}) as Dictionary).get("where", ""))


## Chi resta: a chi gli voleva bene dispiace, e i piani che aveva con lui cadono.
static func on_left(minds: Dictionary, gone_id: StringName) -> void:
	for id: StringName in minds:
		if id == gone_id:
			continue
		var mind: NpcMind = minds[id]
		var regard := mind.regard_for(gone_id)
		if regard > 0.0:
			mind.agent.add_mood(-minf(regard * SADNESS_PER_REGARD, SADNESS_MAX))
		Mortality.forget_plans(mind, gone_id)


## Era l'unica a fare scuola: i bambini non hanno più lezione.
static func close_school(minds: Dictionary) -> void:
	for id: StringName in minds:
		for a in (minds[id] as NpcMind).actions:
			if a != null and a.id == TEACHING_ACTION:
				return
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		mind.actions = mind.actions.filter(func(a: NpcAction) -> bool: return a == null or a.id != SCHOOL_ACTION)
		mind.schedule = mind.schedule.filter(func(c: Commitment) -> bool: return c.action_id != SCHOOL_ACTION)
		mind.agenda.entries = mind.agenda.entries.filter(func(e: Dictionary) -> bool:
			return e.get("outcome", "") != "PENDING" or not (e.get("actions", []) as Array).any(func(x: Variant) -> bool: return String(x) == String(SCHOOL_ACTION)))


## Per F3.
func describe() -> String:
	var parts: PackedStringArray = []
	for id: StringName in gone:
		parts.append("%s (%s)" % [id, gone[id]["where"]])
	return ", ".join(parts)


func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in gone:
		out[String(id)] = (gone[id] as Dictionary).duplicate()
	return out


func load_dict(d: Dictionary) -> void:
	gone.clear()
	for id: Variant in d:
		gone[StringName(id)] = {"where": String(d[id].get("where", "")), "time": float(d[id].get("time", 0.0))}
