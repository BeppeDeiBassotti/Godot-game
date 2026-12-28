class_name Mortality
extends RefCounted
## Regole pure di moribondi, soccorso e morte (scheda 2, C4; decisione dell'utente
## del 30/11/2026: la morte degli NPC è permanente, con soccorso).
##
## Chi è a terra moribondo (AgentCondition.dying_since) muore se nessuno lo soccorre
## entro CombatRules.DYING_HOURS. Lo soccorre chi lo vede da vicino e gli vuole
## abbastanza bene, o è abbastanza retto da aiutare chiunque, purché non abbia paura
## di chi l'ha ridotto così. Le chiama solo WorldState (rescue(), kill()): la porta
## unica della morte.

## Verbi dei ricordi e loro peso. `killed` e `nearly_killed` sono i fatti del colpo
## (al posto di `hit` / `knocked_out`), `saved` è il soccorso, `died` la notizia.
const VERB_NEARLY_KILLED := &"nearly_killed"
const VERB_KILLED := &"killed"
const VERB_SAVED := &"saved"
const VERB_DIED := &"died"
const WEIGHT := {
	&"nearly_killed": -90.0,
	&"killed": -100.0,
	&"saved": 60.0,
	&"died": -40.0,
}
## Metri entro cui un abitante vede chi è a terra (e accorre).
const SEE_DISTANCE := 28.0
## Stima minima verso il moribondo per soccorrerlo; chi è molto retto aiuta anche chi
## non stima (fino a MORAL_REGARD in meno).
const RESCUE_REGARD := -10.0
const MORAL_FROM := 60.0
const MORAL_REGARD := 40.0
## Metri: chi ha paura di chi ha colpito non si avvicina se è ancora lì vicino.
const AFRAID_DISTANCE := 18.0
## Lutto: umore perso per ogni punto di stima verso il morto (e un minimo per tutti).
const GRIEF_PER_REGARD := 0.45
const GRIEF_MIN := 6.0
const GRIEF_MAX := 45.0
## Dolore da cui è in lutto (MoodRules.MOURNING): circa stima 40 in su.
const MOURN_GRIEF := 24.0
## Gratitudine di chi è stato soccorso.
const SAVED_AFFECTION := 30.0
const SAVED_TRUST := 25.0
const RESCUER_MOOD := 8.0

## Battute di ripiego (situazioni di frasario facoltative).
const LINES := {
	&"soccorso_corre": "Oddio! Tieni duro, arrivo!",
	&"soccorso_fatto": "Respira... ecco, così. Non muoverti.",
	&"morto_trovato": "No... no, non è possibile...",
}


## Il fatto di un colpo secondo com'è finito (CombatRules.Outcome). Sparare a qualcuno
## (`gun`) è tentato omicidio anche se non è finito a terra.
static func fact_verb(outcome: CombatRules.Outcome, gun := false) -> StringName:
	match outcome:
		CombatRules.Outcome.DEAD: return VERB_KILLED
		CombatRules.Outcome.DYING: return VERB_NEARLY_KILLED
	if gun:
		return VERB_NEARLY_KILLED
	if outcome == CombatRules.Outcome.KNOCKED_OUT:
		return Assault.VERB_KNOCKED_OUT
	return Assault.VERB_HIT


static func fact_weight(outcome: CombatRules.Outcome, gun := false) -> float:
	if gun and outcome != CombatRules.Outcome.DEAD:
		return WEIGHT[VERB_NEARLY_KILLED]
	match outcome:
		CombatRules.Outcome.DEAD: return WEIGHT[VERB_KILLED]
		CombatRules.Outcome.DYING: return WEIGHT[VERB_NEARLY_KILLED]
		CombatRules.Outcome.KNOCKED_OUT: return Assault.KNOCKED_OUT_WEIGHT
	return Assault.HIT_WEIGHT


## Il medico (Medicine.is_doctor) soccorre anche chi stima poco, e passa davanti agli
## altri: di tanto si abbassa la stima che gli serve, e di tanto cresce la sua voglia.
const DOCTOR_EASE := 40.0
const DOCTOR_FIRST := 30.0

## Quanto `mind` ha voglia di soccorrere `victim_id` (−INF = non lo fa).
## `dist` = metri dal moribondo, `attacker_dist` = metri tra chi ha colpito e il
## moribondo (INF se non c'è o non si sa).
## `told`: gliel'hanno gridato (allarme di paese): lo sa anche se da lì non lo vede.
static func will_to_rescue(mind: NpcMind, victim_id: StringName, attacker_id: StringName, dist: float, attacker_dist: float, told := false) -> float:
	if mind == null or mind.npc_id == victim_id or mind.npc_id == attacker_id:
		return -INF
	if mind.is_asleep() or mind.is_knocked_out() or (dist > SEE_DISTANCE and not told):
		return -INF
	if Hostility.rank(mind.hostility_toward(victim_id)) >= Hostility.rank(Hostility.Level.HOSTILE):
		return -INF
	if attacker_id != &"" and attacker_dist < AFRAID_DISTANCE and mind.hostility_toward(attacker_id) == Hostility.Level.FLEEING:
		return -INF
	var regard := mind.regard_for(victim_id)
	var morality := mind.personality.morality if mind.personality != null else 50.0
	var need := RESCUE_REGARD - (MORAL_REGARD * clampf((morality - MORAL_FROM) / (100.0 - MORAL_FROM), 0.0, 1.0))
	need -= CharacterTraits.help_ease(mind.personality).y
	var doctor := Medicine.is_doctor(mind)
	if doctor:
		need -= DOCTOR_EASE  # il medico soccorre anche chi stima poco: è il suo mestiere
	if regard < need:
		return -INF
	return regard - need - dist + (DOCTOR_FIRST if doctor else 0.0)


## Chi va a soccorrere `victim_id`: il più volenteroso tra quelli che lo vedono, o &"".
## `positions` = id -> posizione degli abitanti (WorldState.npc_positions).
## `told`: chi sa del ferito perché gliel'hanno gridato o riferito (AlarmBook.informed_of).
static func rescuer_for(minds: Dictionary, victim_id: StringName, attacker_id: StringName, positions: Dictionary, victim_pos: Vector3, attacker_pos: Variant = null, told: Array[StringName] = []) -> StringName:
	var attacker_dist := INF
	if attacker_pos is Vector3:
		attacker_dist = (attacker_pos as Vector3).distance_to(victim_pos)
	var best := &""
	var best_will := -INF
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		if not positions.has(id) or mind.rescuing != &"":
			continue
		var will := will_to_rescue(mind, victim_id, attacker_id, (positions[id] as Vector3).distance_to(victim_pos), attacker_dist, told.has(id))
		if will > best_will:
			best_will = will
			best = id
	return best


## `victim` è stato soccorso da `rescuer_id` (un abitante o il giocatore): gli è
## grato. Il ricordo `saved` arriva con il fatto (RumorBus) che WorldState racconta.
static func on_rescued(victim: NpcMind, rescuer: NpcMind, rescuer_id: StringName) -> void:
	if victim != null and rescuer_id != &"":
		victim.relationship_with(rescuer_id).adjust_lasting(SAVED_AFFECTION, SAVED_TRUST)
		if Hostility.rank(victim.hostility_toward(rescuer_id)) > Hostility.rank(Hostility.Level.NONE):
			var rel := victim.relationship_with(rescuer_id)
			rel.hostility = Hostility.Level.NONE
			rel.hostility_hours_left = 0.0
	if rescuer != null:
		rescuer.agent.add_mood(RESCUER_MOOD)
		rescuer.rescuing = &""


## Il lutto: quanto umore perde `mind` per la morte di `dead_id`.
static func grief(mind: NpcMind, dead_id: StringName) -> float:
	return clampf(GRIEF_MIN + maxf(mind.regard_for(dead_id), 0.0) * GRIEF_PER_REGARD, GRIEF_MIN, GRIEF_MAX)


## `dead_id` è morto: chi resta ci sta male e lascia perdere quello che aveva in
## programma con lui (obiettivi, intenzioni, serate, soccorsi).
static func on_death(minds: Dictionary, dead_id: StringName, now := -1.0) -> void:
	for id: StringName in minds:
		var mind: NpcMind = minds[id]
		if id == dead_id:
			continue
		var g := grief(mind, dead_id)
		mind.agent.add_mood(-g)
		if g >= MOURN_GRIEF and now >= 0.0:
			MoodRules.mourn(mind, now, &"morti")  # chi gli voleva bene è in lutto
		forget_plans(mind, dead_id)


## Toglie dai piani di `mind` tutto quello che riguardava `dead_id`.
static func forget_plans(mind: NpcMind, dead_id: StringName) -> void:
	if mind.rescuing == dead_id:
		mind.rescuing = &""
	for g: Goal in mind.goals.goals.duplicate():
		if g.about == dead_id:
			mind.goals.drop(g, mind.agenda)
	mind.intentions.held = mind.intentions.held.filter(func(i: Intention) -> bool: return i.toward != dead_id)
	var kept: Array[Dictionary] = []
	for e: Dictionary in mind.agenda.entries:
		if String(e.get("with", "")) == String(dead_id) and e.get("outcome", "") == "PENDING":
			continue
		if e.has("group"):
			e["group"] = (e["group"] as Array).filter(func(x: Variant) -> bool: return String(x) != String(dead_id))
		kept.append(e)
	mind.agenda.entries = kept
