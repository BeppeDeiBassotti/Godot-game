class_name Dependence
extends RefCounted
## La dipendenza (scheda 16, S4): ogni sostanza ha il suo contatore (0..100) nella
## AgentCondition di chi la prende, giocatore o abitante. Ogni dose lo fa salire, da
## solo scende piano. Da HOOKED in su, se passa troppo tempo dall'ultima dose, arriva la
## voglia (craving, 0..1) e con la voglia l'astinenza: più lenti, stanchi, un po' di salute
## che se ne va (mai sotto FLOOR_HEALTH: l'astinenza non uccide). Logica pura.

const ALCOHOL := SubstanceRules.ALCOHOL
const NICOTINE := SubstanceRules.NICOTINE
const CANNABIS := SubstanceRules.CANNABIS
const COCAINE := SubstanceRules.COCAINE
const METH := SubstanceRules.METH

## Quanto sale il contatore a ogni dose.
const PER_DOSE := {ALCOHOL: 6.0, NICOTINE: 10.0, CANNABIS: 4.0, COCAINE: 14.0, METH: 25.0}
## Quanto scende da solo, per ora di gioco senza la sostanza in corpo (6 al giorno).
const DECAY_PER_HOUR := 0.25
## Da qui in su si è "presi": può venire la voglia.
const HOOKED := 30.0
## Ore dall'ultima dose dopo cui comincia la voglia, e in quante ore arriva al massimo.
const CRAVE_AFTER := {NICOTINE: 3.0, METH: 6.0, COCAINE: 8.0, ALCOHOL: 12.0, CANNABIS: 12.0}
const CRAVE_RAMP_HOURS := 4.0
## Da questa voglia in su si sente l'astinenza.
const WITHDRAWAL_AT := 0.5
## L'astinenza: velocità, bisogni per ora (come SubstanceRules.EFFECTS) e salute per ora.
const WITHDRAWAL := {
	NICOTINE: {"speed": 1.0, "needs": {&"energia": -2.0}, "damage": 0.0},
	CANNABIS: {"speed": 1.0, "needs": {&"energia": -2.0}, "damage": 0.0},
	ALCOHOL: {"speed": 0.92, "needs": {&"energia": -2.0}, "damage": 3.0},
	COCAINE: {"speed": 0.85, "needs": {&"energia": -6.0}, "damage": 0.0},
	METH: {"speed": 0.75, "needs": {&"energia": -8.0}, "damage": 5.0},
}
## L'astinenza non porta la salute sotto questo.
const FLOOR_HEALTH := 20.0
## Umore perso per ora di gioco da un abitante con la voglia al massimo.
const MOOD_PER_HOUR := 3.0
## Cosa gli serve, per gli avvisi ("Ti serve una sigaretta.").
const WANT_TEXT := {
	NICOTINE: "una sigaretta", ALCOHOL: "un goccio", CANNABIS: "una canna",
	COCAINE: "un'altra botta", METH: "un'altra bustina",
}


## Una dose presa adesso: il contatore sale e si segna l'ora.
static func on_dose(cond: AgentCondition, effect: StringName, now: float) -> void:
	if cond == null or not PER_DOSE.has(effect):
		return
	cond.dependence[effect] = minf(100.0, level(cond, effect) + float(PER_DOSE[effect]))
	cond.last_dose[effect] = now


static func level(cond: AgentCondition, effect: StringName) -> float:
	return float(cond.dependence.get(effect, 0.0)) if cond != null else 0.0


static func is_hooked(cond: AgentCondition, effect: StringName) -> bool:
	return level(cond, effect) >= HOOKED


## Quanta voglia ha adesso di `effect` (0..1): niente se non è preso o se ce l'ha in corpo.
static func craving(cond: AgentCondition, effect: StringName, now: float) -> float:
	if not is_hooked(cond, effect) or SubstanceRules.has(cond, effect, now):
		return 0.0
	var since := now - float(cond.last_dose.get(effect, now))
	var ramp := clampf((since - float(CRAVE_AFTER.get(effect, 6.0))) / CRAVE_RAMP_HOURS, 0.0, 1.0)
	return ramp * clampf(level(cond, effect) / 100.0 + 0.3, 0.0, 1.0)


## La voglia più forte che ha adesso: {"effect", "craving"} (effect &"" = nessuna).
static func strongest(cond: AgentCondition, now: float) -> Dictionary:
	var best := {"effect": &"", "craving": 0.0}
	if cond == null or cond.dependence.is_empty():
		return best
	for effect: StringName in cond.dependence:
		var c := craving(cond, effect, now)
		if c > float(best["craving"]):
			best = {"effect": effect, "craving": c}
	return best


## Vero se sente l'astinenza di qualcosa.
static func in_withdrawal(cond: AgentCondition, now: float) -> bool:
	return float(strongest(cond, now)["craving"]) >= WITHDRAWAL_AT


## Quanto l'astinenza lo rallenta (1 = per niente).
static func speed_factor(cond: AgentCondition, now: float) -> float:
	if cond == null or cond.dependence.is_empty():
		return 1.0
	var f := 1.0
	for effect: StringName in cond.dependence:
		if craving(cond, effect, now) >= WITHDRAWAL_AT:
			f *= float(WITHDRAWAL[effect]["speed"])
	return f


## Quanto un'azione che dà `item_id` gli sembra più invitante per la voglia (1 = normale,
## fino a 3 con la voglia al massimo). Lo usa NpcAction.score().
static func pull(cond: AgentCondition, item_id: StringName, now: float) -> float:
	var d: Dictionary = SubstanceRules.BY_ITEM.get(item_id, {})
	if d.is_empty():
		return 1.0
	return 1.0 + 2.0 * craving(cond, StringName(d["effect"]), now)


## Fa passare `hours` ore: il contatore scende per quello che non ha in corpo, e
## l'astinenza tocca bisogni e salute. Chiamata da SubstanceRules.step().
static func step(agent: AgentState, hours: float, now: float) -> void:
	var cond := agent.condition
	if cond.dependence.is_empty() or hours <= 0.0:
		return
	for effect: StringName in cond.dependence.keys():
		var c := craving(cond, effect, now)
		if c >= WITHDRAWAL_AT:
			var w: Dictionary = WITHDRAWAL[effect]
			var changes: Dictionary = w["needs"]
			for id: StringName in changes:
				var need: Need = agent.needs.get(id)
				if need != null:
					need.value = clampf(need.value + float(changes[id]) * c * hours, 0.0, 100.0)
			if cond.health > FLOOR_HEALTH and not cond.is_dead():
				cond.health = maxf(FLOOR_HEALTH, cond.health - float(w["damage"]) * c * hours)
		if c > 0.0 and agent.id != AgentState.PLAYER_ID:
			agent.add_mood(-MOOD_PER_HOUR * c * hours)
		if not SubstanceRules.has(cond, effect, now):
			cond.dependence[effect] = maxf(0.0, level(cond, effect) - DECAY_PER_HOUR * hours)
			if level(cond, effect) <= 0.0:
				cond.dependence.erase(effect)
				cond.last_dose.erase(effect)


## Per F3: "dipendenza: alcol 42 (voglia 0,6)".
static func describe(cond: AgentCondition, now: float) -> String:
	var parts: PackedStringArray = []
	for effect: StringName in cond.dependence:
		var c := craving(cond, effect, now)
		parts.append("%s %d%s" % [effect, int(level(cond, effect)), " (voglia %.1f)" % c if c > 0.0 else ""])
	return ", ".join(parts)
