extends TestCase
## Le intenzioni sociali (sim/social/): cosa vuole un NPC da qualcuno, secondo la stima
## e il carattere, quando gli passa e come diventa una visita.

var mind: NpcMind
var ctx: WorldContext


func _init() -> void:
	mind = NpcMind.new()
	mind.npc_id = &"ernesto"
	mind.personality = Personality.new()
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 9.0
	for id: StringName in [&"ernesto", &"rosa", &"giulia"]:
		ctx.npc_places[id] = &""


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.game_time = ctx.total_hours()
	return m


func _wronged_by_rosa() -> void:
	mind.memory.add(_fact(&"rosa", &"insulted", &"ernesto", -60.0))


func _kind_toward(person: StringName) -> StringName:
	SocialIntentions.update(mind, ctx)
	var i := mind.intentions.toward(person)
	return &"" if i == null else i.kind


func test_no_feelings_no_intentions() -> void:
	mind.relationship_with(&"rosa")
	assert_eq(_kind_toward(&"rosa"), &"")


func test_character_decides_what_to_do_with_a_grudge() -> void:
	_wronged_by_rosa()
	mind.personality.impulsivity = 70.0
	assert_eq(_kind_toward(&"rosa"), Intention.TELL_OFF, "l'impulsivo va a dirglielo")
	mind.personality.impulsivity = 30.0
	mind.personality.sociability = 80.0
	mind.personality.morality = 40.0
	assert_eq(_kind_toward(&"rosa"), Intention.BADMOUTH, "il chiacchierone poco retto ne parla male")
	mind.personality.sociability = 20.0
	assert_eq(_kind_toward(&"rosa"), Intention.AVOID, "il riservato se ne sta alla larga")


func test_the_fair_want_to_make_peace_with_someone_they_cared_for() -> void:
	mind.personality.impulsivity = 30.0
	mind.personality.morality = 75.0
	mind.relationship_with(&"rosa").adjust_lasting(30.0, 0.0)
	mind.memory.add(_fact(&"rosa", &"stole_from", &"ernesto", -80.0))
	assert_true(mind.regard_for(&"rosa") > -SocialIntentions.ACTIVE_GRUDGE, "resta un'amica, arrabbiata: %.1f" % mind.regard_for(&"rosa"))
	assert_eq(_kind_toward(&"rosa"), Intention.MAKE_PEACE)
	var i := mind.intentions.toward(&"rosa")
	assert_true(i.strength >= SocialIntentions.MIN_STRENGTH)
	assert_true(SocialIntentions.lines(mind, {})[0].contains("fare pace con"), SocialIntentions.lines(mind, {})[0])
	assert_true(SocialIntentions.lines(mind, {})[0].contains("rubato"), "dice il perché: %s" % SocialIntentions.lines(mind, {})[0])


func test_a_good_turn_makes_one_want_to_thank_also_the_player() -> void:
	mind.memory.add(_fact(&"giulia", &"comforted", &"ernesto", 40.0))
	mind.memory.add(_fact(AgentState.PLAYER_ID, &"gave", &"chiodi", 30.0))
	mind.memory.add(_fact(&"rosa", &"comforted", &"giulia", 40.0))
	assert_eq(_kind_toward(&"giulia"), Intention.THANK)
	assert_eq(_kind_toward(AgentState.PLAYER_ID), Intention.THANK)
	assert_eq(_kind_toward(&"rosa"), &"", "il bene fatto a un altro non si ricambia")
	assert_eq(SocialIntentions.target(mind, Intention.THANK, ctx.npc_places.keys()), &"giulia", "la visita si fa solo a chi ha una casa")


func test_lonely_and_fond_wants_company() -> void:
	var social := Need.new()
	social.id = &"socialita"
	social.value = 10.0
	mind.needs[&"socialita"] = social
	mind.personality.sociability = 80.0
	mind.relationship_with(&"rosa").adjust_lasting(60.0, 0.0)
	assert_eq(_kind_toward(&"rosa"), Intention.BE_WITH)
	social.value = 90.0
	assert_eq(_kind_toward(&"rosa"), &"", "passata la solitudine, passa la voglia")


func test_it_goes_away_when_the_cause_does_or_after_some_days() -> void:
	mind.personality.impulsivity = 70.0
	_wronged_by_rosa()
	assert_eq(_kind_toward(&"rosa"), Intention.TELL_OFF)
	ctx.day += SocialIntentions.GIVE_UP_DAYS
	assert_eq(_kind_toward(&"rosa"), &"", "dopo qualche giorno lascia perdere")
	assert_eq(_kind_toward(&"rosa"), &"", "e non gli torna in mente subito")
	ctx.day += SocialIntentions.REST_AFTER_GIVING_UP
	assert_eq(_kind_toward(&"rosa"), Intention.TELL_OFF, "ma se il rancore c'è ancora, ci ripensa")
	mind.memory.memories.clear()
	mind.memory.version += 1
	assert_eq(_kind_toward(&"rosa"), &"", "passato il rancore, passata l'intenzione")


func test_done_closes_it_for_a_while() -> void:
	mind.personality.impulsivity = 70.0
	_wronged_by_rosa()
	assert_eq(_kind_toward(&"rosa"), Intention.TELL_OFF)
	SocialIntentions.done(mind, Intention.TELL_OFF, &"rosa", ctx.day)
	assert_eq(_kind_toward(&"rosa"), &"", "gliel'ha detto: per un po' basta")


func test_keeps_only_the_strongest() -> void:
	mind.personality.impulsivity = 70.0
	for id: StringName in [&"a", &"b", &"c", &"d", &"e"]:
		mind.memory.add(_fact(id, &"insulted", &"ernesto", -40.0 - 10.0 * [&"a", &"b", &"c", &"d", &"e"].find(id)))
	SocialIntentions.update(mind, ctx)
	assert_eq(mind.intentions.held.size(), SocialIntentions.MAX_HELD)
	assert_eq(mind.intentions.held[0].toward, &"e", "la più forte per prima")


func test_saved_and_loaded() -> void:
	mind.personality.impulsivity = 70.0
	_wronged_by_rosa()
	SocialIntentions.update(mind, ctx)
	SocialIntentions.done(mind, Intention.THANK, &"giulia", ctx.day)
	var copy := IntentionBook.new()
	copy.load_dict(mind.intentions.to_dict())
	assert_eq(copy.held.size(), 1)
	assert_eq(copy.held[0].kind, Intention.TELL_OFF)
	assert_eq(copy.held[0].reason, mind.intentions.held[0].reason)
	assert_true(copy.is_resting(Intention.THANK, &"giulia", ctx.day + 1))
