extends Node
## Autoload "RumorBus": crea fatti (dalle azioni del giocatore o degli NPC)
## e li smista nelle memorie di chi era presente. Le voci tra NPC passano
## da conversation(), che usa la logica pura di sim/rumor_exchange.gd.

signal fact_created(memory: Memory)
signal rumor_spread(from_id: StringName, to_id: StringName, memory: Memory)


## Registra un fatto visto da `witnesses` (id degli NPC).
func report(fact: Memory, witnesses: Array[StringName]) -> void:
	fact.game_time = GameClock.time.total_hours
	if fact.id == &"":
		fact.id = StringName("%s_%s_%s_%d" % [fact.subject, fact.verb, fact.object, Time.get_ticks_msec()])
	fact_created.emit(fact)
	WorldState.notable(fact, witnesses)
	for w in witnesses:
		var mind: NpcMind = WorldState.minds.get(w)
		if mind != null:
			mind.memory.add(fact)


## Comodità per creare un fatto: RumorBus.make_fact(&"player", &"took", &"lampada", &"stalla")
func make_fact(subject: StringName, verb: StringName, object: StringName, place: StringName, emotional_weight := 0.0, is_true := true) -> Memory:
	var m := Memory.new()
	m.id = StringName("%s_%s_%s_%d" % [subject, verb, object, Time.get_ticks_msec()])
	m.subject = subject
	m.verb = verb
	m.object = object
	m.place = place
	m.emotional_weight = emotional_weight
	m.is_true = is_true
	return m


func conversation(a_id: StringName, b_id: StringName) -> void:
	var a: NpcMind = WorldState.minds.get(a_id)
	var b: NpcMind = WorldState.minds.get(b_id)
	if a == null or b == null:
		return
	# R10: la chiacchierata vale per tutti e due (b non la ricomincia subito con a).
	b.last_talk_with[a_id] = GameClock.time.total_hours
	# Chi aveva qualcosa da dire all'altro lo dice adesso; dopo una sfuriata non si
	# resta a chiacchierare.
	if SocialIntentions.meet(a, b, GameClock.time.total_hours).has(Intention.TELL_OFF):
		return
	for m in RumorExchange.exchange(a, b, WorldState.rng, GameClock.time.total_hours):
		var to_id := b_id if m.heard_from == a_id else a_id
		rumor_spread.emit(m.heard_from, to_id, m)
