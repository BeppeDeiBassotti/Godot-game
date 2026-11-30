class_name AgentCondition
extends RefCounted
## Salute e malesseri di un agente (giocatore o NPC): per ora gli avvelenamenti
## da funghi. Sta nell'AgentState (ARCHITETTURA R1, R2). Tempo solo in ore di gioco.
##
## Ogni malessere ha un'incubazione (onset), una durata e un danno totale che
## viene tolto un po' alla volta mentre dura. I funghi mortali tolgono più di 100.
## TODO(milestone 3): cure (lavanda gastrica dal medico, carbone), che oggi non ci sono.

## Salute ripresa per ogni ora di gioco senza malesseri.
const REGEN_PER_HOUR := 2.0

## Cosa si sente durante ciascun effetto (testo del taccuino / del debug).
const SYMPTOMS := {
	&"gastro": "nausea e crampi",
	&"amaro": "un sapore amarissimo",
	&"allucinazioni": "i colori si muovono",
	&"panterinico": "confusione, vertigini e visioni",
	&"epatico": "vomito, poi un'apparente tregua, poi il fegato cede",
	&"renale": "sete, stanchezza, i reni smettono di funzionare",
}

var health: float = 100.0
## Ogni malessere: {effect, start, end, damage, source}.
var effects: Array[Dictionary] = []
## Cosa l'ha ucciso (&"" = vivo).
var cause_of_death: StringName = &""
## Fino a quando resta a terra, svenuto per i colpi (ore di gioco; −1 = in piedi).
var knocked_out_until: float = -1.0
## Chi l'ha mandato a terra l'ultima volta (&"" = nessuno).
var knocked_out_by: StringName = &""
var _last_update: float = -1.0


func add_effect(effect: StringName, now: float, onset: float, duration: float, damage: float, source: StringName) -> void:
	if effect == &"":
		return
	effects.append({
		"effect": effect, "start": now + onset, "end": now + onset + maxf(duration, 0.01),
		"damage": damage, "source": source,
	})
	if _last_update < 0.0:
		_last_update = now


## Fa passare il tempo fino a `now` (ore di gioco totali).
func update(now: float) -> void:
	if _last_update < 0.0:
		_last_update = now
		return
	if knocked_out_until >= 0.0 and now >= knocked_out_until:
		knocked_out_until = -1.0
		health = maxf(health, CombatRules.WAKE_HEALTH)
	if now <= _last_update or is_dead():
		_last_update = maxf(now, _last_update)
		return
	var from := _last_update
	var sick := false
	for e in effects:
		var a := maxf(from, e.start)
		var b := minf(now, e.end)
		if b > a:
			health -= e.damage * (b - a) / (e.end - e.start)
			if health <= 0.0 and cause_of_death == &"":
				cause_of_death = e.source
		if now < e.end:
			sick = true
	effects = effects.filter(func(e: Dictionary) -> bool: return now < e.end)
	if not sick and not is_dead():
		health = minf(100.0, health + REGEN_PER_HOUR * (now - from))
	health = maxf(health, 0.0)
	_last_update = now


func is_dead() -> bool:
	return cause_of_death != &""


## Incassa un colpo (CombatRules): toglie salute e, a zero, lascia a terra per
## `knockout_hours` invece di uccidere. Restituisce true se l'ha appena mandato a terra.
## Chi è già a terra non perde altro (finire qualcuno arriverà con la scheda 2, C4).
func take_damage(amount: float, now: float, attacker_id: StringName, knockout_hours: float) -> bool:
	if is_dead() or is_knocked_out(now):
		return false
	if _last_update < 0.0:
		_last_update = now
	health = maxf(health - maxf(amount, 0.0), 0.0)
	if health > 0.0:
		return false
	knocked_out_until = now + knockout_hours
	knocked_out_by = attacker_id
	return true


## A terra, svenuto per i colpi.
func is_knocked_out(now: float) -> bool:
	return knocked_out_until >= 0.0 and now < knocked_out_until


## Gli effetti che si sentono adesso.
func active_effects(now: float) -> Array[StringName]:
	var out: Array[StringName] = []
	for e in effects:
		if now >= e.start and now < e.end and not out.has(e.effect):
			out.append(e.effect)
	return out


func has_effect(effect: StringName, now: float) -> bool:
	return active_effects(now).has(effect)


## Vero se c'è qualcosa in incubazione (mangiato ma non ancora sentito).
func incubating(now: float) -> bool:
	for e in effects:
		if now < e.start:
			return true
	return false


## Dopo la morte (o per il debug): torna in salute, malesseri spariti.
## TODO(milestone 5): decidere se la morte è permanente (domanda aperta del GDD).
func revive(p_health: float = 50.0) -> void:
	health = p_health
	effects.clear()
	cause_of_death = &""


func to_dict() -> Dictionary:
	return {"health": health, "effects": effects.duplicate(true), "cause_of_death": cause_of_death,
		"knocked_out_until": knocked_out_until, "knocked_out_by": knocked_out_by}
