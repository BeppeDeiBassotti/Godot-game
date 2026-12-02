class_name SubstanceRules
extends RefCounted
## Le sostanze: alcol, tabacco, canapa, cocaina e metanfetamina (scheda 16).
## Logica pura: quello che una sostanza fa a chi la prende (giocatore o abitante)
## passa dalla sua AgentCondition, come i funghi (FoodEffects). Ogni presa è un
## malessere a tempo (AgentCondition.add_effect) con un id di effetto; qui si
## legge quanto pesa adesso: velocità, visuale rovesciata, filtro verde, parole storpiate.
##
## Un oggetto nuovo che "si prende" è una riga in BY_ITEM; un effetto nuovo è una
## riga in EFFECTS (e, se si vede da fuori, un caso in signs()).

## Effetti (id usati in AgentCondition.effects).
const ALCOHOL := &"alcol"
const NICOTINE := &"nicotina"
const CANNABIS := &"canapa"
const COCAINE := &"cocaina"
const METH := &"metanfetamina"

## Cosa fa ogni oggetto quando lo si prende: effetto, quante dosi (l'alcol si somma),
## per quante ore di gioco, quanta salute toglie in tutto (spalmata sulla durata) e,
## se serve, l'attrezzo che bisogna avere con sé (la pipa per il trinciato).
const BY_ITEM := {
	&"vino": {"effect": ALCOHOL, "doses": 1, "hours": 2.0, "damage": 0.0},
	&"grappa": {"effect": ALCOHOL, "doses": 2, "hours": 2.5, "damage": 2.0},
	&"sigaretta": {"effect": NICOTINE, "doses": 1, "hours": 0.5, "damage": 0.5},
	&"trinciato": {"effect": NICOTINE, "doses": 1, "hours": 1.0, "damage": 0.8, "needs": &"pipa"},
	&"canna": {"effect": CANNABIS, "doses": 1, "hours": 2.0, "damage": 0.0},
	&"cime_canapa": {"effect": CANNABIS, "doses": 1, "hours": 2.0, "damage": 0.0, "needs": &"pipa"},
	&"cocaina": {"effect": COCAINE, "doses": 1, "hours": 1.5, "damage": 5.0},
	&"metanfetamina": {"effect": METH, "doses": 1, "hours": 3.0, "damage": 30.0},
}

## Cosa fa ogni effetto mentre dura:
## - `speed`: moltiplica la velocità del corpo (si moltiplicano tra loro);
## - `needs`: punti per ora di gioco tolti (−) o dati (+) ai bisogni (fame, energia).
const EFFECTS := {
	ALCOHOL: {"speed": 1.0, "needs": {&"energia": -3.0}},
	NICOTINE: {"speed": 1.0, "needs": {}},
	CANNABIS: {"speed": 0.5, "needs": {&"fame": -12.0, &"energia": -2.0}},
	COCAINE: {"speed": 2.0, "needs": {&"energia": 10.0, &"fame": 4.0}},
	METH: {"speed": 3.0, "needs": {&"energia": 15.0, &"fame": 6.0, &"igiene": -4.0}},
}

## Dosi d'alcol dalle quali la visuale si rovescia (mouse su = guardi giù).
## Un bicchiere di vino è una dose, un sorso di grappa due.
const INVERT_AT := 3
## La velocità non scende sotto e non sale sopra questi limiti, anche mescolando.
const MIN_SPEED := 0.35
const MAX_SPEED := 3.5

## Testi per il giocatore (avvisi, taccuino, F3).
const SYMPTOMS := {
	ALCOHOL: "la testa gira un po'",
	NICOTINE: "una boccata di fumo",
	CANNABIS: "tutto rallenta e diventa verde",
	COCAINE: "il cuore corre, e anche tu",
	METH: "il cuore batte troppo forte, le parole scappano",
}

## Come si vede da fuori (signs()), dal meno al più evidente.
enum Sign { NONE, TIPSY, HIGH, WIRED, DRUNK, WASTED }
const SIGN_NAMES := {
	Sign.NONE: &"", Sign.TIPSY: &"brillo", Sign.HIGH: &"fatto", Sign.WIRED: &"agitato",
	Sign.DRUNK: &"ubriaco", Sign.WASTED: &"strafatto",
}


static func is_substance(item_id: StringName) -> bool:
	return BY_ITEM.has(item_id)


## L'attrezzo che serve per prendere `item_id` (&"" = niente).
static func tool_for(item_id: StringName) -> StringName:
	var d: Dictionary = BY_ITEM.get(item_id, {})
	return StringName(d.get("needs", ""))


## Vero se `inventory` ha quello che serve per prendere `item_id`.
static func can_take(item_id: StringName, inventory: Inventory) -> bool:
	var t := tool_for(item_id)
	return t == &"" or (inventory != null and inventory.find(t) != null)


## "" se `inventory` ha quello che serve per prendere `item_id`, altrimenti l'avviso
## per il giocatore ("Serve la pipa.").
static func missing_tool(item_id: StringName, inventory: Inventory) -> String:
	if can_take(item_id, inventory):
		return ""
	var def := ItemDefinition.find(tool_for(item_id))
	return "Serve %s." % (MemoryText.that(def.display_name) if def != null else String(tool_for(item_id)))


## Prende la sostanza `item_id` all'ora `now`: un effetto per dose. False se non è
## una sostanza. Non consuma l'oggetto: lo fa chi chiama, con Inventory.consume().
static func take(condition: AgentCondition, item_id: StringName, now: float) -> bool:
	var d: Dictionary = BY_ITEM.get(item_id, {})
	if condition == null or d.is_empty():
		return false
	var doses := maxi(int(d.get("doses", 1)), 1)
	for i in doses:
		condition.add_effect(StringName(d["effect"]), now, 0.0, float(d["hours"]), float(d.get("damage", 0.0)) / doses, item_id)
		Dependence.on_dose(condition, StringName(d["effect"]), now)
	return true


## Quante prese attive di `effect` ha adesso (l'alcol si conta a dosi).
static func doses_of(condition: AgentCondition, effect: StringName, now: float) -> int:
	if condition == null:
		return 0
	var n := 0
	for e in condition.effects:
		if e.effect == effect and now >= e.start and now < e.end:
			n += 1
	return n


static func has(condition: AgentCondition, effect: StringName, now: float) -> bool:
	return doses_of(condition, effect, now) > 0


## Quanto va veloce rispetto al normale (1 = sobrio).
static func speed_factor(condition: AgentCondition, now: float) -> float:
	if condition == null or (condition.effects.is_empty() and condition.dependence.is_empty()):
		return 1.0
	var f := Dependence.speed_factor(condition, now)  # l'astinenza rallenta
	for effect: StringName in EFFECTS:
		if has(condition, effect, now):
			f *= float(EFFECTS[effect]["speed"])
	return clampf(f, MIN_SPEED, MAX_SPEED)


## Vero se ha bevuto abbastanza da avere la visuale rovesciata.
static func inverts_look(condition: AgentCondition, now: float) -> bool:
	return doses_of(condition, ALCOHOL, now) >= INVERT_AT


## Quanto ondeggia la vista per l'alcol (0..1).
static func sway(condition: AgentCondition, now: float) -> float:
	return clampf(doses_of(condition, ALCOHOL, now) / float(INVERT_AT + 1), 0.0, 1.0)


## Vero se le parole escono storpiate (metanfetamina): nel dialogo non si sceglie bene.
static func garbles_talk(condition: AgentCondition, now: float) -> bool:
	return has(condition, METH, now)


## Quanto si apre di più chi ha bevuto o fumato canapa (punti di intesa col giocatore,
## LineGrammar.rapport): un bicchiere offerto fa parlare. Al momento dell'ultimo aggiornamento.
const LOOSE_PER_DRINK := 6.0
const LOOSE_CANNABIS := 8.0
const LOOSE_MAX := 25.0


static func loose_tongue(condition: AgentCondition) -> float:
	if condition == null or condition.effects.is_empty():
		return 0.0
	var now := condition.last_update()
	var v := doses_of(condition, ALCOHOL, now) * LOOSE_PER_DRINK
	if has(condition, CANNABIS, now):
		v += LOOSE_CANNABIS
	return minf(v, LOOSE_MAX)


## Cosa vede da fuori chi lo guarda.
static func signs(condition: AgentCondition, now: float) -> Sign:
	if condition == null or condition.effects.is_empty():
		return Sign.NONE
	if has(condition, METH, now):
		return Sign.WASTED
	var drinks := doses_of(condition, ALCOHOL, now)
	if drinks >= INVERT_AT:
		return Sign.DRUNK
	if has(condition, COCAINE, now):
		return Sign.WIRED
	if has(condition, CANNABIS, now):
		return Sign.HIGH
	if drinks >= 2:
		return Sign.TIPSY
	return Sign.NONE


## Fa passare `hours` ore di gioco sui bisogni di `agent`: la canapa mette fame,
## la cocaina e la metanfetamina tengono svegli; poi la dipendenza (Dependence.step).
## Per il giocatore la chiama WorldState dopo NeedRules.step(), per gli abitanti NpcMind.tick().
static func step(agent: AgentState, hours: float, now: float) -> void:
	if agent == null or agent.condition == null or hours <= 0.0:
		return
	Dependence.step(agent, hours, now)
	if agent.condition.effects.is_empty():
		return
	for effect: StringName in EFFECTS:
		if not has(agent.condition, effect, now):
			continue
		var changes: Dictionary = EFFECTS[effect]["needs"]
		for id: StringName in changes:
			var need: Need = agent.needs.get(id)
			if need != null:
				need.value = clampf(need.value + float(changes[id]) * hours, 0.0, 100.0)


## Gli effetti delle sostanze che si sentono adesso, per l'interfaccia e per F3.
static func describe(condition: AgentCondition, now: float) -> String:
	var parts: PackedStringArray = []
	for effect: StringName in EFFECTS:
		var n := doses_of(condition, effect, now)
		if n > 0:
			parts.append("%s%s" % [effect, " ×%d" % n if n > 1 else ""])
	if inverts_look(condition, now):
		parts.append("visuale rovesciata")
	var dep := Dependence.describe(condition, now)
	if dep != "":
		parts.append("dipendenza: " + dep)
	return ", ".join(parts)
