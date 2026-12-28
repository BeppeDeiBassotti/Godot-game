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
## - work_slice(): come work(), ma il tempo passa davvero (il cantiere, con E).
## - refresh_favours(): tiene tra i favori di ogni abitante (NpcMind.favours) le righe
##   "Mi darebbe una mano…?" dei lavori per cui adesso un aiuto serve: così la domanda
##   compare tra le chiacchiere come ogni altro favore (GoalTalk), con la sua
##   percentuale, senza una riga di dialogo scritta apposta.

## Quanti lavori al massimo si propongono insieme nel dialogo: i più urgenti.
const MAX_ASKED := 2
## La stufa di casa in WorldState.fixtures (il nome del nodo in world/paese.tscn).
const STOVE_ID := &"stufa_casa_giocatore"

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
	_refresh_mind(mind)


## Il giocatore posa al cantiere di `job_id` quello che ha addosso di utile.
## Restituisce cosa ha posato (item_id -> pezzi).
func deliver(job_id: StringName) -> Dictionary:
	var job := _job(job_id)
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	if job == null or player == null:
		return {}
	var moved := RenovationRules.deliver(job, _w.house, player.inventory, AgentState.PLAYER_ID, GameClock.time.total_hours)
	if not moved.is_empty():
		refresh_favours()
	return moved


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
	refresh_favours()
	return used


## Il giocatore lavora a `job_id` per un pezzo (RenovationView.WORK_SLICE) e quel tempo
## passa davvero: il paese vive l'ora fuori scena (WorldSkip) e fame, sete e sonno
## calano come quando si aspetta. Restituisce le ore lavorate.
func work_slice(job_id: StringName) -> float:
	var used := work(job_id, RenovationView.WORK_SLICE)
	if used > 0.0:
		_w.skipping.skip_to(GameClock.time.total_hours + used)
	return used


## L'attività di un mobile di casa del giocatore come rende adesso (HouseComfort): il letto
## sfondato riposa poco, l'acqua color ruggine disseta poco.
func adapted(action: NpcAction) -> NpcAction:
	return HouseComfort.adapted(action, _w.house_jobs, _w.house, _weather())


## Il giocatore si alza dal letto di casa dopo `hours` ore. Restituisce come si sveglia.
func wake_up(hours: float) -> String:
	return HouseComfort.wake_up(_w.agents.get(AgentState.PLAYER_ID), hours, _w.house_jobs, _w.house, _weather())


## Le ore passate in casa con la stufa accesa fanno bene (da WorldState._tick_player).
func warm_up(player: AgentState, hours: float) -> void:
	if not _w.fixtures.is_lit(STOVE_ID, GameClock.time.total_hours):
		return
	var room: RoomInfo = _w.rooms.room_at(_w.player_position)
	if room != null and room.building == RenovationHelp.HOUSE_PLACE and not room.outdoor:
		HouseComfort.by_the_fire(player, hours, _w.house_jobs, _w.house)


func _weather() -> Weather.Kind:
	return Weather.for_day(GameClock.time.day())


## Rimette in pari i favori d'aiuto di tutti gli abitanti con lo stato dei lavori.
## Va chiamata quando lo stato cambia (lo fanno le funzioni qui sopra) e dopo un caricamento.
func refresh_favours() -> void:
	for mind: NpcMind in _w.minds.values():
		_refresh_mind(mind)


## I nomi da mostrare degli oggetti dei lavori (materiali e attrezzi): item_id -> nome.
func item_names() -> Dictionary:
	var out := {}
	for job in (_w.house_jobs as RenovationCatalog).ordered():
		for id: StringName in job.material_ids() + job.tools:
			if not out.has(id):
				var path := "%s%s.tres" % [ItemDefinition.ITEMS_DIR, id]
				var def := load(path) as ItemDefinition if ResourceLoader.exists(path) else null
				if def != null and def.display_name != "":
					out[id] = def.display_name
	return out


## I nomi degli abitanti che il giocatore conosce (gli altri non si nominano): npc_id -> nome.
func people_names() -> Dictionary:
	var out := {}
	var knowledge: PlayerKnowledge = _w.player_knowledge
	for mind: NpcMind in _w.minds.values():
		if knowledge != null and knowledge.knows_person(mind.npc_id):
			out[mind.npc_id] = mind.first_name()
	return out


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
		refresh_favours()


func _refresh_mind(mind: NpcMind) -> void:
	mind.favours = mind.favours.filter(func(d: GoalDefinition) -> bool:
		return d != null and RenovationHelp.job_of(d.id) == &"")
	for job in RenovationHelp.offered(_w.house_jobs, _w.house, mind.npc_id, mind.age, MAX_ASKED):
		mind.favours.append(_favour_of(job))


func _favour_of(job: RenovationJob) -> GoalDefinition:
	var id := RenovationHelp.goal_id(job)
	for def in _favours:
		if def.id == id:
			return def
	return null


func _job(job_id: StringName) -> RenovationJob:
	return (_w.house_jobs as RenovationCatalog).find(job_id) if job_id != &"" else null


## Un lavoro appena finito si annuncia una volta sola.
func _announce(job: RenovationJob, was_done: bool) -> void:
	if not was_done and (_w.house as HouseState).is_done(job.id):
		_w.house_job_done.emit(job.id)
