class_name RenovationHelp
extends RefCounted
## L'aiuto degli abitanti ai lavori della casa della zia (scheda 21). Chiedere una
## mano è un favore come gli altri (docs/sistemi/agenda_e_obiettivi.md): l'abitante
## che dice di sì riceve un obiettivo con un passo solo, "dare una mano al forestiero",
## che la sua agenda mette nel primo buco libero; se ci va e ci resta, le sue ore
## entrano nel lavoro (RenovationRules.add_help). Niente comanda il corpo dall'alto: se
## quel giorno ha di meglio da fare o un bisogno urgente, non viene, e il favore scade.
## Logica pura.

## Dove si lavora.
const HOUSE_PLACE := &"casa_giocatore"
## Gli obiettivi d'aiuto si chiamano "aiuto_casa_<id del lavoro>".
const GOAL_PREFIX := "aiuto_casa_"
## L'azione con cui un abitante va a casa di qualcuno (ce l'hanno tutti: build_npcs.gd, social()).
const VISIT_ACTION := &"visita"
## Quanto rende un'ora di chi non è del mestiere.
const UNSKILLED := 0.6
## Sotto questa età non si sale su un tetto: i bambini non danno una mano.
const MIN_AGE := 14
## Giorni entro cui chi ha detto di sì deve trovare il tempo.
const DEADLINE_DAYS := 3
## A che ora si lavora.
const FROM_HOUR := 8.0
const TO_HOUR := 18.0
## Quanto ci tiene chi ha promesso (peso della voce in agenda).
const IMPORTANCE := 0.6


static func goal_id(job: RenovationJob) -> StringName:
	return StringName(GOAL_PREFIX + String(job.id))


## Il lavoro di cui parla un obiettivo d'aiuto (&"" se l'obiettivo è un altro).
static func job_of(p_goal_id: StringName) -> StringName:
	var text := String(p_goal_id)
	return StringName(text.trim_prefix(GOAL_PREFIX)) if text.begins_with(GOAL_PREFIX) else &""


## Quanto rende un'ora di `npc_id` su `job`: chi è del mestiere quello che dice la
## scheda del lavoro, gli altri UNSKILLED.
static func factor(job: RenovationJob, npc_id: StringName) -> float:
	var skill := job.skill_of(npc_id)
	return skill if skill > 0.0 else UNSKILLED


## `npc_id` (di `age` anni; 0 = non si sa, vale da adulto) può dare una mano a `job`
## adesso: non è un bambino e al lavoro manca solo il lavoro.
static func can_help(job: RenovationJob, state: HouseState, npc_id: StringName, age: int = 0) -> bool:
	if npc_id == &"" or npc_id == AgentState.PLAYER_ID or (age > 0 and age < MIN_AGE):
		return false
	return RenovationRules.can_use_help(job, state)


## I lavori per cui adesso ha senso chiedere una mano, in ordine: prima quelli che da
## soli non si finiscono.
static func askable(catalog: RenovationCatalog, state: HouseState) -> Array[RenovationJob]:
	var out: Array[RenovationJob] = catalog.ordered().filter(func(j: RenovationJob) -> bool: return RenovationRules.can_use_help(j, state))
	var owed := out.filter(func(j: RenovationJob) -> bool: return RenovationRules.help_owed(j, state) > RenovationRules.EPS)
	return owed + out.filter(func(j: RenovationJob) -> bool: return not owed.has(j))


## I lavori per cui il giocatore può chiedere una mano a `npc_id` adesso: i primi
## `limit` di askable() per cui lui può darla. Sono le righe "Mi darebbe una mano…?"
## che compaiono tra le chiacchiere (WorldHouse.refresh_favours).
static func offered(catalog: RenovationCatalog, state: HouseState, npc_id: StringName, age: int = 0, limit: int = 2) -> Array[RenovationJob]:
	var out: Array[RenovationJob] = []
	for job in askable(catalog, state):
		if out.size() >= limit:
			break
		if can_help(job, state, npc_id, age):
			out.append(job)
	return out


## Il favore da chiedere: un obiettivo con un passo solo, a casa del giocatore. Si dà
## con NpcMind.give_goal() e poi `goal.about = AgentState.PLAYER_ID`, come gli altri
## favori (GoalTalk); a obiettivo riuscito le ore si contano con credit().
static func favour(job: RenovationJob) -> GoalDefinition:
	var step := GoalStep.create("Dare una mano al forestiero: %s" % _lower_first(job.label), VISIT_ACTION,
		job.help_session, FROM_HOUR, TO_HOUR, job.help_session)
	step.at_place = HOUSE_PLACE
	var def := GoalDefinition.create(goal_id(job), "Una mano al forestiero: %s" % _lower_first(job.label), [step], DEADLINE_DAYS, IMPORTANCE)
	def.ask_text = job.ask_help
	def.min_rapport = job.help_rapport
	def.reward_mood = 6.0
	def.fail_mood = -4.0
	return def


## L'obiettivo d'aiuto di `npc_id` è riuscito: le sue ore entrano nel lavoro.
## Restituisce le ore che il suo aiuto è valso (0 se nel frattempo non serviva più).
static func credit(job: RenovationJob, state: HouseState, npc_id: StringName, now: float) -> float:
	return RenovationRules.add_help(job, state, npc_id, job.help_session, factor(job, npc_id), now)


static func _lower_first(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)
