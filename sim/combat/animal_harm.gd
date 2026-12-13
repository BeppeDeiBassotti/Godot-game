class_name AnimalHarm
extends RefCounted
## Ferire o uccidere un animale con un padrone (Ginevra, il cane di Ottavio, il maiale
## di Ernesto), logica pura: è un fatto contro il padrone (oggetto del ricordo), che
## pesa sulla stima (MindMemory.JUDGED) e sul suo umore. Gli animali selvatici non
## sono di nessuno: non diventano fatti. Il corpo (actors/animal/animal.gd) chiama
## WorldState.report_animal_hit(), che usa queste regole.

const VERB_HURT := &"hurt_animal"
const VERB_KILLED := &"killed_animal"
const WEIGHT_HURT := -30.0
const WEIGHT_KILLED := -70.0
## Il padrone che vede ferire la sua bestia: grado di ostilità (ucciderla è peggio).
const OWNER_LEVEL_HURT := Hostility.Level.WARNING
const OWNER_LEVEL_KILLED := Hostility.Level.HOSTILE
## Umore tolto al padrone che lo viene a sapere.
const OWNER_MOOD_HURT := -10.0
const OWNER_MOOD_KILLED := -35.0
## Quello che il padrone grida a chi gli ha toccato la bestia, per grado di ostilità
## (situazioni del frasario, ripiego in LINES). Senza queste usciva la battuta dei furti
## ("Ridammelo subito"), perché l'ostilità da sola non dice da cosa nasce.
const SITUATIONS := {
	Hostility.Level.WARNING: &"bestia_avvertimento",
	Hostility.Level.HOSTILE: &"bestia_ostile",
	Hostility.Level.FLEEING: &"bestia_fuga",
}
const LINES := {
	&"bestia_avvertimento": "Ehi! Giù le mani dalla mia bestia!",
	&"bestia_ostile": "Le mie bestie non si toccano! Sparisci!",
	&"bestia_fuga": "Aiuto! Mi ammazza le bestie!",
}
## I fatti di roba: se l'ultimo torto è uno di questi, le parole sono quelle dei furti.
const THEFT_VERBS: Array[StringName] = [&"stole_from", &"stole", &"took_away", &"moved_thing", &"missing_item", &"carries_item_of"]


## La situazione da dire a `other` per questo grado, se l'ultimo torto che `owner` gli
## ha visto fare è aver toccato una sua bestia; &"" se ce l'ha con lui per altro.
static func situation_for(owner: NpcMind, other: StringName, level: Hostility.Level) -> StringName:
	if owner == null or not SITUATIONS.has(level):
		return &""
	var beast := -INF
	var theft := -INF
	for m: Memory in owner.memory.about(other):
		if (m.verb == VERB_HURT or m.verb == VERB_KILLED) and m.object == owner.npc_id:
			beast = maxf(beast, m.game_time)
		elif THEFT_VERBS.has(m.verb):
			theft = maxf(theft, m.game_time)
	return SITUATIONS[level] if beast > -INF and beast >= theft else &""


static func fact_verb(killed: bool) -> StringName:
	return VERB_KILLED if killed else VERB_HURT


static func fact_weight(killed: bool) -> float:
	return WEIGHT_KILLED if killed else WEIGHT_HURT


## Il padrone ha visto (o è lì): stima giù tramite il ricordo, ostilità su, umore giù.
## Restituisce il grado di ostilità che ne esce.
static func on_owner(owner: NpcMind, attacker_id: StringName, killed: bool, now := -1.0) -> int:
	var rel := owner.relationship_with(attacker_id)
	Assault.set_level(rel, OWNER_LEVEL_KILLED if killed else OWNER_LEVEL_HURT)
	rel.trust = clampf(rel.trust - (40.0 if killed else 15.0), -100.0, 100.0)
	owner.agent.add_mood(OWNER_MOOD_KILLED if killed else OWNER_MOOD_HURT)
	if killed and now >= 0.0:
		MoodRules.mourn(owner, now, &"bestia")
	return rel.hostility


## Il padrone torna a casa (o dove la bestia sta di casa) e trova che non c'è più:
## per ognuna che non sapeva morta ci sta male e ricorda "qualcuno ha ammazzato una
## mia bestia" (chi è stato non lo sa, se non l'ha visto). Restituisce i fatti da
## raccontare, uno per bestia (Memory con soggetto LockRules.SOMEONE).
## `place` = dove si trova adesso il padrone.
static func notice_dead(owner: NpcMind, registry: AnimalRegistry, place: StringName, now := -1.0) -> Array[Memory]:
	var out: Array[Memory] = []
	if owner == null or owner.is_asleep() or owner.is_knocked_out() or place == &"":
		return out
	for id: StringName in registry.dead_unknown_to(owner.npc_id):
		if place != registry.home_of(id) and place != owner.home_place:
			continue
		registry.owner_learned(id)
		owner.agent.add_mood(OWNER_MOOD_KILLED)
		if now >= 0.0:
			MoodRules.mourn(owner, now, &"bestia")
		var m := Memory.new()
		m.subject = LockRules.SOMEONE
		m.verb = VERB_KILLED
		m.object = owner.npc_id
		m.place = place
		m.about = id
		m.emotional_weight = WEIGHT_KILLED
		out.append(m)
	return out
