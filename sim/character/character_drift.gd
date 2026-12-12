class_name CharacterDrift
extends RefCounted
## Il carattere cambia piano: una volta al giorno guarda cosa gli è successo nelle
## ultime 24 ore (i ricordi di cose fatte A LUI, viste coi suoi occhi) e sposta di
## poco gli assi della sua Personality viva. Chi viene tradito si fida meno, chi
## riceve gentilezze si apre, chi viene trattato male diventa più irascibile, chi
## passa giorni scontento si chiude. Non torna indietro da solo: è un cambiamento
## vero, ma lento e con un tetto (MAX_DRIFT dal carattere di partenza).
## Stato salvabile (to_dict / from_dict); le regole sono qui, l'NpcMind la chiama
## a ogni tick e lei lavora solo al cambio di giorno.

## Quanto può spostarsi al massimo un asse dal carattere di partenza.
const MAX_DRIFT := 15.0
## Quanto può spostarsi al massimo un asse in un giorno.
const MAX_PER_DAY := 1.0
## Quante righe di storia tiene (per F3).
const LOG_SIZE := 5
## Cose fatte a lui che tolgono fiducia...
const BETRAYALS: Array[StringName] = [&"lied_about", &"broke_promise", &"stole_from", &"stood_up", &"badmouthed", &"suspected", &"missing_item"]
const BETRAYAL_TRUST := -0.6
## ...che aprono (più fiducia, più voglia di gente)...
const KINDNESS: Array[StringName] = [&"helped", &"comforted", &"visited", &"thanked", &"made_peace", &"kept_company", &"gave", &"treated", &"calmed"]
const KINDNESS_TRUST := 0.3
const KINDNESS_SOCIABILITY := 0.25
## ...che fanno saltare i nervi.
const AFFRONTS: Array[StringName] = [&"insulted", &"told_off", &"made_a_scene"]
const AFFRONT_IMPULSIVITY := 0.3
## Umore medio della giornata sotto cui si chiude un po', sopra cui si apre.
const GLOOMY := 30.0
const GLOOMY_SOCIABILITY := -0.4
const CHEERFUL := 75.0
const CHEERFUL_SOCIABILITY := 0.15

## Gli assi da cui è partito (asse -> valore).
var base: Dictionary = {}
## Ultimo giorno già guardato (-1 = mai) e fino a che ora di gioco ha letto i ricordi.
var day := -1
var read_until := 0.0
## Somma dell'umore e numero di campioni del giorno in corso.
var mood_sum := 0.0
var mood_samples := 0
## Le ultime righe di storia: "g3: fiducia -1.2 (tradimenti)".
var history: Array[String] = []


static func create(p: Personality) -> CharacterDrift:
	var d := CharacterDrift.new()
	if p != null:
		for a in Personality.AXES:
			d.base[a] = p.get_axis(a)
	return d


## A ogni tick: tiene il conto dell'umore; al cambio di giorno applica la giornata.
func update(mind: NpcMind, ctx: WorldContext) -> void:
	if mind.personality == null:
		return
	if base.is_empty():
		for a in Personality.AXES:
			base[a] = mind.personality.get_axis(a)
	var now := ctx.total_hours()
	if day < 0:
		day = ctx.day
		read_until = now
	if ctx.day != day:
		apply_day(mind, now)
		day = ctx.day
	mood_sum += mind.satisfaction
	mood_samples += 1


## Applica i fatti successi da read_until a `now`: restituisce gli spostamenti (asse -> delta).
func apply_day(mind: NpcMind, now: float) -> Dictionary:
	var deltas := {}
	var why := {}
	for m in mind.memory.memories:
		if m.game_time <= read_until or m.game_time > now:
			continue
		if m.object != mind.npc_id or m.subject == mind.npc_id or m.source != Memory.Source.SEEN:
			continue
		if BETRAYALS.has(m.verb):
			_add(deltas, why, &"trust", BETRAYAL_TRUST, "tradimenti")
		elif KINDNESS.has(m.verb):
			_add(deltas, why, &"trust", KINDNESS_TRUST, "gentilezze")
			_add(deltas, why, &"sociability", KINDNESS_SOCIABILITY, "gentilezze")
		elif AFFRONTS.has(m.verb):
			_add(deltas, why, &"impulsivity", AFFRONT_IMPULSIVITY, "affronti")
	if mood_samples > 0:
		var mood := mood_sum / mood_samples
		if mood < GLOOMY:
			_add(deltas, why, &"sociability", GLOOMY_SOCIABILITY, "giornate nere")
		elif mood > CHEERFUL:
			_add(deltas, why, &"sociability", CHEERFUL_SOCIABILITY, "buonumore")
	read_until = now
	mood_sum = 0.0
	mood_samples = 0
	var applied := {}
	for axis: StringName in deltas:
		var d := clampf(float(deltas[axis]), -MAX_PER_DAY, MAX_PER_DAY)
		var from := mind.personality.get_axis(axis)
		var start := float(base.get(axis, from))
		var to := clampf(from + d, start - MAX_DRIFT, start + MAX_DRIFT)
		mind.personality.set_axis(axis, to)
		var shift := mind.personality.get_axis(axis) - from
		if absf(shift) >= 0.01:
			applied[axis] = shift
			history.append("g%d: %s %+.1f (%s)" % [day, AXIS_NAMES.get(axis, String(axis)), shift, why[axis]])
	while history.size() > LOG_SIZE:
		history.pop_front()
	return applied


## Di quanto si è spostato un asse dal carattere di partenza.
func moved(p: Personality, axis: StringName) -> float:
	return p.get_axis(axis) - float(base.get(axis, p.get_axis(axis))) if p != null else 0.0


## Per F3: "fiducia 30 (era 35)" per gli assi che si sono spostati di almeno un punto.
func describe(p: Personality) -> String:
	var parts: PackedStringArray = []
	for a in Personality.AXES:
		var mv := moved(p, a)
		if absf(mv) >= 1.0:
			parts.append("%s %d (era %d)" % [AXIS_NAMES[a], roundi(p.get_axis(a)), roundi(float(base[a]))])
	return ", ".join(parts)


const AXIS_NAMES := {
	&"sociability": "socievolezza", &"trust": "fiducia", &"curiosity": "curiosità",
	&"impulsivity": "impulsività", &"morality": "moralità", &"courage": "coraggio",
}


static func _add(deltas: Dictionary, why: Dictionary, axis: StringName, amount: float, reason: String) -> void:
	deltas[axis] = float(deltas.get(axis, 0.0)) + amount
	if not why.has(axis):
		why[axis] = reason
	elif not String(why[axis]).contains(reason):
		why[axis] = "%s, %s" % [why[axis], reason]


func to_dict() -> Dictionary:
	var b := {}
	for k: Variant in base:
		b[String(k)] = float(base[k])
	return {"base": b, "day": day, "read_until": read_until, "mood_sum": mood_sum, "mood_samples": mood_samples, "history": history.duplicate()}


static func from_dict(d: Dictionary) -> CharacterDrift:
	var c := CharacterDrift.new()
	var b: Dictionary = d.get("base", {})
	for k: Variant in b:
		c.base[StringName(k)] = float(b[k])
	c.day = int(d.get("day", -1))
	c.read_until = float(d.get("read_until", 0.0))
	c.mood_sum = float(d.get("mood_sum", 0.0))
	c.mood_samples = int(d.get("mood_samples", 0))
	for line: Variant in d.get("history", []):
		c.history.append(String(line))
	return c
