class_name NpcMind
extends RefCounted
## Il cervello di un NPC: bisogni + soddisfazione + memoria + relazioni + decisione (Utility AI).
## Non conosce nodi né scene: si testa da solo (vedi tests/unit/).
## Il corpo (actors/npc/npc.gd) legge `current` e `current_target` e li esegue.

signal action_changed(action: NpcAction)
## Emesso da TalkAction: RumorBus lo usa per far passare le voci.
@warning_ignore("unused_signal")
signal talked_with(other_id: StringName)
## Un impegno dell'agenda si è chiuso: `entry` è la voce (vedi Agenda), con l'esito.
signal commitment_resolved(entry: Dictionary)
## Un obiettivo a medio termine è avanzato, riuscito o fallito (GoalBook.Event).
signal goal_changed(event: GoalBook.Event, goal: Goal)

## Ore di gioco per cui un NPC non riprova una porta che ha trovato chiusa.
const SHUT_OUT_HOURS := 3.0
## Ore di gioco per cui non riprova un luogo che non è riuscito a raggiungere (strada bloccata).
const BLOCKED_PATH_HOURS := 1.0
## Ore di gioco oltre la durata dopo cui un'azione viene abbandonata (es. NPC bloccato).
const GIVE_UP_EXTRA_HOURS := 3.0
## Stesse soglie dell'AgentState, tenute qui per chi le leggeva dalla mente.
const SATISFACTION_RATE := AgentState.SATISFACTION_RATE
const CRITICAL_NEED := AgentState.CRITICAL_NEED
## Sotto questa soglia un bisogno può interrompere un'azione lunga che non lo soddisfa.
const URGENT_NEED := 15.0
## Nella scelta pesata entrano solo le azioni con almeno questa frazione del punteggio migliore.
const PICK_WITHIN := 0.5
## Mentre dorme i bisogni calano più piano (di notte non si ha fame né sete come di giorno).
const SLEEP_DECAY := 0.4
## Con un bisogno urgente, l'azione che lo soddisfa vale questo tanto in più
## dell'impegno che chiama: prima si beve, poi si torna all'impegno.
const URGENT_OVER_COMMITMENT := 2.5
## Sotto questa soglia un bisogno è trascurato: passa davanti agli impegni da poco.
const NEGLECTED_NEED := 40.0
const MIN_RELIEF := 10.0
## Sopra questa energia non si mette a letto solo perché è l'ora.
const RESTED_ENERGY := 85.0
## Ore di sonno dopo cui un impegno lo sveglia (prima no: dormire non si interrompe).
const MIN_SLEEP_HOURS := 5.0
## Punti di "scopo" per un impegno di importanza 1 rispettato o saltato.
const PURPOSE_RESPECTED := 6.0
const PURPOSE_MISSED := -10.0

var npc_id: StringName
var display_name: String
var home_place: StringName
var personality: Personality
## La parte comune col giocatore: id, inventario, bisogni e soddisfazione
## (vedi AgentState). Una mente creata a mano nei test ne ha una vuota.
var agent: AgentState = AgentState.create(&"")
## Bisogni e soddisfazione stanno nell'AgentState (R2): qui restano due
## scorciatoie, così `mind.needs` e `mind.satisfaction` continuano a funzionare.
var needs: Dictionary:           # StringName -> Need
	get:
		return agent.needs
	set(value):
		agent.needs = value
var satisfaction: float:
	get:
		return agent.satisfaction
	set(value):
		agent.satisfaction = value
var memory := MemoryStore.new()
var relationships: Dictionary = {}   # StringName -> Relationship
var actions: Array[NpcAction] = []
var secrets: Array[Secret] = []
var phrase_book: PhraseBook
## La sua casa (dispensa, luci, porta). WorldState la registra in `households`.
var household: Household
## Chiavi sparite di cui si è già accorto (uid -> true): vedi LockRules.newly_noticed().
var noticed_missing_keys: Dictionary = {}
## Di chi si è accorto e quanto (id -> Awareness): vedi sim/perception/.
var awareness: Dictionary = {}
## Furti di cui non si è ancora accorto: uid -> {hour, item, suspect} (TheftRules).
var stolen_items: Dictionary = {}
## Chi ha bussato alla sua porta: id -> ora di gioco (VisitRules).
var knocks: Dictionary = {}
## Chi ha fatto entrare in casa: id -> fino a che ora di gioco è suo ospite.
var guests: Dictionary = {}

## Impegni fissi (modelli condivisi, non si modificano) e agenda viva di questi giorni.
var schedule: Array[Commitment] = []
var agenda := Agenda.new()
var _now := 0.0                      # ore di gioco totali all'ultimo tick
## Obiettivi a medio termine (giorni o settimane): i loro passi entrano in agenda.
var goals := GoalBook.new()
## Lo scopo di vita, a parole (lungo termine: per ora solo raccontato).
var life_goal := ""
var _first_goals: Array[StringName] = []  # da cominciare al primo tick

var current: NpcAction
var current_target: StringName = &""  # luogo scelto per l'azione corrente
var current_elapsed: float = 0.0     # ore passate sul posto
var current_total: float = 0.0       # ore dall'inizio, viaggio compreso
## other_id -> ora di gioco (totale) dell'ultima chiacchierata (vedi TalkAction).
var last_talk_with: Dictionary = {}
## place_id -> ora di gioco (totale) in cui ha trovato la porta chiusa (vedi door_blocked()).
var shut_out_at: Dictionary = {}
## Quante volte ha dovuto rinunciare a una meta perché la strada era bloccata (debug e test).
var blocked_paths := 0
## place_id -> ore di gioco fino a cui non riprova ad andarci (strada bloccata).
var blocked_until: Dictionary = {}
var _started := false                # NpcAction.start() già chiamata per l'azione corrente
## Ultimi punteggi calcolati (per la modalità debug).
var last_scores: Dictionary = {}     # StringName -> float
## Ora di gioco (totale) dell'ultima volta che ha parlato col giocatore; -1 = mai.
var last_player_talk: float = -1.0
## Ora di gioco (totale) dell'ultimo aumento di affetto verso il giocatore
## dovuto a una chiacchierata; -1 = mai (vedi PlayerTalk.gain_affection()).
var last_player_affection_gain: float = -1.0
var recent_lines: Array[StringName] = []
## Cosa ha già detto al giocatore, per argomento (vedi DialogueTopic):
## topic_id -> {"level": 0..3, "asks": volte che è stato chiesto, "lied": bool}
var topic_progress: Dictionary = {}


## Crea una mente viva da una scheda. Duplica le risorse: due NPC non
## condividono mai lo stesso Need.
static func from_definition(def: NpcDefinition) -> NpcMind:
	var mind := NpcMind.new()
	mind.npc_id = def.id
	mind.display_name = def.display_name
	mind.home_place = def.home_place
	mind.agent = AgentState.create(def.id)
	mind.personality = def.personality.duplicate() if def.personality else Personality.new()
	for n in def.needs:
		var copy: Need = n.duplicate()
		mind.needs[copy.id] = copy
	mind.satisfaction = mind.satisfaction_target()
	mind.actions = def.actions.duplicate()
	mind.schedule = def.schedule.duplicate()
	mind.life_goal = def.life_goal
	for g in def.goals:
		mind.goals.learn(g)
		if g != null and g.starts_active:
			mind._first_goals.append(g.id)
	for s in def.secrets:
		mind.secrets.append(s.duplicate())
	for other: Variant in def.initial_relationships:
		var v: Vector2 = def.initial_relationships[other]
		mind.relationships[StringName(other)] = Relationship.create(v.x, v.y)
	mind.phrase_book = def.phrase_book
	if def.home_place != &"":
		mind.household = Household.create(def.home_place, def.id, def.key_habit, def.spare_key_spot, def.pantry_start)
	return mind


## Affetto verso `other_id` senza creare la relazione se non c'è (per leggere soltanto).
func affection_for(other_id: StringName) -> float:
	var r: Relationship = relationships.get(other_id)
	return r.affection if r != null else 0.0


## Fiducia verso `other_id` senza creare la relazione se non c'è (per leggere soltanto).
func trust_for(other_id: StringName) -> float:
	var r: Relationship = relationships.get(other_id)
	return r.trust if r != null else 0.0


## Il segreto con questo id, o null.
func secret(secret_id: StringName) -> Secret:
	for s in secrets:
		if s.id == secret_id:
			return s
	return null


## Lo stato di un argomento col giocatore (creato vuoto la prima volta).
func topic_state(topic_id: StringName) -> Dictionary:
	if not topic_progress.has(topic_id):
		topic_progress[topic_id] = {"level": 0, "asks": 0, "lied": false}
	return topic_progress[topic_id]


## Quanto si è accorto di `other_id` (creato se non c'è: si chiama solo quando lo percepisce).
func awareness_of(other_id: StringName) -> Awareness:
	if not awareness.has(other_id):
		awareness[other_id] = Awareness.create(other_id)
	return awareness[other_id]


## Grado di ostilità verso `other_id` (Hostility.Level), senza creare la relazione.
func hostility_toward(other_id: StringName) -> Hostility.Level:
	var r: Relationship = relationships.get(other_id)
	return r.hostility as Hostility.Level if r != null else Hostility.Level.NONE


## La relazione verso `other_id`, creata se non c'è: va usata solo per MODIFICARLA.
## Per leggere ci sono affection_for(), trust_for() e hostility_toward().
func relationship_with(other_id: StringName) -> Relationship:
	if not relationships.has(other_id):
		relationships[other_id] = Relationship.create(0.0, 0.0)
	return relationships[other_id]


## Bersaglio dell'umore, fattore e bisogno più basso: li calcola l'AgentState.
func satisfaction_target() -> float:
	return agent.satisfaction_target()


func satisfaction_factor() -> float:
	return agent.satisfaction_factor()


func lowest_need() -> Need:
	return agent.lowest_need()


## Il corpo ha trovato chiusa la porta del luogo dove stava andando: rinuncia,
## non ci riprova per SHUT_OUT_HOURS e sceglie subito qualcos'altro.
func door_blocked(ctx: WorldContext) -> void:
	if current_target == &"":
		return
	shut_out_at[current_target] = ctx.total_hours()
	_set_current(choose_action(ctx), ctx)


## Il corpo non riesce a raggiungere la meta (strada bloccata, ha già provato a
## tornare indietro e a chiedere aiuto): rinuncia, lascia perdere quel luogo per
## BLOCKED_PATH_HOURS e sceglie altro. Senza meta non cambia niente.
func path_blocked(ctx: WorldContext) -> void:
	if current_target == &"":
		return
	blocked_paths += 1
	blocked_until[current_target] = ctx.total_hours() + BLOCKED_PATH_HOURS
	_set_current(choose_action(ctx), ctx)


func is_shut_out_of(place: StringName, now: float) -> bool:
	if blocked_until.has(place) and now < float(blocked_until[place]):
		return true
	return shut_out_at.has(place) and now - float(shut_out_at[place]) < SHUT_OUT_HOURS


## Dorme adesso (azione in corso con l'animazione del sonno, già iniziata sul posto).
func is_asleep() -> bool:
	return current != null and _started and current.animation == &"dormire"


## Un "tick cognitivo": percepire/ricordare/valutare/scegliere/agire.
func tick(delta_hours: float, ctx: WorldContext) -> void:
	_now = ctx.total_hours()
	agenda.plan_day(ctx.day, schedule, personality.impulsivity if personality != null else 0.0, ctx.rng, _now)
	for id in _first_goals:
		goals.start(id, ctx.day)
	_first_goals.clear()
	_apply_goal_events(goals.plan(agenda, agent.inventory, _now), ctx)
	var decay_hours := delta_hours * (SLEEP_DECAY if is_asleep() else 1.0)
	agent.decay_needs(decay_hours, personality)
	memory.decay(delta_hours)
	for r: Relationship in relationships.values():
		r.drift_to_baseline(delta_hours)
		Hostility.tick(r, delta_hours)
	if household != null:
		household.cool_down(delta_hours)

	if current != null:
		current_total += delta_hours
		if ctx.is_at(npc_id, current_target):
			if not _started:
				_started = true
				current.start(self, ctx)
			current_elapsed += delta_hours
			current.perform(self, delta_hours, ctx)
			agenda.note_progress(current.id, _now, delta_hours)

	_close_commitments(ctx)
	agent.update_satisfaction(delta_hours)

	if _current_is_finished():
		_set_current(choose_action(ctx), ctx)
	elif current.interruptible:
		_interrupt_for_urgent_need(ctx)
		_interrupt_for_commitment(ctx)
	elif is_asleep() and current_elapsed >= MIN_SLEEP_HOURS:
		_interrupt_for_commitment(ctx)  # la sveglia: ha dormito abbastanza e c'è da fare


## Il prossimo impegno aperto, per il pannello di debug ("12:30 Pranzo"), o "".
func next_commitment() -> String:
	return agenda.next_text(_now)


## L'agenda riga per riga, con gli esiti (per il pannello di debug).
func agenda_lines() -> PackedStringArray:
	return agenda.lines(_now)


## Chiude gli impegni scaduti o fatti: l'esito tocca l'umore e il bisogno di scopo,
## e un impegno saltato diventa un ricordo (materia per frasi e voci).
func _close_commitments(ctx: WorldContext) -> void:
	for e in agenda.resolve(_now):
		var importance: float = e["importance"]
		agent.add_mood(Agenda.mood_effect(e))
		var purpose: Need = needs.get(&"scopo")
		if purpose != null:
			if e["outcome"] == "RESPECTED":
				purpose.satisfy(PURPOSE_RESPECTED * importance)
			elif e["outcome"] == "MISSED":
				purpose.value = maxf(purpose.value + PURPOSE_MISSED * importance, 0.0)
		if e["outcome"] == "MISSED":
			var m := Memory.new()
			m.id = StringName("%s_missed_%s_%d" % [npc_id, e["id"], int(e["day"])])
			m.subject = npc_id
			m.verb = &"missed"
			m.object = StringName(e["id"])
			m.place = ctx.place_of(npc_id)
			m.game_time = _now
			m.emotional_weight = -40.0 * importance
			memory.add(m)
		commitment_resolved.emit(e)
		_apply_goal_events(goals.on_resolved(e), ctx)


## Dà all'NPC un obiettivo che conosce (o gli insegna `def` e lo comincia): per gli
## eventi del Director e, più avanti, i favori chiesti dal giocatore. Null se non può.
func give_goal(def: GoalDefinition, day: int) -> Goal:
	goals.learn(def)
	return goals.start(def.id, day) if def != null else null


## I suoi obiettivi aperti a parole, per il pannello di debug e le frasi.
func goal_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for g in goals.open_goals():
		out.append(goals.text(g))
	return out


## Un obiettivo riuscito o fallito tocca l'umore e resta come ricordo.
func _apply_goal_events(events: Array, ctx: WorldContext) -> void:
	for ev: Array in events:
		var goal: Goal = ev[1]
		var def: GoalDefinition = goals.definitions[goal.goal_id]
		if ev[0] != GoalBook.Event.STEP_DONE:
			var achieved: bool = ev[0] == GoalBook.Event.ACHIEVED
			agent.add_mood(def.reward_mood if achieved else def.fail_mood)
			var m := Memory.new()
			m.id = StringName("%s_goal_%s_%d" % [npc_id, goal.goal_id, ctx.day])
			m.subject = npc_id
			m.verb = &"achieved" if achieved else &"gave_up_on"
			m.object = goal.goal_id
			m.game_time = _now
			m.emotional_weight = 50.0 if achieved else -50.0
			memory.add(m)
		goal_changed.emit(ev[0], goal)


## L'ora di un impegno è arrivata mentre fa altro: lascia lì e ci va (se quello
## che sta facendo si può interrompere e non è la risposta a un bisogno urgente).
func _interrupt_for_commitment(ctx: WorldContext) -> void:
	if current == null:
		return
	var due := agenda.due(_now)
	if due.is_empty() or (due["actions"] as Array).has(String(current.id)):
		return
	if _started and current.duration_hours - current_elapsed < 0.5:
		return  # le azioni brevi si finiscono
	var urgent := lowest_need()
	if urgent != null and urgent.value < URGENT_NEED and _really_satisfies(current, urgent.id):
		return
	var alternative := choose_action(ctx)
	if alternative != null and alternative != current and agenda.is_committed(alternative.id, _now):
		_set_current(alternative, ctx)


## Se un bisogno è diventato urgente e l'azione in corso non lo soddisfa,
## l'NPC molla tutto (es. smette di zappare l'orto perché muore di sete).
func _interrupt_for_urgent_need(ctx: WorldContext) -> void:
	if current.duration_hours - current_elapsed < 0.5:
		return  # le azioni brevi si finiscono
	var urgent := lowest_need()
	if urgent == null or urgent.value >= URGENT_NEED or _satisfies(current, urgent.id):
		return
	var alternative := choose_action(ctx)
	if alternative != null and _satisfies(alternative, urgent.id):
		_set_current(alternative, ctx)


## Vero se `action` è dormire e non ha sonno: l'ora di andare a letto non mette a
## dormire chi si è appena svegliato.
func _is_rested_for(action: NpcAction) -> bool:
	var energy: Need = needs.get(&"energia")
	return action.animation == &"dormire" and energy != null and energy.value > RESTED_ENERGY


## Come _satisfies(), ma solo se lo fa sul serio (almeno MIN_RELIEF punti l'ora):
## stare seduti non è la risposta al sonno.
static func _really_satisfies(action: NpcAction, need_id: StringName) -> bool:
	for key: Variant in action.satisfies:
		if StringName(key) == need_id:
			return float(action.satisfies[key]) >= MIN_RELIEF
	return false


static func _satisfies(action: NpcAction, need_id: StringName) -> bool:
	for key: Variant in action.satisfies:
		if StringName(key) == need_id:
			return true
	return false


func _current_is_finished() -> bool:
	if current == null:
		return true
	return current_elapsed >= current.duration_hours \
		or current_total >= current.duration_hours + GIVE_UP_EXTRA_HOURS


func _set_current(action: NpcAction, ctx: WorldContext) -> void:
	current = action
	current_target = action.choose_target(self, ctx) if action != null else &""
	current_elapsed = 0.0
	current_total = 0.0
	_started = false
	action_changed.emit(action)


## Punteggia tutte le azioni e sceglie con estrazione pesata tra le prime 3.
## L'agenda dà un punteggio alto all'azione di un impegno aperto (anche se "non ne
## ha voglia"); un bisogno urgente passa comunque davanti.
func choose_action(ctx: WorldContext) -> NpcAction:
	var now := ctx.total_hours()
	var scored: Array = []
	var top_committed := 0.0
	last_scores.clear()
	for a in actions:
		var s := a.score(self, ctx)
		var pull := agenda.pull(a.id, now)
		if pull > 0.0 and a.is_available(self, ctx) and not _is_rested_for(a):
			s = maxf(s, pull)
			top_committed = maxf(top_committed, s)
		last_scores[a.id] = s
		if s > 0.0:
			scored.append([s, a])
	if top_committed > 0.0:
		_let_urgent_need_win(scored, top_committed, now)
	if scored.is_empty():
		return null
	scored.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var best: float = scored[0][0]
	if agenda.is_committed((scored[0][1] as NpcAction).id, now):
		return scored[0][1]  # un impegno che vince non si tira a sorte
	var top := scored.slice(0, 3).filter(func(x: Array) -> bool: return x[0] >= best * PICK_WITHIN)
	return _weighted_pick(top, ctx.rng)


## Un bisogno basso passa davanti all'impegno che chiama: prima si mangia, poi si
## torna all'impegno. Quanto basso dipende da quanto l'impegno conta: per uno
## importante solo un bisogno urgente, per uno da poco basta un bisogno trascurato.
func _let_urgent_need_win(scored: Array, top_committed: float, now: float) -> void:
	var importance := clampf((top_committed - Agenda.PULL_BASE) / Agenda.PULL, 0.0, 1.0)
	var threshold := lerpf(NEGLECTED_NEED, URGENT_NEED, importance)
	var low: Array = needs.values().filter(func(n: Need) -> bool: return n.value < threshold)
	low.sort_custom(func(x: Need, y: Need) -> bool: return x.value < y.value)
	for need: Need in low:
		var best: Array = []
		for entry: Array in scored:
			var action: NpcAction = entry[1]
			if not _really_satisfies(action, need.id):
				continue
			if agenda.is_committed(action.id, now):
				if is_equal_approx(entry[0], top_committed):
					return  # l'impegno stesso ci pensa (ha sonno ed è ora di andare a letto)
				continue
			if best.is_empty() or entry[0] > best[0]:
				best = entry
		if best.is_empty():
			continue  # niente che lo soddisfi adesso: si guarda il bisogno dopo
		best[0] = maxf(best[0], top_committed * URGENT_OVER_COMMITMENT)
		last_scores[(best[1] as NpcAction).id] = best[0]
		return


static func _weighted_pick(candidates: Array, rng: RandomNumberGenerator) -> NpcAction:
	var total := 0.0
	for c: Array in candidates:
		total += c[0]
	var roll := rng.randf() * total
	for c: Array in candidates:
		roll -= c[0]
		if roll <= 0.0:
			return c[1]
	return candidates[-1][1]
