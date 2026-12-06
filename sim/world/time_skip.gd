class_name TimeSkip
extends RefCounted
## Il salto di tempo: il giocatore sceglie un'ora (menu di pausa) e il paese ci arriva
## vivendo le ore di mezzo "fuori scena", a passi di STEP_HOURS, con le sue regole di
## sempre (bisogni, agenda, obiettivi, sostanze, chiacchiere). Qui solo le regole pure;
## il giro sulle menti lo fa WorldSkip (autoload/world_skip.gd).
## Regole (docs/sistemi/vita_quotidiana.md, "Saltare il tempo"):
## - il tempo va solo in avanti: un'ora già passata oggi vuol dire domani a quell'ora;
## - fuori scena gli abitanti arrivano subito dove vanno (niente strada a piedi), così
##   gli impegni risultano fatti invece che saltati;
## - i bisogni del giocatore calano come se avesse aspettato, ma non sotto PLAYER_FLOOR
##   (un salto non fa male e non uccide: scelta dell'utente, 02/12/2026);
## - se salta il tempo sdraiato sul materasso (Esc mentre dorme) il giocatore dorme
##   per tutto il salto e il sonno risale (stessa regola del materasso, NeedRules.step);
##   in piedi tutti i bisogni calano (regola concordata con l'utente, 02/12/2026);
## - durante un salto non muore nessuno e nessuno si fa male (scelta dell'utente,
##   02/12/2026: è uno strumento da sviluppatore): l'orologio di chi è moribondo si
##   ferma, la salute non scende, fame, sete, veleni o sostanze non uccidono (keep_alive).

## Ampiezza di un passo della simulazione fuori scena (ore di gioco).
const STEP_HOURS := 0.25
## Salto più lungo che si può chiedere (ore).
const MAX_HOURS := 24.0
## Sotto questo valore i bisogni del giocatore non scendono durante un salto.
const PLAYER_FLOOR := 10.0
## Passo del selettore dell'ora nel menu (ore).
const PICK_STEP := 0.5
## La partita nuova: l'orologio nasce alle 7 (GameClock) e il menu iniziale fa passare
## il tempo fino all'ora scelta, così il paese ci arriva vivendo. Di base alle 9
## (scelta del giocatore, 05/12/2026); si può scegliere tra le 7 e le 20.
const CLOCK_START_HOUR := 7.0
const NEW_GAME_HOUR := 9.0
const NEW_GAME_LATEST := 20.0
## Velocità del gioco che si possono scegliere nel menu (1 = normale). Corre tutto,
## non solo l'orologio (GameClock.set_game_speed): gli abitanti camminano più in fretta
## e arrivano in tempo ai loro impegni. Oltre x8 la fisica costa troppo.
const SPEEDS: Array[float] = [1.0, 2.0, 4.0, 8.0]


## Le ore di gioco totali della prossima volta che il giorno arriva all'ora `hour`
## (0..24) dopo `now`: oggi se non è ancora passata, altrimenti domani. Mai indietro.
static func target_hours(now: float, hour: float) -> float:
	var day_start := floorf(now / 24.0) * 24.0
	var target := day_start + fposmod(hour, 24.0)
	if target <= now + 0.01:
		target += 24.0
	return target


## I momenti in cui si ferma la simulazione tra `from` (escluso) e `to` (compreso):
## un passo ogni STEP_HOURS, l'ultimo esattamente su `to`.
static func steps(from: float, to: float) -> Array[float]:
	var out: Array[float] = []
	var t := from
	while t + STEP_HOURS < to - 0.001:
		t += STEP_HOURS
		out.append(t)
	if to > from:
		out.append(to)
	return out


## Fuori scena nessuno cammina: chi ha una meta ci è già (gli abitanti a terra restano
## dove sono). Scrive il luogo di ognuno nel contesto del passo.
static func place_minds(ctx: WorldContext, minds: Dictionary) -> void:
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		if mind.current != null and mind.current_target != &"" and not mind.is_knocked_out():
			ctx.npc_places[id] = mind.current_target


## I bisogni del giocatore dopo un passo: non sotto PLAYER_FLOOR (o sotto quanto erano
## già, se erano più bassi: il salto non li fa salire da solo).
static func protect_player(agent: AgentState, before: Dictionary) -> void:
	for id: StringName in agent.needs:
		var need: Need = agent.needs[id]
		var floor_value := minf(PLAYER_FLOOR, float(before.get(id, PLAYER_FLOOR)))
		need.value = maxf(need.value, floor_value)


## Un passo del salto per il giocatore: i bisogni calano (o il sonno risale se `doing`
## è dormire sul materasso), le sostanze scorrono, ma il salto non fa male: niente
## sotto PLAYER_FLOOR, niente salute persa per fame o sete già a zero e niente
## incidenti della vescica (NeedRules.hardship) mentre il tempo passa da solo.
static func step_player(agent: AgentState, hours: float, doing: NpcAction, now: float) -> void:
	if agent == null or hours <= 0.0:
		return
	if agent.needs.is_empty():
		agent.needs = NeedRules.player_needs()
	var before := need_values(agent)
	var life := life_before(agent.condition)
	var accidents := agent.accidents
	NeedRules.step(agent, hours, doing)
	SubstanceRules.step(agent, hours, now)
	agent.condition.update(now)  # i veleni scorrono, ma keep_alive non li lascia uccidere
	protect_player(agent, before)
	keep_alive(agent.condition, life, hours)
	agent.accidents = accidents


## Com'era la vita di qualcuno prima di un passo del salto, da passare a keep_alive().
static func life_before(cond: AgentCondition) -> Dictionary:
	return {"health": cond.health, "dying_since": cond.dying_since, "dead": cond.is_dead()}


## Dopo un passo di `hours` ore: chi era vivo resta vivo, con la salute di prima o più,
## e se era moribondo il suo tempo non è passato (dying_since va avanti con il salto).
## Chi era già morto prima del salto resta morto.
static func keep_alive(cond: AgentCondition, before: Dictionary, hours: float) -> void:
	if bool(before.get("dead", false)):
		return
	if cond.is_dead():
		cond.cause_of_death = &""
		cond.killed_by = &""
	cond.health = maxf(cond.health, float(before.get("health", cond.health)))
	var dying_since := float(before.get("dying_since", -1.0))
	if dying_since >= 0.0:
		cond.dying_since = dying_since + hours


## I valori dei bisogni del giocatore (id -> valore), da passare a protect_player().
static func need_values(agent: AgentState) -> Dictionary:
	var out := {}
	for id: StringName in agent.needs:
		out[id] = (agent.needs[id] as Need).value
	return out


## "Mezzogiorno di domani", "07:30 di oggi": l'ora scelta a parole per il menu.
static func describe(now: float, target: float) -> String:
	var when := "oggi"
	var days := int(target / 24.0) - int(now / 24.0)
	if days == 1:
		when = "domani"
	elif days > 1:
		when = "fra %d giorni" % days
	return "%s di %s" % [Agenda.clock(target), when]


## La velocità dopo `current` nell'elenco SPEEDS (dopo l'ultima si torna a x1).
static func next_speed(current: float) -> float:
	for s in SPEEDS:
		if s > current + 0.01:
			return s
	return SPEEDS[0]


## L'ora di partenza scelta dopo `hour` spostata di `by` ore, tra l'alba dell'orologio
## e NEW_GAME_LATEST, girando in tondo.
static func shift_start_hour(hour: float, by: float) -> float:
	var span := NEW_GAME_LATEST - CLOCK_START_HOUR + 1.0
	return CLOCK_START_HOUR + fposmod(hour - CLOCK_START_HOUR + by, span)
