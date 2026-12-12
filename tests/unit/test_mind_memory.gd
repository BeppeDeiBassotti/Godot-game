extends TestCase
## I ricordi diventano un giudizio (sim/mind_memory.gd): giudizio fresco, stima,
## perdono secondo il carattere, residuo nel rapporto di fondo.

var mind: NpcMind


func _init() -> void:
	mind = NpcMind.new()
	mind.npc_id = &"ernesto"
	mind.personality = Personality.new()


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	return m


func _days(n: float) -> void:
	for i in int(n * 24.0):
		MindMemory.fade(mind, 1.0)


func test_a_wrong_lowers_regard_for_days_then_fades() -> void:
	mind.relationship_with(&"rosa").adjust_lasting(20.0, 0.0)
	assert_eq(mind.regard_for(&"rosa"), mind.affection_for(&"rosa"), "senza ricordi la stima è l'affetto")
	mind.memory.add(_fact(&"rosa", &"insulted", &"ernesto", -40.0))
	var angry := mind.regard_for(&"rosa")
	assert_true(angry < mind.affection_for(&"rosa") - 15.0, "un insulto fresco pesa: %.1f" % angry)
	_days(2.0)
	var later := mind.regard_for(&"rosa")
	assert_true(later > angry and later < mind.affection_for(&"rosa") - 5.0, "dopo due giorni brucia meno ma brucia: %.1f" % later)
	_days(10.0)
	assert_eq(MindMemory.fresh(mind, &"rosa"), 0.0, "dopo dieci giorni è passata")


func test_what_was_done_to_me_counts_more_than_to_others() -> void:
	mind.memory.add(_fact(&"rosa", &"stole_from", &"ernesto", -60.0))
	mind.memory.add(_fact(&"giulia", &"stole_from", &"ottavio", -60.0))
	assert_true(MindMemory.fresh(mind, &"rosa") < MindMemory.fresh(mind, &"giulia"))
	assert_true(MindMemory.fresh(mind, &"giulia") < 0.0, "ma un ladro resta un ladro")


func test_hearsay_counts_less_and_depends_on_who_tells() -> void:
	mind.memory.add(_fact(&"rosa", &"stole", &"lampada", -60.0))
	var seen := MindMemory.fresh(mind, &"rosa")
	var rng := seeded_rng()
	var told := _fact(&"giulia", &"stole", &"lampada", -60.0).retold(&"ottavio", 0.0, rng)
	mind.memory.add(told)
	var heard := MindMemory.fresh(mind, &"giulia")
	assert_true(heard < 0.0 and heard > seen * 0.5, "sentito dire pesa meno di metà: %.1f contro %.1f" % [heard, seen])
	mind.relationship_with(&"ottavio").adjust(0.0, -80.0)
	MindMemory.fade(mind, 0.01)  # il conto si rifà al tick dopo
	assert_true(MindMemory.fresh(mind, &"giulia") > heard, "e ancora meno se non crede a chi lo racconta")


func test_troubles_of_others_are_not_held_against_them() -> void:
	mind.memory.add(_fact(&"rosa", &"gave_up_on", &"cena_sabato", -30.0))
	mind.memory.add(_fact(&"ernesto", &"insulted", &"rosa", -40.0))
	assert_eq(MindMemory.fresh(mind, &"rosa"), 0.0, "un obiettivo fallito fa pena, non antipatia")
	assert_eq(MindMemory.fresh(mind, &"ernesto"), 0.0, "e non giudica sé stesso")
	assert_true(MindMemory.judged_people(mind).is_empty())


func test_a_kindness_makes_up_for_a_wrong() -> void:
	mind.memory.add(_fact(&"player", &"insulted", &"ernesto", -40.0))
	var before := mind.regard_for(&"player")
	mind.memory.add(_fact(&"player", &"gave", &"legna", 30.0))
	assert_true(mind.regard_for(&"player") > before)
	assert_eq(MindMemory.reasons(mind, &"player")[0].verb, &"insulted", "il motivo che pesa di più viene per primo")


func test_strong_memories_leave_a_mark_when_forgotten_small_ones_do_not() -> void:
	mind.memory.add(_fact(&"rosa", &"stole_from", &"ernesto", -60.0))
	mind.memory.add(_fact(&"giulia", &"asked_about", &"miniera", -5.0))
	mind.memory.add(_fact(LockRules.SOMEONE, &"forced_lock", &"porta", -60.0))
	_days(40.0)
	assert_true(mind.memory.memories.is_empty(), "dopo quaranta giorni non ricorda più i fatti")
	for r: Relationship in mind.relationships.values():
		r.drift_to_baseline(100.0)
	assert_true(mind.affection_for(&"rosa") < -8.0, "ma Rosa non gli piace più: %.1f" % mind.affection_for(&"rosa"))
	assert_eq(mind.affection_for(&"giulia"), 0.0, "una curiosità si dimentica del tutto")
	assert_false(mind.relationships.has(LockRules.SOMEONE), "e non ce l'ha con 'qualcuno'")


func test_character_decides_how_fast_a_grudge_fades() -> void:
	var grudging := Personality.new()
	grudging.morality = 20.0
	grudging.trust = 15.0
	grudging.sociability = 20.0
	var kind := Personality.new()
	kind.morality = 90.0
	kind.trust = 85.0
	kind.sociability = 70.0
	assert_true(MindMemory.forgiveness(kind) > 1.0 and MindMemory.forgiveness(grudging) < 1.0)
	var left: Array[float] = []
	for p: Personality in [grudging, kind]:
		mind = NpcMind.new()
		mind.npc_id = &"ernesto"
		mind.personality = p
		mind.memory.add(_fact(&"rosa", &"insulted", &"ernesto", -40.0))
		mind.memory.add(_fact(&"rosa", &"gave", &"torta", 40.0))
		_days(3.0)
		left.append(MindMemory.contribution(mind, mind.memory.memories[0]))
		assert_almost(mind.memory.memories[1].salience, 1.0 - MemoryStore.SALIENCE_DECAY_PER_HOUR * 72.0 / 2.6, 0.01, "i ricordi belli sbiadiscono uguale per tutti")
	assert_true(left[0] < left[1], "chi rimugina dopo tre giorni ce l'ha ancora di più: %.1f contro %.1f" % [left[0], left[1]])


# --- M2: la stima nelle scelte ---------------------------------------------------

func _ctx() -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	for id: StringName in [&"fontana", &"fontanella", &"osteria"]:
		var p := PlaceInfo.new()
		p.id = id
		p.tags = [&"acqua"] as Array[StringName]
		ctx.places[id] = p
	(ctx.places[&"fontana"] as PlaceInfo).position = Vector3(10.0, 0.0, 0.0)
	(ctx.places[&"fontanella"] as PlaceInfo).position = Vector3(25.0, 0.0, 0.0)
	(ctx.places[&"osteria"] as PlaceInfo).position = Vector3(200.0, 0.0, 0.0)
	ctx.npc_positions[&"ernesto"] = Vector3.ZERO
	ctx.npc_places[&"ernesto"] = &""
	return ctx


func _wrong(by: StringName) -> void:
	mind.memory.add(_fact(by, &"stole_from", &"ernesto", -60.0))


func test_company_is_spoiled_by_someone_he_resents() -> void:
	var both: Array[StringName] = [&"rosa", &"giulia"]
	assert_eq(MindMemory.company(mind, []), 0.0)
	assert_eq(MindMemory.company(mind, both), 1.0, "senza rancori la compagnia è compagnia")
	_wrong(&"rosa")
	var spoiled := MindMemory.company(mind, both)
	assert_true(spoiled < 0.8 and spoiled > 0.0, "con Rosa al tavolo gli va meno: %.2f" % spoiled)
	assert_eq(MindMemory.company(mind, [&"giulia"] as Array[StringName]), 1.0)


func test_he_does_not_start_a_chat_with_someone_he_resents() -> void:
	_wrong(&"rosa")
	var rng := seeded_rng()
	for i in 20:
		assert_eq(MindMemory.pick_partner(mind, [&"rosa", &"giulia"] as Array[StringName], rng), &"giulia")
	assert_eq(MindMemory.pick_partner(mind, [&"rosa"] as Array[StringName], rng), &"", "piuttosto sta zitto")
	mind.relationship_with(&"ottavio").adjust_lasting(60.0, 0.0)
	var friend := 0
	for i in 200:
		if MindMemory.pick_partner(mind, [&"ottavio", &"giulia"] as Array[StringName], rng) == &"ottavio":
			friend += 1
	assert_true(friend > 120, "e parla più spesso con l'amico: %d su 200" % friend)


func test_he_drinks_elsewhere_when_someone_he_resents_is_at_the_fountain() -> void:
	var ctx := _ctx()
	var drink := NpcAction.new()
	drink.target_tag = &"acqua"
	assert_eq(drink.choose_target(mind, ctx), &"fontana", "di solito va alla più vicina")
	ctx.player_place = &"fontana"
	assert_eq(drink.choose_target(mind, ctx), &"fontana", "uno sconosciuto non lo disturba")
	_wrong(&"player")
	assert_eq(drink.choose_target(mind, ctx), &"fontanella", "ma se ce l'ha con lui va a quella dopo")
	ctx.places.erase(&"fontanella")
	assert_eq(drink.choose_target(mind, ctx), &"fontana", "non fa duecento metri per evitarlo")
	ctx.player_place = &""
	ctx.npc_places[&"player_altrove"] = &"osteria"
	assert_eq(drink.choose_target(mind, ctx), &"fontana")


func test_only_the_impulsive_skip_a_commitment_to_avoid_someone() -> void:
	var ctx := _ctx()
	ctx.npc_places[&"rosa"] = &"osteria"
	_wrong(&"rosa")
	assert_eq(MindMemory.will_to_attend(mind, ctx, &"osteria"), 1.0, "chi è posato ci va lo stesso")
	mind.personality.impulsivity = 80.0
	assert_eq(MindMemory.will_to_attend(mind, ctx, &"osteria"), 0.0, "l'impulsivo no")
	assert_eq(MindMemory.will_to_attend(mind, ctx, &"fontana"), 1.0, "dove lei non c'è va")
	ctx.npc_places[&"ernesto"] = &"osteria"
	assert_eq(MindMemory.will_to_attend(mind, ctx, &"osteria"), 1.0, "se è già lì non scappa a metà")


func test_fresh_judgement_is_recomputed_only_when_memories_change() -> void:
	_wrong(&"rosa")
	var before := MindMemory.fresh(mind, &"rosa")
	mind.memory.memories[0].salience = 0.1  # ritocco di nascosto, senza passare da add/decay
	assert_eq(MindMemory.fresh(mind, &"rosa"), before, "tra un cambiamento e l'altro vale il conto già fatto")
	MindMemory.fade(mind, 1.0)
	assert_true(MindMemory.fresh(mind, &"rosa") > before, "al tick dopo si rifà")


# --- M3: ricordi che diventano abitudini e obiettivi -----------------------------

func _at(m: Memory, place: StringName) -> Memory:
	m.place = place
	return m


func test_a_place_with_a_bad_memory_is_avoided_while_it_lasts() -> void:
	var ctx := _ctx()
	var drink := NpcAction.new()
	drink.target_tag = &"acqua"
	mind.memory.add(_at(_fact(LockRules.SOMEONE, &"stole_from", &"ernesto", -60.0), &"fontana"))
	assert_true(MindMemory.dread(mind, &"fontana") > 0.9)
	assert_eq(drink.choose_target(mind, ctx), &"fontanella", "lì l'hanno derubato: va all'altra")
	_days(12.0)
	assert_eq(drink.choose_target(mind, ctx), &"fontana", "quando l'ha dimenticato ci torna")


## Il posto dove lavora non lo teme, e una voce sentita dire non basta (revisione 0.7:
## l'ostessa che non voleva più andare all'osteria per una chiacchiera).
func test_no_dread_of_the_workplace_nor_of_hearsay() -> void:
	mind.memory.add(_at(_fact(LockRules.SOMEONE, &"stole_from", &"ernesto", -60.0), &"osteria"))
	mind.workplaces[&"osteria"] = "oste"
	assert_eq(MindMemory.dread(mind, &"osteria"), 0.0, "ci lavora")
	mind.workplaces.clear()
	assert_true(MindMemory.dread(mind, &"osteria") > 0.9, "senza lavorarci, il furto subito pesa")
	var heard := _at(_fact(&"rosa", &"hit", &"giulia", -60.0), &"piazza")
	heard.source = Memory.Source.HEARD
	heard.heard_from = &"rosa"
	mind.memory.add(heard)
	assert_eq(MindMemory.dread(mind, &"piazza"), 0.0, "sentito dire non basta")


func test_he_stays_on_guard_for_days_after_a_break_in() -> void:
	mind.home_place = &"casa_ernesto"
	mind.household = Household.new()
	MindMemory.fade(mind, 1.0)
	assert_false(mind.household.is_cautious())
	mind.memory.add(_at(_fact(LockRules.SOMEONE, &"forced_lock", &"porta", -40.0), &"casa_ernesto"))
	mind.memory.add(_at(_fact(LockRules.SOMEONE, &"forced_lock", &"porta_rosa", -40.0), &"casa_rosa"))
	for day in 2:
		for i in 24:
			MindMemory.fade(mind, 1.0)
			mind.household.cool_down(1.0)
		assert_true(mind.household.is_cautious(), "giorno %d: tiene ancora chiuso" % (day + 1))
	for i in 24 * 6:
		MindMemory.fade(mind, 1.0)
		mind.household.cool_down(1.0)
	assert_false(mind.household.is_cautious(), "dopo una settimana si è tranquillizzato")


func test_telling_them_off_halves_the_grudge() -> void:
	_wrong(&"rosa")
	var before := MindMemory.fresh(mind, &"rosa")
	assert_eq(MindMemory.most_resented(mind, [&"ernesto", &"rosa", &"giulia"] as Array[StringName], -25.0), &"rosa")
	MindMemory.vent(mind, &"rosa")
	assert_almost(MindMemory.fresh(mind, &"rosa"), before * MindMemory.VENT, 0.01)
	assert_eq(MindMemory.most_resented(mind, [&"rosa", &"giulia"] as Array[StringName], -25.0), &"", "sfogato, non ce l'ha più abbastanza")


# --- Le scelte sui rapporti leggono la stima, non l'affetto da solo ---------------

func test_friendly_lines_and_chats_follow_regard_not_just_affection() -> void:
	mind.relationship_with(AgentState.PLAYER_ID).affection = 40.0
	var warm := DialogueLine.new()
	warm.situation = &"saluto"
	warm.min_affection = 30.0
	var chat := DialogueChoice.new()
	chat.min_affection = 30.0
	assert_true(warm.matches(&"saluto", mind, 10.0, &""), "gli è simpatico: saluto caloroso")
	assert_true(chat.is_available(mind, false))
	var eager := DialogueSession.new()
	eager.mind = mind
	var before := eager.willingness_to_tell()
	mind.memory.add(_fact(AgentState.PLAYER_ID, &"stole_from", &"ernesto", -60.0))
	assert_eq(mind.affection_for(AgentState.PLAYER_ID), 40.0, "l'affetto non si è mosso")
	assert_false(warm.matches(&"saluto", mind, 10.0, &""), "con il furto fresco niente saluto caloroso")
	assert_false(chat.is_available(mind, false), "né chiacchiere da amici")
	assert_true(eager.willingness_to_tell() < before, "e ha meno voglia di raccontare")


func test_lines_about_someone_follow_regard_for_that_someone() -> void:
	mind.relationship_with(&"rosa").affection = 40.0
	var praise := DialogueLine.new()
	praise.situation = &"opinione"
	praise.about_id = &"rosa"
	praise.min_about_affection = 30.0
	assert_true(praise.matches(&"opinione", mind, 10.0, &"", &"rosa"))
	_wrong(&"rosa")
	assert_false(praise.matches(&"opinione", mind, 10.0, &"", &"rosa"), "dopo il torto non ne parla bene")


func test_a_witness_defends_a_friend_by_regard() -> void:
	var witness := NpcMind.new()
	witness.npc_id = &"giulia"
	witness.personality = Personality.new()
	witness.relationship_with(&"ernesto").affection = HomeTheft.FRIEND_AFFECTION + 5.0
	witness.memory.add(_fact(&"ernesto", &"insulted", &"giulia", -60.0))
	assert_eq(HomeTheft.seen_by_bystander(witness, AgentState.PLAYER_ID, &"ernesto"), Hostility.Level.SUSPICIOUS, "ce l'ha con Ernesto: non lo difende")


## Scheda 24, A5: memoria lunga. Sbiadito non vuol dire dimenticato.
func _days_at(n: float, start: float) -> float:
	var now := start
	for i in int(n * 24.0):
		now += 1.0
		MindMemory.fade(mind, 1.0, now)
	return now


func test_faded_memories_are_still_known_for_weeks() -> void:
	var small := _fact(&"giulia", &"asked_about", &"miniera", -5.0)
	var insult := _fact(&"rosa", &"insulted", &"ernesto", -40.0)
	mind.memory.add(small)
	mind.memory.add(insult)
	var now := _days_at(5.0, 0.0)
	assert_true(mind.memory.memories.has(small), "dopo cinque giorni sa ancora della domanda")
	now = _days_at(10.0, now)
	assert_false(mind.memory.memories.has(small), "una curiosità se ne va dopo una settimana o poco più")
	assert_true(mind.memory.memories.has(insult), "un insulto si sa ancora dopo due settimane")
	assert_eq(MindMemory.fresh(mind, &"rosa"), 0.0, "ma non brucia più")
	_days_at(30.0, now)
	assert_false(mind.memory.memories.has(insult), "dopo un mese e mezzo se ne va anche l'insulto")


func test_marks_are_never_forgotten() -> void:
	var murder := _fact(&"player", &"killed", &"ottavio", -100.0)
	var rescue := _fact(&"giulia", &"saved", &"ernesto", 60.0)
	mind.memory.add(murder)
	mind.memory.add(rescue)
	_days_at(200.0, 0.0)
	assert_true(mind.memory.memories.has(murder), "un morto ammazzato non si dimentica mai")
	assert_almost(murder.salience, MemoryStore.MARK_FLOOR, 0.001, "il dolore cala fino al segno e lì resta")
	assert_true(Offense.shuns(mind, &"player"), "e con l'assassino non si parla, nemmeno dopo mesi")
	assert_false(mind.memory.memories.has(rescue), "una vita salvata (peso 60) è forte ma non è un segno")


func test_too_many_memories_drop_the_least_interesting() -> void:
	for i in MemoryStore.MAX_MEMORIES + 20:
		var m := _fact(StringName("p%d" % i), &"asked_about", StringName("x%d" % i), -1.0)
		m.salience = 0.5
		mind.memory.add(m)
	var mark := _fact(&"player", &"killed", &"ottavio", -100.0)
	mark.salience = 0.21
	mind.memory.add(mark)
	MindMemory.fade(mind, 0.01, 1.0)
	assert_eq(mind.memory.memories.size(), MemoryStore.MAX_MEMORIES)
	assert_true(mind.memory.memories.has(mark), "un segno non si butta mai")


func test_grudge_and_gratitude_change_how_long_things_last() -> void:
	# Nino (rancore 5) dimentica presto un torto, Ernesto (rancore 90) se lo tiene per mesi
	var keeps := {}
	for id: StringName in [&"nino", &"ernesto"]:
		var who := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		var m := Memory.new()
		m.subject = &"player"
		m.verb = &"insulted"
		m.object = id
		m.emotional_weight = -40.0
		who.memory.add(m)
		var hours := 0.0
		while hours < 24.0 * 120.0 and who.memory.knows(m.key()):
			MindMemory.fade(who, 6.0, hours)
			hours += 6.0
		keeps[id] = hours / 24.0
	assert_true(float(keeps[&"nino"]) < 10.0, "Nino se lo scorda presto: %s" % keeps)
	assert_true(float(keeps[&"ernesto"]) > 45.0, "Ernesto se lo lega al dito per quasi due mesi: %s" % keeps)
	assert_true(MindMemory.forgiveness(load("res://data/npcs/ernesto.tres").personality) < MindMemory.forgiveness(load("res://data/npcs/nino.tres").personality), "e perdona meno")


func test_gratitude_keeps_favours_alive_longer() -> void:
	var grateful := Personality.new()
	grateful.gratitude = 90.0
	var forgetful := Personality.new()
	forgetful.gratitude = 10.0
	var alive := {}
	for p: Personality in [grateful, forgetful]:
		var store := MemoryStore.new()
		var m := Memory.new()
		m.subject = &"player"
		m.verb = &"helped"
		m.emotional_weight = 40.0
		store.add(m)
		store.decay(48.0, 1.0, 48.0, MindMemory.grudge_factor(p), MindMemory.gratitude_factor(p))
		alive[p.gratitude] = m.salience
	assert_true(float(alive[90.0]) > float(alive[10.0]), "chi è riconoscente lo sente vivo più a lungo: %s" % alive)
