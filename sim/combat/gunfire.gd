class_name Gunfire
extends RefCounted
## Spari ed esplosioni sentiti dal paese (regola R6 della scheda 2: tutto passa da
## WorldState.make_noise). Chi ha visto chi sparava se lo ricorda con il suo nome; chi
## ha solo sentito sa che "qualcuno" ha sparato. Una raffica non diventa trenta
## ricordi: per ogni tiratore il fatto si racconta al massimo una volta ogni
## REPORT_EVERY_HOURS. Sta in WorldState.gunfire (salvabile).

const VERB_SHOTS := &"shots_fired"
const VERB_BLAST := &"blew_up"
## Sparare in paese visto con i propri occhi (scheda 24, gioco punitivo): un fatto grave
## (Offense.GRADES), che toglie la parola e fa tornare il terrore quando ti rivedono.
## Nel bosco (caccia, zombie) resta VERB_SHOTS, che non giudica nessuno.
const VERB_VILLAGE := &"shot_in_village"
const WEIGHT_VILLAGE := -70.0
const WEIGHT_SHOTS := -20.0
const WEIGHT_BLAST := -35.0
## Ore di gioco tra due fatti dello stesso tiratore (6 minuti reali circa = 0,04 h).
const REPORT_EVERY_HOURS := 0.04
## Chi non ha visto non sa chi è stato.
const SOMEONE := LockRules.SOMEONE

## tiratore -> ora di gioco dell'ultimo fatto raccontato
var last_report: Dictionary = {}


## true se adesso lo sparo di `shooter_id` diventa un fatto (e se lo segna).
func should_report(shooter_id: StringName, now: float) -> bool:
	var last := float(last_report.get(shooter_id, -1000.0))
	if now - last < REPORT_EVERY_HOURS:
		return false
	last_report[shooter_id] = now
	return true


## Gli abitanti entro `radius` metri da `pos` (`positions`: npc_id -> Vector3).
static func hearers(positions: Dictionary, pos: Vector3, radius: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in positions:
		if pos.distance_to(positions[id]) <= radius:
			out.append(id)
	return out


## Divide chi ha sentito tra chi ha visto il tiratore (`saw`) e chi no (`heard`).
## Chi dorme lo sente lo stesso (si sveglia di soprassalto), ma non vede niente.
static func split(minds: Dictionary, shooter_id: StringName, hearer_ids: Array[StringName], now: float = -1.0) -> Dictionary:
	var saw: Array[StringName] = []
	var heard: Array[StringName] = []
	for id in hearer_ids:
		var mind: NpcMind = minds.get(id)
		if mind == null or id == shooter_id or mind.is_knocked_out():
			continue
		var aw: Awareness = mind.awareness.get(shooter_id)
		if aw != null and aw.watching(now) and not mind.is_asleep():
			saw.append(id)
		else:
			heard.append(id)
	return {"saw": saw, "heard": heard}


static func verb(explosion: bool) -> StringName:
	return VERB_BLAST if explosion else VERB_SHOTS


static func weight(explosion: bool) -> float:
	return WEIGHT_BLAST if explosion else WEIGHT_SHOTS


func to_dict() -> Dictionary:
	var out := {}
	for id: StringName in last_report:
		out[String(id)] = last_report[id]
	return out


static func from_dict(d: Dictionary) -> Gunfire:
	var g := Gunfire.new()
	for id: String in d:
		g.last_report[StringName(id)] = float(d[id])
	return g
