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
## Ammazzare una bestia del paese che non è di nessuno (il gatto della piazza).
const WEIGHT_STRAY := -40.0
## Il padrone che vede ferire la sua bestia: grado di ostilità (ucciderla è peggio).
const OWNER_LEVEL_HURT := Hostility.Level.WARNING
const OWNER_LEVEL_KILLED := Hostility.Level.HOSTILE
## Umore tolto al padrone che lo viene a sapere.
const OWNER_MOOD_HURT := -10.0
const OWNER_MOOD_KILLED := -35.0
## Una bestia colpita guaisce (stimolo `guaito` di WorldState.noise_made): fin qui si sente.
const YELP_KIND := &"guaito"
const YELP_RADIUS := 22.0
## Il padrone sveglio entro questi metri da dove la sua bestia è morta se ne accorge
## anche senza aver visto chi è stato: l'ha sentita, si volta, la vede per terra.
const NOTICE_METERS := YELP_RADIUS
## Il collare di una bestia morta in mano a qualcuno: per il padrone è stato lui.
const COLLAR_ITEM := &"collare"
## Le parole che il padrone non dice più di una bestia che sa morta ("Otto ti guarda",
## "ho un bastone e il cane"): le frasi che le contengono restano fuori (PhraseBook.pick).
const PET_WORDS := {
	&"cane_ottavio": ["Otto", "cane"], &"ginevra": ["Ginevra", "capra"],
	&"bianchina": ["Bianchina"], &"maiale_ernesto": ["Contessa", "maiale"],
}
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
	&"bestia_morta": "Non c'è più. Me l'hanno ammazzata.",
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
## `pos` = dove si trova lui (Vector3, o null): se la bestia è morta lì vicino la vede.
static func notice_dead(owner: NpcMind, registry: AnimalRegistry, place: StringName, pos: Variant = null, now := -1.0) -> Array[Memory]:
	var out: Array[Memory] = []
	if owner == null or owner.is_asleep() or owner.is_knocked_out():
		return out
	for id: StringName in registry.dead_unknown_to(owner.npc_id):
		var at: Variant = registry.dead_at(id)
		var near: bool = pos is Vector3 and at is Vector3 and (pos as Vector3).distance_to(at) <= NOTICE_METERS
		var at_home: bool = place != &"" and (place == registry.home_of(id) or place == owner.home_place)
		if not near and not at_home:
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


## Il padrone è dove sta la bestia e la trova ferita (nessuno gliel'aveva visto fare, o
## lui non c'era): ci sta male e ricorda "qualcuno ha ferito una mia bestia". Come
## notice_dead, un fatto per bestia.
static func notice_hurt(owner: NpcMind, registry: AnimalRegistry, place: StringName) -> Array[Memory]:
	var out: Array[Memory] = []
	if owner == null or owner.is_asleep() or owner.is_knocked_out() or place == &"":
		return out
	for id: StringName in registry.hurt_unknown_to(owner.npc_id):
		if place != registry.home_of(id) and place != owner.home_place:
			continue
		registry.wound_seen(id)
		owner.agent.add_mood(OWNER_MOOD_HURT)
		var m := Memory.new()
		m.subject = LockRules.SOMEONE
		m.verb = VERB_HURT
		m.object = owner.npc_id
		m.place = place
		m.about = id
		m.emotional_weight = WEIGHT_HURT
		out.append(m)
	return out


## Il padrone vede `holder_id` con in mano il collare (`held`) di una sua bestia che non
## sapeva morta: capisce tutte e due le cose insieme. Un fatto per bestia, contro di lui.
static func notice_collar(owner: NpcMind, registry: AnimalRegistry, holder_id: StringName, held: ItemInstance, place: StringName) -> Array[Memory]:
	var out: Array[Memory] = []
	if owner == null or held == null or held.item_id != COLLAR_ITEM or held.owner_id != owner.npc_id or owner.is_asleep() or owner.is_knocked_out():
		return out
	for id: StringName in registry.dead_unknown_to(owner.npc_id):
		registry.owner_learned(id)
		on_owner(owner, holder_id, true)
		var m := Memory.new()
		m.subject = holder_id
		m.verb = VERB_KILLED
		m.object = owner.npc_id
		m.place = place
		m.about = id
		m.emotional_weight = WEIGHT_KILLED
		out.append(m)
	return out


## Le parole da non dire più: quelle delle bestie di `owner` che lui sa morte.
static func mourned_words(owner_id: StringName, registry: AnimalRegistry) -> PackedStringArray:
	var out := PackedStringArray()
	for id: StringName in registry.animals:
		var a: Dictionary = registry.animals[id]
		if StringName(a["owner"]) == owner_id and bool(a.get("dead", false)) and bool(a.get("owner_knows", false)):
			out.append_array(PackedStringArray(PET_WORDS.get(id, [])))
	return out
