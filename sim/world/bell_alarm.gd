class_name BellAlarm
extends RefCounted
## La campana suonata a martello da qualcuno che non è il parroco (il giocatore salito
## sul campanile con la corda, world/campana_chiesa.gd). Regole pure: la sente tutto il
## paese, chi dorme si sveglia di soprassalto, tutti si allarmano; gli adulti svegli che
## possono lasciano quello che fanno e vanno in piazza a vedere cosa succede (una voce
## d'agenda, R: niente comanda il corpo dall'alto). Chi vedeva il campanaro se lo
## ricorda con il suo nome, gli altri sanno che "qualcuno" ha suonato: è una bravata
## (Offense.GRADES), e se ne parla (WorldTalk.PUBLIC).
## Il giro sul mondo sta in WorldState.report_bell_rung().

const VERB := &"rang_bell"
const WEIGHT := -10.0
## Colpo all'umore di chi si spaventa (chi ha solo sentito, da lontano: metà).
const MOOD := -4.0
## Fin dove si sente (tutta la valle).
const RADIUS := 250.0
## Suonarla ancora entro poco non fa un altro allarme (ore di gioco, ~6 minuti reali).
const REPEAT_HOURS := 2.5
## La voce d'agenda "a vedere cosa succede" in piazza: dove, quanto e quanto conta.
const AGENDA_ID := &"campana_a_martello"
const AGENDA_LABEL := "Vedere chi suona la campana"
const GO_SEE_ACTION := &"visita"
const GO_SEE_PLACE := &"piazzetta"
const GO_SEE_HOURS := 1.0
const GO_SEE_IMPORTANCE := 0.8
## Situazione di frasario facoltativa e battuta di ripiego di chi è vicino e sveglio.
const SHOUT_SITUATION := &"campana_martello"
const SHOUT_LINE := "[[Chi è che suona?|Ma cos'è, la campana a martello?|Madonna, la campana!]] [[È successo qualcosa?|Andiamo a vedere!|C'è un incendio?]]"

## Ora di gioco dell'ultimo allarme (per REPEAT_HOURS).
var last_alarm := -1000.0


## true se adesso la campana fa un allarme nuovo (e se lo segna).
func should_alarm(now: float) -> bool:
	if now - last_alarm < REPEAT_HOURS:
		return false
	last_alarm = now
	return true


## Allarma `mind`: reazione, umore e, se è un adulto sveglio che sa andarci, la voce
## d'agenda per andare in piazza a vedere. `saw` = ha visto chi suonava. Restituisce
## true se ci va.
static func alarm(mind: NpcMind, ringer: StringName, saw: bool, now: float) -> bool:
	if mind == null or mind.is_knocked_out():
		return false
	ReactionRules.react(mind, Reaction.Kind.ALARM, ringer if saw else &"", now)
	if mind.agent != null:
		mind.agent.add_mood(MOOD * (1.0 if saw else 0.5))
	if Childhood.is_child(mind) or not _knows(mind, GO_SEE_ACTION):
		return false
	for e in mind.agenda.entries:
		if StringName(e["id"]) == AGENDA_ID and Agenda.is_open(e):
			return false
	var entry := mind.agenda.add(AGENDA_ID, AGENDA_LABEL, [GO_SEE_ACTION] as Array[StringName], now, GO_SEE_HOURS, GO_SEE_IMPORTANCE, 0.25)
	entry["place"] = String(GO_SEE_PLACE)
	return true


static func _knows(mind: NpcMind, action_id: StringName) -> bool:
	for a in mind.actions:
		if a != null and a.id == action_id:
			return true
	return false


func to_dict() -> Dictionary:
	return {"last_alarm": last_alarm}


static func from_dict(d: Dictionary) -> BellAlarm:
	var b := BellAlarm.new()
	b.last_alarm = float(d.get("last_alarm", -1000.0))
	return b
