class_name RumorExchange
extends RefCounted
## Logica pura della propagazione delle voci tra due NPC che chiacchierano.
## L'autoload RumorBus la chiama; i test la chiamano direttamente.


## `speaker` racconta a `listener` il ricordo più interessante che il listener
## non conosce ancora. Restituisce il ricordo trasmesso, o null. Se ha uno scopo
## (sparlare di qualcuno, mettere in guardia un amico: SocialTalk.pick) racconta prima
## quello, anche se non è in vena; il male di chi stima se lo tiene, oppure, se ha poca
## morale e uno che non sopporta, lo racconta dando la colpa a lui (RumorDistortion).
## `homes`: le case di tutti (RumorDistortion.homes_of), dove una voce non si sposta mai.
## `rules`: RumorDistortion.setup(); con `rules.enabled` falso le voci passano come sono
## (nessuno esagera, sbaglia posto o dà la colpa a un altro).
static func tell(speaker: NpcMind, listener: NpcMind, rng: RandomNumberGenerator, now: float = 0.0, homes: Array[StringName] = [], rules: RumorDistortion.Setup = null) -> Memory:
	if speaker.pilot != null and speaker.pilot.active:
		return _tell_chosen(speaker, listener, rng, now)
	var distort := rules == null or rules.enabled
	var candidates: Array[Memory] = []
	var purpose := SocialTalk.pick(speaker, listener)
	if purpose != null:
		candidates.append(purpose)
	# un torto grave o che lo tocca di persona lo racconta anche chi non è in vena di
	# chiacchiere: più è grave e personale, più ne ha voglia (Offense.spread_urge)
	var burning := _burning(speaker, listener, rng)
	if burning != null:
		candidates.append(burning)
	# Più socievole = più propenso a raccontare (Rosa quasi tutto, Ernesto quasi niente).
	# Il buonumore scioglie la lingua, il malumore la lega.
	var willingness := speaker.personality.sociability / 100.0 * speaker.satisfaction_factor() * CharacterTraits.gossip_factor(speaker.personality)
	if rng.randf() <= willingness:
		candidates.append_array(speaker.memory.most_interesting(5))
	for m in candidates:
		if listener.memory.knows(m.key()) or GoalTalk.is_private_trouble(speaker, m) or SecretRules.keeps(speaker, m):
			continue  # già sentita, un guaio suo che un riservato si tiene, o un segreto
		if m.subject == listener.npc_id and m.is_true:
			continue  # una cosa che ha fatto lui: non gliela si viene a raccontare
		if SocialTalk.idle_slander(m, listener):
			continue  # "ha parlato male di": interessa solo a chi ci tiene
		var heard: Memory
		if SocialTalk.protects(speaker, m):
			# il male di un amico se lo tiene, o lo scarica su uno che non sopporta
			var goat := RumorDistortion.scapegoat(speaker, listener, m, rules)
			if goat == &"":
				continue
			heard = RumorDistortion.blame(m, speaker.npc_id, goat, rng, now)
			if listener.memory.knows(heard.key()):
				continue
		else:
			# spente: il tiro si fa lo stesso (probabilità zero), così il resto del paese
			# non cambia accendendo o spegnendo l'opzione
			heard = m.retold(speaker.npc_id, RumorDistortion.chance(speaker) if distort else 0.0, rng, now)
			if distort:
				RumorDistortion.cap_weight(heard, m)
				RumorDistortion.detail(heard, m, speaker, listener, homes)
		_deliver(speaker, listener, heard, m, now)
		return heard
	# niente da raccontare: chi detesta qualcuno ne parla male lo stesso (Loathing)
	Loathing.slander(speaker, listener, now)
	return null


## Un abitante guidato da fuori (MindPilot) racconta solo quello che ha deciso lui
## (`pilot.tell`), così com'è: niente tiro della voglia, niente deformazione.
static func _tell_chosen(speaker: NpcMind, listener: NpcMind, rng: RandomNumberGenerator, now: float) -> Memory:
	for key: String in speaker.pilot.tell:
		var m := speaker.memory.find_by_key(key)
		if m == null or listener.memory.knows(key) or m.subject == listener.npc_id:
			continue
		var heard := m.retold(speaker.npc_id, 0.0, rng, now)
		_deliver(speaker, listener, heard, m, now)
		return heard
	return null


## `listener` sente `heard` (la versione di `speaker` del suo ricordo `m`) e ne tira le somme.
static func _deliver(speaker: NpcMind, listener: NpcMind, heard: Memory, m: Memory, now: float) -> void:
	# La fiducia nella fonte pesa sull'affidabilità percepita.
	var trust := listener.trust_for(speaker.npc_id)
	heard.reliability *= remap(trust, -100.0, 100.0, 0.5, 1.0)
	SocialTalk.hear(speaker, listener, heard, SocialTalk.is_badmouthing(speaker, m), now)
	listener.memory.add(heard)
	LawRules.share_report(speaker, listener, heard)
	react_to_rumor_about_self(listener, heard)
	# un altro nome del giocatore? se ne accorge (PlayerNames)
	PlayerNames.on_heard(listener, heard, now)
	# una risposta del giocatore sulla sua vita: se la segna, e la confronta (PlayerStory)
	PlayerStory.on_heard(listener, heard, now)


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
static func exchange(a: NpcMind, b: NpcMind, rng: RandomNumberGenerator, now: float = 0.0, homes: Array[StringName] = [], rules: RumorDistortion.Setup = null) -> Array[Memory]:
	var told: Array[Memory] = []
	for pair: Array in [[a, b], [b, a]]:
		var m := tell(pair[0], pair[1], rng, now, homes, rules)
		if m != null:
			told.append(m)
	a.relationship_with(b.npc_id).adjust(1.0, 0.0)
	b.relationship_with(a.npc_id).adjust(1.0, 0.0)
	return told


## Il torto che `speaker` ha più voglia di raccontare a `listener` (che non lo sa e non
## ne è l'autore), se il tiro della voglia riesce; altrimenti null.
static func _burning(speaker: NpcMind, listener: NpcMind, rng: RandomNumberGenerator) -> Memory:
	var best: Memory = null
	var best_urge := 0.0
	for m: Memory in speaker.memory.memories:
		if m.subject == listener.npc_id or m.subject == speaker.npc_id or not Offense.GRADES.has(m.verb) or listener.memory.knows(m.key()):
			continue
		var u := Offense.spread_urge(speaker, m)
		if u > best_urge:
			best_urge = u
			best = m
	return best if best != null and rng.randf() < best_urge else null
