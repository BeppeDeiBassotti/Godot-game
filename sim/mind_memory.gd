class_name MindMemory
extends RefCounted
## Il collegamento tra i ricordi e quello che un NPC pensa degli altri (logica pura,
## aiutante di NpcMind come MindPlanning). Vedi docs/schede/07_ricordi_e_scelte.md.
##
## Tre strati: la rabbia o la gioia del momento è già in Relationship.affection (torna
## verso la base in poche ore); il GIUDIZIO FRESCO viene dai ricordi vivi e dura giorni;
## il RESIDUO è quello che un ricordo forte lascia nell'affetto di base quando viene
## dimenticato. Le scelte leggono la STIMA = affetto + giudizio fresco (regard_for).

## Quanto un verbo dice di chi l'ha fatto (0..1). Un verbo che non è qui non giudica
## nessuno: "ha lasciato perdere la legna" fa pena, non antipatia. Un verbo nuovo che
## deve pesare sulla stima va aggiunto qui (e in MemoryText.VERBS per raccontarlo).
const JUDGED := {
	&"insulted": 1.0, &"stole": 1.0, &"stole_from": 1.0, &"lied_about": 1.0,
	&"gave": 1.0, &"comforted": 1.0, &"entered_home": 1.0, &"forced_lock": 1.0,
	&"picked_lock": 0.7, &"climbed_window": 0.7, &"opened_window": 0.5,
	&"missing_item": 0.6, &"took": 0.3, &"asked_about": 1.0,
	&"reads_mail": 0.8, &"sells": 0.6, &"night_at_mine": 0.5, &"hides": 0.4,
	&"debts": 0.3, &"talks_to_goat": 0.2,
}
## Punti di stima per punto di peso emotivo di un ricordo ancora vivissimo.
const REGARD_PER_WEIGHT := 0.4
## Una cosa sentita dire pesa la metà di una vista (e meno se chi la racconta non è creduto).
const HEARD := 0.5
## Se l'ha fatta a me pesa di più che se l'ha fatta a un altro.
const VICTIM := 1.5
## Il giudizio fresco non va oltre questo, in più o in meno.
const MAX_FRESH := 60.0
## Solo i ricordi almeno così forti lasciano il segno quando vengono dimenticati...
const RESIDUE_MIN_WEIGHT := 45.0
## ...e lasciano nell'affetto di base questa frazione di quello che pesavano da vivi.
const RESIDUE := 0.35
## Sotto questo giudizio fresco non vale la pena dirlo (F3, frasi).
const NOTICEABLE := 1.0


## La stima: cosa pensa adesso di `other`. È quello che le scelte devono leggere.
static func regard_for(mind: NpcMind, other: StringName) -> float:
	return clampf(mind.affection_for(other) + fresh(mind, other), -100.0, 100.0)


## Il giudizio fresco: la somma dei ricordi vivi su `other`.
static func fresh(mind: NpcMind, other: StringName) -> float:
	var total := 0.0
	for m in mind.memory.about(other):
		total += contribution(mind, m)
	return clampf(total, -MAX_FRESH, MAX_FRESH)


## Quanto sposta la stima un singolo ricordo, adesso.
static func contribution(mind: NpcMind, m: Memory) -> float:
	return _worth(mind, m) * m.salience


## I ricordi che pesano di più sulla stima di `other`, dal più forte (per F3 e frasi).
static func reasons(mind: NpcMind, other: StringName, count: int = 1) -> Array[Memory]:
	var found: Array[Memory] = mind.memory.about(other).filter(func(m: Memory) -> bool: return absf(contribution(mind, m)) >= NOTICEABLE)
	found.sort_custom(func(a: Memory, b: Memory) -> bool: return absf(contribution(mind, a)) > absf(contribution(mind, b)))
	return found.slice(0, count)


## Di chi ha un'opinione fresca (per F3).
static func judged_people(mind: NpcMind) -> Array[StringName]:
	var people: Array[StringName] = []
	for m in mind.memory.memories:
		if not people.has(m.subject) and absf(fresh(mind, m.subject)) >= NOTICEABLE:
			people.append(m.subject)
	return people


## Quanto in fretta gli passano i torti (0.7 rimugina .. 1.4 perdona presto): moltiplica
## lo sbiadire dei ricordi brutti. Perdona prima chi è retto, fiducioso e socievole.
static func forgiveness(p: Personality) -> float:
	if p == null:
		return 1.0
	return lerpf(0.7, 1.4, (p.morality + p.trust + p.sociability) / 300.0)


## Da chiamare a ogni tick al posto di memory.decay(): i ricordi sbiadiscono secondo il
## carattere, e quelli forti che se ne vanno lasciano il residuo nel rapporto di fondo.
static func fade(mind: NpcMind, delta_hours: float) -> void:
	for m in mind.memory.decay(delta_hours, forgiveness(mind.personality)):
		var worth := _worth(mind, m)
		if worth == 0.0 or absf(m.emotional_weight) < RESIDUE_MIN_WEIGHT or m.subject == LockRules.SOMEONE:
			continue
		var rel := mind.relationship_with(m.subject)
		rel.baseline_affection = clampf(rel.baseline_affection + worth * RESIDUE, -100.0, 100.0)


## Quanto vale un ricordo per la stima di chi l'ha fatto, a ricordo vivissimo.
static func _worth(mind: NpcMind, m: Memory) -> float:
	if m.subject == mind.npc_id or not JUDGED.has(m.verb):
		return 0.0
	var w := m.emotional_weight * float(JUDGED[m.verb]) * REGARD_PER_WEIGHT
	if m.object == mind.npc_id:
		w *= VICTIM
	if m.source == Memory.Source.HEARD:
		w *= HEARD * m.reliability * remap(mind.trust_for(m.heard_from), -100.0, 100.0, 0.4, 1.0)
	return w
