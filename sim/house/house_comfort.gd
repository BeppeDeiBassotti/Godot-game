class_name HouseComfort
extends RefCounted
## Come si vive nella casa della zia secondo i lavori fatti (scheda 21, passo C4). Logica
## pura: legge i quattro effetti di RenovationRules.level() e dice quanto rende dormire,
## bere e lavarsi in casa, come ci si sveglia e cosa dà la stufa accesa.
##
## La casa in rovina rende meno del normale (1 = come a casa di un abitante), quella
## sistemata di più: ogni lavoro finito si sente la notte dopo o al bicchiere dopo.

## Quanto rende il sonno in rovina, e quanto aggiunge ogni effetto quando è completo.
const SLEEP_RUIN := 0.75
const SLEEP_GAIN := {RenovationRules.REST: 0.35, RenovationRules.SHELTER: 0.15, RenovationRules.WARMTH: 0.15}
## Con la nebbia fitta e il tetto aperto l'umido entra nel letto.
const FOG_PENALTY := 0.1
## Quanto rendono bere e lavarsi con l'acqua color ruggine e con quella chiara.
const WATER_RUIN := 0.7
const WATER_DONE := 1.3
## L'umore al risveglio dopo una notte intera, dalla casa in rovina a quella finita.
const WAKE_MOOD_RUIN := -6.0
const WAKE_MOOD_DONE := 10.0
## Ore di sonno sotto le quali non cambia niente (un pisolino).
const FULL_NIGHT := 4.0
## Da questa qualità (0..1) ci si sveglia riposati: per qualche ora la stanchezza sale piano.
const GOOD_NIGHT := 0.6
const RESTED_HOURS := 12.0
## Salute in più per ogni ora di sonno in una casa che tiene il caldo.
const SLEEP_HEAL := 3.0
## Davanti alla stufa accesa, per ora: salute e umore, in proporzione a quanto la casa
## tiene il caldo. L'umore supera quello che svanisce da solo (AgentState.MOOD_FADE).
const FIRE_HEAL := 3.0
const FIRE_MOOD := 4.0
const FIRE_MOOD_MAX := 12.0
## Come finiscono i nomi dei pezzi del modello (world/aspetto_casa.gd): "tetto_piode_dopo".
const BEFORE := "_prima"
const AFTER := "_dopo"
## Il lavoro che rimette in funzione la stufa.
const STOVE_JOB := &"stufa_focolare"
## Cosa si dice al giocatore di ogni effetto.
const BENEFITS := {
	RenovationRules.SHELTER: "la notte non entrano freddo e umido e dormi meglio",
	RenovationRules.WARMTH: "la casa tiene il caldo: dormi meglio e guarisci dormendo",
	RenovationRules.REST: "dormi meglio e recuperi le forze più in fretta",
	RenovationRules.WATER: "acqua più pulita: bere disseta di più e ci si lava prima",
}


## Quanto è buona una notte in questa casa, da 0 (rovina) a 1 (tutto a posto).
static func night_quality(catalog: RenovationCatalog, state: HouseState, weather: Weather.Kind) -> float:
	var most := 0.0
	for effect: StringName in SLEEP_GAIN:
		most += float(SLEEP_GAIN[effect])
	return clampf((sleep_factor(catalog, state, weather) - SLEEP_RUIN) / most, 0.0, 1.0)


## Quanto rende un'ora di sonno rispetto a un letto normale.
static func sleep_factor(catalog: RenovationCatalog, state: HouseState, weather: Weather.Kind) -> float:
	var out := SLEEP_RUIN
	for effect: StringName in SLEEP_GAIN:
		out += float(SLEEP_GAIN[effect]) * RenovationRules.level(catalog, state, effect)
	if weather == Weather.Kind.NEBBIOSO:
		out -= FOG_PENALTY * (1.0 - RenovationRules.level(catalog, state, RenovationRules.SHELTER))
	return out


static func water_factor(catalog: RenovationCatalog, state: HouseState) -> float:
	return lerpf(WATER_RUIN, WATER_DONE, RenovationRules.level(catalog, state, RenovationRules.WATER))


## L'attività di un mobile di casa come rende adesso: una copia con il bisogno principale
## moltiplicato. Il secchio e tutto il resto tornano com'erano.
static func adapted(action: NpcAction, catalog: RenovationCatalog, state: HouseState, weather: Weather.Kind) -> NpcAction:
	if action == null:
		return null
	var factor := 1.0
	match action.id:
		&"dormire":
			factor = sleep_factor(catalog, state, weather)
		&"bere", &"sciacquarsi":
			factor = water_factor(catalog, state)
	if is_equal_approx(factor, 1.0):
		return action
	var out: NpcAction = action.duplicate()
	var need := NeedRules.main_need(action)
	out.satisfies = {}
	for key: Variant in action.satisfies:
		out.satisfies[key] = float(action.satisfies[key]) * (factor if StringName(key) == need else 1.0)
	return out


## Il giocatore si alza dopo `hours` ore nel letto di casa: umore, salute e, dopo una buona
## notte, qualche ora in cui ci si stanca meno. Restituisce come si sveglia, a parole
## ("" per un pisolino).
static func wake_up(agent: AgentState, hours: float, catalog: RenovationCatalog, state: HouseState, weather: Weather.Kind) -> String:
	if agent == null or hours < FULL_NIGHT:
		return ""
	var quality := night_quality(catalog, state, weather)
	agent.add_mood(lerpf(WAKE_MOOD_RUIN, WAKE_MOOD_DONE, quality))
	agent.condition.heal(SLEEP_HEAL * hours * RenovationRules.level(catalog, state, RenovationRules.WARMTH))
	if quality >= GOOD_NIGHT:
		agent.rested_hours = RESTED_HOURS * quality
	return wake_text(catalog, state, weather)


## Come ci si sveglia: la prima cosa che ha disturbato, o niente.
static func wake_text(catalog: RenovationCatalog, state: HouseState, weather: Weather.Kind) -> String:
	if RenovationRules.level(catalog, state, RenovationRules.REST) < 0.99:
		return "Hai la schiena a pezzi: quel letto è una tortura."
	if RenovationRules.level(catalog, state, RenovationRules.SHELTER) < 0.99:
		if weather == Weather.Kind.NEBBIOSO:
			return "La nebbia è entrata dal tetto: hai le coperte fradicie."
		return "Dal tetto è entrato il freddo tutta la notte."
	if RenovationRules.level(catalog, state, RenovationRules.WARMTH) < 0.99:
		return "Hai dormito bene, ma in casa si gela."
	return "Hai dormito come un sasso. Oggi ti stancherai meno."


## `hours` ore in casa con la stufa accesa.
static func by_the_fire(agent: AgentState, hours: float, catalog: RenovationCatalog, state: HouseState) -> void:
	if agent == null or hours <= 0.0:
		return
	var warmth := RenovationRules.level(catalog, state, RenovationRules.WARMTH)
	agent.condition.heal(FIRE_HEAL * hours * warmth)
	if agent.mood_bonus < FIRE_MOOD_MAX * warmth:
		agent.add_mood(FIRE_MOOD * hours * warmth)


## Cosa dà un lavoro, in parole semplici: per la finestra dei lavori e il taccuino.
static func benefit_text(job: RenovationJob) -> String:
	var parts: Array[String] = []
	for effect in RenovationRules.EFFECTS:
		for key: Variant in job.effects:
			if StringName(key) == effect:
				parts.append(String(BENEFITS[effect]))
	if job.id == STOVE_JOB:
		parts.append("la stufa si può accendere: scalda, cura e tira su il morale")
	return "; ".join(parts)


## Il pezzo `piece` si vede con la casa in questo stato? Il nome dice il lavoro e la
## versione: "tetto_piode_dopo", "finestre_vetri_dopo_Vetri".
static func shows(piece: String, state: HouseState) -> bool:
	for suffix: String in [BEFORE, AFTER]:
		var at := piece.find(suffix)
		if at > 0:
			return state.is_done(StringName(piece.left(at))) == (suffix == AFTER)
	return true
