class_name RumorExchange
extends RefCounted
## Logica pura della propagazione delle voci tra due NPC che chiacchierano.
## L'autoload RumorBus la chiama; i test la chiamano direttamente.

## Probabilità base che un dettaglio si deformi a ogni passaggio.
const BASE_DISTORTION := 0.15


## `speaker` racconta a `listener` il ricordo più interessante che il listener
## non conosce ancora. Restituisce il ricordo trasmesso, o null.
static func tell(speaker: NpcMind, listener: NpcMind, rng: RandomNumberGenerator) -> Memory:
	# Più socievole = più propenso a raccontare (Rosa quasi tutto, Ernesto quasi niente).
	# Il buonumore scioglie la lingua, il malumore la lega.
	var willingness := speaker.personality.sociability / 100.0 * speaker.satisfaction_factor()
	if rng.randf() > willingness:
		return null
	for m in speaker.memory.most_interesting(5):
		if listener.memory.knows(m.key()) or GoalTalk.is_private_trouble(speaker, m):
			continue  # già sentita, o un guaio suo che un riservato si tiene
		# TODO(milestone 4): proteggere i propri segreti e le persone amate.
		var distortion := BASE_DISTORTION * (0.5 + speaker.personality.impulsivity / 100.0)
		var heard := m.retold(speaker.npc_id, distortion, rng)
		# La fiducia nella fonte pesa sull'affidabilità percepita.
		var trust := listener.trust_for(speaker.npc_id)
		heard.reliability *= remap(trust, -100.0, 100.0, 0.5, 1.0)
		listener.memory.add(heard)
		react_to_rumor_about_self(listener, heard)
		return heard
	return null


## Chi sente una voce falsa su di sé sa che è falsa: se la prende con chi
## l'ha messa in giro (se si sa) e un po' con chi gliel'ha raccontata.
## Restituisce true se la voce era una bugia su di lui.
static func react_to_rumor_about_self(listener: NpcMind, heard: Memory) -> bool:
	if heard.subject != listener.npc_id or heard.is_true:
		return false
	if heard.origin != &"" and heard.origin != listener.npc_id:
		var r := listener.relationship_with(heard.origin)
		r.adjust(-15.0, -20.0)
		r.add_tag(&"lied_about_me")
	if heard.heard_from != &"" and heard.heard_from != heard.origin:
		listener.relationship_with(heard.heard_from).adjust(-3.0, 0.0)
	return true


## Una chiacchierata: ognuno può raccontare qualcosa all'altro.
static func exchange(a: NpcMind, b: NpcMind, rng: RandomNumberGenerator) -> Array[Memory]:
	var told: Array[Memory] = []
	for pair: Array in [[a, b], [b, a]]:
		var m := tell(pair[0], pair[1], rng)
		if m != null:
			told.append(m)
	a.relationship_with(b.npc_id).adjust(1.0, 0.0)
	b.relationship_with(a.npc_id).adjust(1.0, 0.0)
	return told
