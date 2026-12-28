class_name NeedRules
extends RefCounted
## Le regole dei bisogni del corpo che valgono per tutti, giocatore e abitanti
## (docs/ARCHITETTURA.md, R2): i bisogni del giocatore, cosa sazia il cibo, cosa fa
## un'attività (dormire, bere, lavarsi, il bagno) a chi la fa, e cosa succede quando
## un bisogno arriva a zero (fame e sete fanno male, il bagno... ci siamo capiti).
## Logica pura: niente nodi, il tempo è in ore di gioco.

## Il bisogno di andare in bagno (100 = vescica vuota, 0 = non ce la fa più).
const BLADDER := &"bagno"

## I bisogni del giocatore: [id, valore iniziale, punti persi per ora, peso nell'umore].
## Più lenti di quelli degli abitanti: il giocatore ha anche altro da fare.
const PLAYER_NEEDS := [
	[&"fame", 80.0, 3.0, 1.2],
	[&"sete", 85.0, 4.5, 1.2],
	[&"energia", 90.0, 3.5, 1.0],
	[&"igiene", 70.0, 2.0, 0.6],
	[&"bagno", 90.0, 5.0, 0.8],
]
## Come li chiama l'HUD, nello stesso ordine.
const LABELS := {
	&"fame": "fame",
	&"sete": "sete",
	&"energia": "sonno",
	&"igiene": "igiene",
	&"bagno": "bagno",
}

## Mentre si dorme i bisogni calano più piano (lo stesso numero di NpcMind.SLEEP_DECAY).
const SLEEP_DECAY := 0.4
## Si dorme finché l'energia non arriva qui (o finché non suona la sveglia).
const RESTED := 98.0
## Chi ha passato una buona notte (AgentState.rested_hours) si stanca così, rispetto al solito.
const RESTED_DECAY := 0.6

## Gli abitanti non muoiono di stenti (la morte è per sempre: un baco non deve
## svuotare il paese), e nemmeno il giocatore in Highlander: fame e sete lasciano
## deboli, non sotto questa salute. In Survival uccidono (SurvivalRules).
const STARVING_FLOOR := 15.0
## Danno per ora di gioco con la fame o la sete a zero (la salute torna da sola
## di AgentCondition.REGEN_PER_HOUR: a zero si va giù di 4 punti l'ora per bisogno).
const STARVING_DAMAGE := 6.0
## Causa di morte per gli stenti (AgentCondition.cause_of_death).
const CAUSE_STARVED := &"stenti"
## Quando la vescica arriva a zero: quanta igiene resta al massimo e quanto
## umore si perde per la vergogna.
const ACCIDENT_HYGIENE := 5.0
const ACCIDENT_MOOD := -12.0

## Quanto sazia il cibo, per tag dell'oggetto (il primo che trova, in quest'ordine):
## bisogno -> punti. Mangiare e bere riempiono anche la vescica (punti negativi di bagno).
const FOOD_BY_TAG := [
	[&"piatto", {&"fame": 55.0, &"sete": 10.0, &"bagno": -8.0}],
	[&"acqua_da_bere", {&"sete": 60.0, &"bagno": -12.0}],
	[&"latte", {&"sete": 35.0, &"fame": 12.0, &"bagno": -10.0}],
	[&"vino", {&"sete": 20.0, &"bagno": -12.0}],
	[&"salume", {&"fame": 30.0, &"sete": -6.0, &"bagno": -3.0}],
	[&"formaggio", {&"fame": 28.0, &"bagno": -3.0}],
	[&"pane", {&"fame": 30.0, &"bagno": -4.0}],
	[&"carne", {&"fame": 35.0, &"bagno": -4.0}],
	[&"verdura", {&"fame": 16.0, &"bagno": -4.0}],
	[&"frutta", {&"fame": 10.0, &"sete": 8.0, &"bagno": -6.0}],
	[&"frutto", {&"fame": 8.0, &"sete": 4.0, &"bagno": -3.0}],
	[&"fungo", {&"fame": 10.0, &"bagno": -2.0}],
]
## Mangiare rimette in sesto: salute ridata per ogni punto di fame saziato e,
## meno, di sete (una pagnotta ≈ 15 punti, una scodella di minestra ≈ 28).
const HEAL_PER_FOOD_POINT := 0.5
const HEAL_PER_DRINK_POINT := 0.1

## Un fungo che non si mangia (non commestibile, velenoso) non sazia: fa solo danni.
const NOT_FOOD_TAGS: Array[StringName] = [&"non_commestibile", &"velenoso"]


## I bisogni del giocatore, nuovi: id -> Need.
static func player_needs() -> Dictionary:
	var out := {}
	for row: Array in PLAYER_NEEDS:
		var n := Need.new()
		n.id = row[0]
		n.value = row[1]
		n.decay_per_hour = row[2]
		n.weight = row[3]
		out[n.id] = n
	return out


## Quanto sazia mangiare questo oggetto: bisogno -> punti ({} = non è cibo).
static func food_value(def: ItemDefinition) -> Dictionary:
	if def == null or not def.tags.has(&"cibo"):
		return {}
	for tag: StringName in NOT_FOOD_TAGS:
		if def.tags.has(tag):
			return {}
	for row: Array in FOOD_BY_TAG:
		if def.tags.has(row[0]):
			return row[1]
	return {&"fame": 8.0}


## L'agente mangia un oggetto: sazia secondo food_value(). Gli effetti dei funghi
## (avvelenamenti) restano a FoodEffects. Ridà anche un po' di salute (health_value()).
## Restituisce i punti dati.
static func eat(agent: AgentState, def: ItemDefinition) -> Dictionary:
	var value := food_value(def)
	if agent != null:
		apply(agent, value, 1.0)
		agent.condition.heal(health_value(value))
	return value


## Quanta salute ridà un cibo che sazia così (food_value()).
static func health_value(value: Dictionary) -> float:
	return maxf(float(value.get(&"fame", 0.0)), 0.0) * HEAL_PER_FOOD_POINT \
			+ maxf(float(value.get(&"sete", 0.0)), 0.0) * HEAL_PER_DRINK_POINT


## Applica `satisfies` (bisogno -> punti per ora, come NpcAction.satisfies) per
## `hours` ore. È la stessa regola di NpcAction.perform(): il rubinetto del
## giocatore e il lavello di un abitante fanno la stessa cosa.
static func apply(agent: AgentState, satisfies: Dictionary, hours: float) -> void:
	for key: Variant in satisfies:
		var need: Need = agent.needs.get(StringName(key))
		if need != null:
			need.satisfy(float(satisfies[key]) * hours)


## Fare pipì all'aperto (scheda 17): si può solo se scappa, cioè se il bisogno di bagno
## è sceso di almeno Ordinances.PEE_MIN punti. Vale per il giocatore e per gli abitanti.
static func can_relieve_outdoors(agent: AgentState) -> bool:
	var need: Need = agent.needs.get(&"bagno") if agent != null else null
	return need != null and need.value <= 100.0 - Ordinances.PEE_MIN


## Svuota il bisogno di bagno, come il gabinetto. Restituisce se è servito.
static func relieve_outdoors(agent: AgentState) -> bool:
	if not can_relieve_outdoors(agent):
		return false
	(agent.needs[&"bagno"] as Need).satisfy(100.0)
	return true


## Un passo di tempo per il giocatore (lo chiama WorldState a ogni frame): i bisogni
## calano come per un abitante (più piano se dorme) e l'attività che sta facendo
## (`doing`: dormire sul materasso, bere al rubinetto, il secchio; null = niente)
## li soddisfa con la stessa regola di NpcAction.perform().
static func step(agent: AgentState, hours: float, doing: NpcAction = null) -> void:
	if agent == null or hours <= 0.0:
		return
	if agent.needs.is_empty():
		agent.needs = player_needs()
	var asleep := doing != null and doing.id == &"dormire"
	agent.decay_needs(hours * (SLEEP_DECAY if asleep else 1.0))
	if agent.rested_hours > 0.0 and not asleep:
		var fresh := minf(agent.rested_hours, hours)
		agent.rested_hours -= fresh
		var energy: Need = agent.needs.get(&"energia")
		if energy != null:
			energy.satisfy(energy.decay_rate() * fresh * (1.0 - RESTED_DECAY))
	if doing != null:
		apply(agent, doing.satisfies, hours)
	agent.update_satisfaction(hours)


## Ore che servono per finire un'attività per bene: per dormire finché non si è
## riposati (al massimo la durata dell'azione), per il resto la sua durata.
static func hours_needed(agent: AgentState, action: NpcAction) -> float:
	if action == null:
		return 0.0
	var energy: Need = agent.needs.get(&"energia") if agent != null else null
	var rate := float(action.satisfies.get(&"energia", 0.0))
	if energy != null and rate > 0.0:
		var gain := rate - energy.decay_per_hour * SLEEP_DECAY
		if gain > 0.0:
			return minf(maxf(RESTED - energy.value, 0.0) / gain, action.duration_hours)
	return action.duration_hours


## Quello che succede quando un bisogno è a zero, dopo che i bisogni sono calati
## (la chiama AgentState.decay_needs, per tutti). `hours_at_zero`: per ogni bisogno,
## quante delle ore appena passate le ha passate a zero. Fame e sete a zero tolgono
## salute (fino a STARVING_FLOOR; in Survival il giocatore ne muore); la vescica a zero "si svuota da
## sola": igiene a terra e umore giù (AgentState.accidents conta quante volte).
static func hardship(agent: AgentState, hours_at_zero: Dictionary) -> void:
	if agent == null:
		return
	var hurt := 0.0
	for id: StringName in [&"fame", &"sete"]:
		hurt += STARVING_DAMAGE * float(hours_at_zero.get(id, 0.0))
	if agent.condition.harsh:
		hurt = SurvivalRules.starving_damage(float(hours_at_zero.get(&"sete", 0.0)), float(hours_at_zero.get(&"fame", 0.0)))
	else:
		hurt = minf(hurt, maxf(agent.condition.health - STARVING_FLOOR, 0.0))
	if hurt > 0.0:
		agent.condition.suffer(hurt, CAUSE_STARVED)
	var bladder: Need = agent.needs.get(BLADDER)
	if bladder != null and bladder.value <= 0.0:
		bladder.value = 100.0
		var hygiene: Need = agent.needs.get(&"igiene")
		if hygiene != null:
			hygiene.value = minf(hygiene.value, ACCIDENT_HYGIENE)
		agent.add_mood(ACCIDENT_MOOD)
		agent.accidents += 1


## Il bisogno che un'attività soddisfa di più (sete per bere, bagno per il gabinetto).
static func main_need(a: NpcAction) -> StringName:
	var best := &""
	var most := 0.0
	for key: Variant in a.satisfies:
		if float(a.satisfies[key]) > most:
			most = float(a.satisfies[key])
			best = StringName(key)
	return best


## Tra due attività dello stesso mobile (il rubinetto: bere o sciacquarsi) quella del
## bisogno più basso; `b` null = c'è solo `a`.
static func choose(agent: AgentState, a: NpcAction, b: NpcAction) -> NpcAction:
	if b == null or agent == null:
		return a
	var na: Need = agent.needs.get(main_need(a))
	var nb: Need = agent.needs.get(main_need(b))
	if na != null and nb != null and nb.value < na.value:
		return b
	return a


## Il bisogno più urgente sotto `below` (per gli avvisi dell'HUD), &"" se nessuno.
static func most_urgent(agent: AgentState, below: float) -> StringName:
	var best := &""
	var lowest := below
	for n: Need in agent.needs.values():
		if n.value < lowest:
			lowest = n.value
			best = n.id
	return best
