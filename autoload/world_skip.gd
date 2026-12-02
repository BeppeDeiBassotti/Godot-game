class_name WorldSkip
extends RefCounted
## Aiutante di WorldState per il salto di tempo (come WorldCombat e WorldSave): porta
## l'orologio all'ora scelta facendo vivere al paese le ore di mezzo fuori scena, a
## passi di TimeSkip.STEP_HOURS. Le regole stanno in sim/world/time_skip.gd; qui solo
## il giro sulle menti e sul giocatore. A salto finito GameClock emette `time_skipped`
## e i corpi degli abitanti ricompaiono dove sono le loro menti (Npc._on_time_skipped).

var _w: Node  # WorldState
## L'ultimo salto, per il pannello F3: {from, to, ms} (vuoto = nessuno).
var last: Dictionary = {}


func _init(world: Node) -> void:
	_w = world


## Salta alla prossima volta che il giorno arriva all'ora `hour` (0..24). Restituisce
## le ore saltate (0 se non c'è niente da fare).
func skip_to_hour(hour: float) -> float:
	var now: float = GameClock.time.total_hours
	return skip_to(TimeSkip.target_hours(now, hour))


## Salta fino alle ore di gioco totali `target` (solo in avanti, al massimo un giorno).
func skip_to(target: float) -> float:
	var from: float = GameClock.time.total_hours
	target = minf(target, from + TimeSkip.MAX_HOURS)
	if target <= from:
		return 0.0
	var started := Time.get_ticks_msec()
	var from_day := GameClock.time.day()
	var from_hour := GameClock.time.hour_int()
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	var last_t := from
	for t in TimeSkip.steps(from, target):
		GameClock.time.total_hours = t
		_step_minds(t)
		_step_player(player, t - last_t, t)
		last_t = t
	_w.forget_runtime()
	last = {"from": from, "to": target, "ms": Time.get_ticks_msec() - started}
	GameClock.after_skip(from_day, from_hour, target - from)
	return target - from


## Un passo per ogni mente viva: chi ha una meta ci è già (TimeSkip.place_minds), poi
## il tick di sempre e le stesse conseguenze del tick in scena (case, botteghe).
func _step_minds(now: float) -> void:
	var minds: Dictionary = _w.minds
	var ctx: WorldContext = _w.make_context()
	TimeSkip.place_minds(ctx, minds)
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		if mind.is_dead():
			continue
		var last_tick: float = _w._last_tick_hours.get(id, now)
		_w._last_tick_hours[id] = now
		mind.tick(now - last_tick, ctx)
		if mind.current != null and mind.current_target != &"" and not mind.is_knocked_out():
			ctx.npc_places[id] = mind.current_target
		_w.npc_places[id] = ctx.npc_places.get(id, &"")
		_w._update_household(mind)
	_w._update_shops()


## I bisogni del giocatore in un passo: calano come se aspettasse (dorme se il salto
## l'ha preso sdraiato sul materasso), ma non sotto TimeSkip.PLAYER_FLOOR.
func _step_player(player: AgentState, hours: float, now: float) -> void:
	if player == null or hours <= 0.0:
		return
	if player.needs.is_empty():
		player.needs = NeedRules.player_needs()
	var before := TimeSkip.need_values(player)
	NeedRules.step(player, hours, _w.player_doing)
	SubstanceRules.step(player, hours, now)
	TimeSkip.protect_player(player, before)
	_w._player_last_hours = now
