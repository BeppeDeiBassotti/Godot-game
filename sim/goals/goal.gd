class_name Goal
extends RefCounted
## Un obiettivo in corso di un NPC: a che passo è, quante ore ci ha messo, come sta
## andando. Lo stato vivo di un GoalDefinition; si salva con to_dict().

enum State { ACTIVE, BLOCKED, DONE, FAILED }

## Passi saltati di fila dopo cui lascia perdere.
const MAX_FAILURES := 3

var goal_id: StringName
var state: State = State.ACTIVE
## Indice del passo corrente in GoalDefinition.steps.
var step := 0
## Ore già dedicate al passo corrente.
var step_hours := 0.0
## Giorno di gioco in cui è nato (per la scadenza).
var born_day := 1
## Voci d'agenda saltate di fila.
var failures := 0
## Ore di gioco totali prima di cui non riprova a mettere il passo in agenda.
var retry_at := 0.0
## Giorno dell'ultima volta che ha lavorato al passo corrente (per i passi da una volta al giorno).
var last_session_day := 0
## Di chi parla, se parla di qualcuno (chi va a trovare, a chi fa un favore).
var about: StringName = &""
## Per un favore chiesto dal giocatore: gli è già stato consegnato (o detto che è andata male).
var delivered := false
## Perché è fermo, a parole ("mancano i chiodi"), se BLOCKED.
var blocked_reason := ""


func is_open() -> bool:
	return state == State.ACTIVE or state == State.BLOCKED


func to_dict() -> Dictionary:
	return {
		"goal_id": String(goal_id), "state": State.keys()[state], "step": step, "step_hours": step_hours,
		"born_day": born_day, "failures": failures, "retry_at": retry_at, "blocked_reason": blocked_reason, "last_session_day": last_session_day, "about": String(about), "delivered": delivered,
	}


static func from_dict(d: Dictionary) -> Goal:
	var g := Goal.new()
	g.goal_id = StringName(d.get("goal_id", ""))
	g.state = State.keys().find(d.get("state", "ACTIVE")) as State
	g.step = int(d.get("step", 0))
	g.step_hours = float(d.get("step_hours", 0.0))
	g.born_day = int(d.get("born_day", 1))
	g.failures = int(d.get("failures", 0))
	g.retry_at = float(d.get("retry_at", 0.0))
	g.blocked_reason = String(d.get("blocked_reason", ""))
	g.last_session_day = int(d.get("last_session_day", 0))
	g.about = StringName(d.get("about", ""))
	g.delivered = bool(d.get("delivered", false))
	return g
