class_name WorldHouse
extends RefCounted
## Aiutante di WorldState (come WorldOrdinances): i lavori della casa della zia nel
## paese vivo (scheda 21). Collega le regole pure (RenovationRules, RenovationHelp), i
## dati (RenovationCatalog, in WorldState.house_jobs) e lo stato (HouseState, in
## WorldState.house) al giocatore e alle menti. Mobili del cantiere e dialoghi
## chiamano queste funzioni, non scrivono in HouseState per conto loro.
##
## - deliver(): il giocatore posa al cantiere i materiali che ha addosso.
## - work(): il giocatore lavora per un po' (con gli attrezzi addosso).
## - ask_help(): un abitante ha detto di sì: gli nasce l'obiettivo di venire.
## - on_goal(): l'obiettivo d'aiuto è riuscito, le sue ore entrano nel lavoro.

var _w: Node  # WorldState
## I favori d'aiuto, uno per lavoro: modelli condivisi da tutte le menti.
var _favours: Array[GoalDefinition] = []


func _init(world: Node) -> void:
	_w = world


## Ogni mente conosce i favori d'aiuto fin dalla nascita: così un aiuto promesso
## sopravvive a un salvataggio (i modelli degli obiettivi non si salvano, si reimparano).
func teach(mind: NpcMind) -> void:
	if _favours.is_empty():
		for job in (_w.house_jobs as RenovationCatalog).ordered():
			_favours.append(RenovationHelp.favour(job))
	for def in _favours:
		mind.goals.learn(def)


## Il giocatore posa al cantiere di `job_id` quello che ha addosso di utile.
## Restituisce cosa ha posato (item_id -> pezzi).
func deliver(job_id: StringName) -> Dictionary:
	var job := _job(job_id)
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	if job == null or player == null:
		return {}
	return RenovationRules.deliver(job, _w.house, player.inventory, AgentState.PLAYER_ID, GameClock.time.total_hours)


## Il giocatore lavora a `job_id` per `hours` ore di gioco. Restituisce le ore andate
## davvero nel lavoro; a lavoro finito emette WorldState.house_job_done.
func work(job_id: StringName, hours: float) -> float:
	var job := _job(job_id)
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	if job == null or player == null:
		return 0.0
	var was_done: bool = _w.house.is_done(job.id)
	var used := RenovationRules.work(job, _w.house, player.inventory, hours, GameClock.time.total_hours)
	_announce(job, was_done)
	return used


## `mind` ha detto di sì a dare una mano per `job_id`: gli nasce l'obiettivo (un
## favore al giocatore). Null se non può (bambino, lavoro non pronto, troppi impegni).
func ask_help(mind: NpcMind, job_id: StringName) -> Goal:
	var job := _job(job_id)
	if job == null or mind == null or not RenovationHelp.can_help(job, _w.house, mind.npc_id, mind.age):
		return null
	teach(mind)
	var goal := mind.goals.start(RenovationHelp.goal_id(job), GameClock.time.day())
	if goal != null:
		goal.about = AgentState.PLAYER_ID
	return goal


## Da WorldState._on_goal_changed: se è un obiettivo d'aiuto alla casa ed è riuscito,
## le ore dell'abitante entrano nel lavoro. Riuscito o fallito, non c'è niente da
## ritirare: il favore è chiuso.
func on_goal(mind: NpcMind, event: GoalBook.Event, goal: Goal) -> void:
	var job := _job(RenovationHelp.job_of(goal.goal_id))
	if job == null or event not in [GoalBook.Event.ACHIEVED, GoalBook.Event.FAILED]:
		return
	goal.delivered = true
	if event == GoalBook.Event.ACHIEVED:
		var was_done: bool = _w.house.is_done(job.id)
		RenovationHelp.credit(job, _w.house, mind.npc_id, GameClock.time.total_hours)
		_announce(job, was_done)


func _job(job_id: StringName) -> RenovationJob:
	return (_w.house_jobs as RenovationCatalog).find(job_id) if job_id != &"" else null


## Un lavoro appena finito si annuncia una volta sola.
func _announce(job: RenovationJob, was_done: bool) -> void:
	if not was_done and (_w.house as HouseState).is_done(job.id):
		_w.house_job_done.emit(job.id)
