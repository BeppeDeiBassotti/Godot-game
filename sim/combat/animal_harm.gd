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


static func fact_verb(killed: bool) -> StringName:
	return VERB_KILLED if killed else VERB_HURT


static func fact_weight(killed: bool) -> float:
	return WEIGHT_KILLED if killed else WEIGHT_HURT


## Il padrone ha visto (o è lì): stima giù tramite il ricordo, ostilità su, umore giù.
## Restituisce il grado di ostilità che ne esce.
static func on_owner(owner: NpcMind, attacker_id: StringName, killed: bool) -> int:
	var rel := owner.relationship_with(attacker_id)
	Assault.set_level(rel, OWNER_LEVEL_KILLED if killed else OWNER_LEVEL_HURT)
	rel.trust = clampf(rel.trust - (40.0 if killed else 15.0), -100.0, 100.0)
	owner.agent.add_mood(OWNER_MOOD_KILLED if killed else OWNER_MOOD_HURT)
	return rel.hostility


## Il padrone torna a casa (o dove la bestia sta di casa) e trova che non c'è più:
## per ognuna che non sapeva morta ci sta male e ricorda "qualcuno ha ammazzato una
## mia bestia" (chi è stato non lo sa, se non l'ha visto). Restituisce i fatti da
## raccontare, uno per bestia (Memory con soggetto LockRules.SOMEONE).
## `place` = dove si trova adesso il padrone.
static func notice_dead(owner: NpcMind, registry: AnimalRegistry, place: StringName) -> Array[Memory]:
	var out: Array[Memory] = []
	if owner == null or owner.is_asleep() or owner.is_knocked_out() or place == &"":
		return out
	for id: StringName in registry.dead_unknown_to(owner.npc_id):
		if place != registry.home_of(id) and place != owner.home_place:
			continue
		registry.owner_learned(id)
		owner.agent.add_mood(OWNER_MOOD_KILLED)
		var m := Memory.new()
		m.subject = LockRules.SOMEONE
		m.verb = VERB_KILLED
		m.object = owner.npc_id
		m.place = place
		m.emotional_weight = WEIGHT_KILLED
		out.append(m)
	return out
