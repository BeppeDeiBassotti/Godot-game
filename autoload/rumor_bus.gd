extends Node
## Autoload "RumorBus": crea fatti (dalle azioni del giocatore o degli NPC)
## e li smista nelle memorie di chi era presente. Le voci tra NPC passano
## da conversation(), che usa la logica pura di sim/rumor_exchange.gd.

signal fact_created(memory: Memory)
## Lo stesso fatto con chi l'ha visto (per il registro della partita: chi è testimone di cosa).
signal fact_witnessed(memory: Memory, witnesses: Array[StringName])
signal rumor_spread(from_id: StringName, to_id: StringName, memory: Memory)
## Due abitanti si sono detti qualcosa che si sente: righe {"who", "situation", "fallback",
## "values", e "memory" se raccontano una voce}, in ordine (Challenge.between,
## Chatter.script). NpcVoice le dice una dopo l'altra; chi è vicino le sente.
signal lines_spoken(lines: Array[Dictionary])

## Le voci che si deformano (RumorDistortion) si possono spegnere dal menu di pausa:
## spente, ognuno racconta le cose come le ha sapute. È una preferenza di chi gioca,
## non della partita: sta in WorldState.GAME_SETTINGS_PATH (lo stesso file del Lungo),
## non nel salvataggio.
var distortion_enabled := true


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(WorldState.GAME_SETTINGS_PATH) == OK:
		distortion_enabled = bool(cfg.get_value("gioco", "voci_deformate", true))


## Accende o spegne le voci che si deformano e lo ricorda per le prossime partite.
func set_distortion_enabled(on: bool) -> void:
	distortion_enabled = on
	var cfg := ConfigFile.new()
	cfg.load(WorldState.GAME_SETTINGS_PATH)
	cfg.set_value("gioco", "voci_deformate", on)
	cfg.save(WorldState.GAME_SETTINGS_PATH)


## Le regole per deformare senza assurdità: mai accusati morti e bambini (RumorDistortion.Setup).
func distortion_setup() -> RumorDistortion.Setup:
	var dead: Array[StringName] = []
	for id: Variant in WorldState.deaths.dead:
		dead.append(StringName(id))
	for id: StringName in WorldState.departures.gone:
		dead.append(id)
	return RumorDistortion.setup(WorldState.minds, dead, distortion_enabled)


## Registra un fatto visto da `witnesses` (id degli NPC).
func report(fact: Memory, witnesses: Array[StringName]) -> void:
	fact.game_time = GameClock.time.total_hours
	if fact.id == &"":
		fact.id = StringName("%s_%s_%s_%d" % [fact.subject, fact.verb, fact.object, Time.get_ticks_msec()])
	fact_created.emit(fact)
	fact_witnessed.emit(fact, witnesses)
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
	# Uno dei due ha addosso roba d'altri e l'altro gliene chiede conto: se finisce male
	# non si resta a chiacchierare.
	if _challenge(a, b) or _challenge(b, a):
		return
	# Chi aveva qualcosa da dire all'altro lo dice adesso; dopo una sfuriata non si
	# resta a chiacchierare.
	var said: Array = []
	var told: Array[Memory] = []
	var row := SocialIntentions.meet(a, b, GameClock.time.total_hours, said).has(Intention.TELL_OFF)
	if not row:
		told = RumorExchange.exchange(a, b, WorldState.rng, GameClock.time.total_hours, RumorDistortion.homes_of(WorldState.minds), distortion_setup())
		# il forestiero è la novità del paese: come si chiama passa di bocca in bocca
		told.append_array(PlayerNames.gossip(a, b, WorldState.rng, GameClock.time.total_hours))
	# quello che si sono detti davvero diventa un copione che si legge e si origlia
	# (vuoto se oggi si sono già parlati e non c'è niente di nuovo)
	var lines := Chatter.script(a, b, said, told, WorldState.make_context(), _names())
	if not lines.is_empty():
		Chatter.note_spoken(a, b, GameClock.time.total_hours)
		lines_spoken.emit(lines)
	if row:
		return
	var ages := WorldState.ages()
	for m in told:
		var to_id := b_id if m.heard_from == a_id else a_id
		# sentirsi dire che si piace a qualcuno può accendere qualcosa (Bonds)
		var hearer: NpcMind = WorldState.minds.get(to_id)
		if hearer != null:
			Bonds.on_heard(hearer, m, ages, WorldState.rng)
		rumor_spread.emit(m.heard_from, to_id, m)
	# chi si trova bene con l'altro, chiacchierando, gli si affeziona in un altro modo
	Bonds.after_chat(a, b, WorldState.rng)


## `asker` chiede conto a `carrier` di una cosa d'altri che gli vede addosso
## (Challenge.between). I ricordi passano da report(); le battute da lines_spoken.
## Restituisce true se è finita male (minaccia, o "lo dico al padrone").
func _challenge(asker: NpcMind, carrier: NpcMind) -> bool:
	var res := Challenge.between(asker, carrier, GameClock.time.total_hours, GameClock.time.day(), WorldState.rng, _names())
	if res.is_empty():
		return false
	var item: ItemInstance = res["item"]
	for f: Dictionary in res["facts"]:
		var fact := make_fact(carrier.npc_id, f["verb"], item.owner_id, WorldState.npc_places.get(asker.npc_id, &""), f["weight"])
		report(fact, [asker.npc_id] as Array[StringName])
	lines_spoken.emit(res["lines"])
	return res["outcome"] in [Challenge.Outcome.THREATENS, Challenge.Outcome.TELLS_OWNER]


## id -> nome di battesimo, per le battute.
func names() -> Dictionary:
	return _names()


func _names() -> Dictionary:
	var out := {}
	for mind: NpcMind in WorldState.minds.values():
		out[mind.npc_id] = mind.first_name()
	return out
