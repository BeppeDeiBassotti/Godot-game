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
	mind.memory.add(_fact(AgentState.PLAYER_ID, &"insulted", &"ernesto", -40.0))
	SocialIntentions.update(mind, ctx)
	assert_eq(mind.intentions.held.size(), SocialIntentions.MAX_HELD + 1, "tre abitanti, più il giocatore che non toglie il posto a nessuno")
	assert_eq(mind.intentions.held[0].toward, &"e", "la più forte per prima")
	assert_not_null(mind.intentions.toward(AgentState.PLAYER_ID))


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


## --- I2: fare pace e cose dette al volo -----------------------------------------

func _other(id: StringName) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = id
	m.personality = Personality.new()
	return m


func test_the_fair_make_peace_with_a_friend_who_hurt_them() -> void:
	var rosa := _other(&"rosa")
	mind.personality.impulsivity = 30.0
	mind.personality.morality = 75.0
	mind.relationship_with(&"rosa").adjust_lasting(30.0, 0.0)
	mind.memory.add(_fact(&"rosa", &"insulted", &"ernesto", -60.0))
	assert_eq(_kind_toward(&"rosa"), Intention.MAKE_PEACE)
	var hurt := mind.regard_for(&"rosa")
	assert_true(SocialIntentions.carry_out(mind, rosa, Intention.MAKE_PEACE, ctx.total_hours()))
	assert_true(mind.regard_for(&"rosa") > hurt + 10.0, "ha lasciato andare: %.1f, prima %.1f" % [mind.regard_for(&"rosa"), hurt])
	assert_true(rosa.regard_for(&"ernesto") > 0.0, "e a Rosa ha fatto piacere")
	assert_eq(_kind_toward(&"rosa"), &"", "fatta la pace, non ci torna sopra")


func test_after_an_outburst_the_fair_cool_down_and_apologize() -> void:
	var rosa := _other(&"rosa")
	mind.personality.impulsivity = 70.0
	mind.personality.morality = 75.0
	mind.memory.add(_fact(&"rosa", &"insulted", &"ernesto", -70.0))
	assert_eq(_kind_toward(&"rosa"), Intention.TELL_OFF)
	assert_true(SocialIntentions.carry_out(mind, rosa, Intention.TELL_OFF, ctx.total_hours()))
	var sore := rosa.regard_for(&"ernesto")
	assert_true(sore < 0.0)
	assert_true(_kind_toward(&"rosa") != Intention.MAKE_PEACE, "finché è arrabbiato non si pente")
	# passano i giorni: la rabbia per l'insulto cala, il ricordo della sfuriata resta
	for m in mind.memory.about(&"rosa"):
		m.salience = 0.05
	mind.memory.version += 1
	ctx.day += 2
	assert_eq(_kind_toward(&"rosa"), Intention.MAKE_PEACE, "a mente fredda gli dispiace")
	assert_true(SocialIntentions.carry_out(mind, rosa, Intention.MAKE_PEACE, ctx.total_hours()))
	assert_true(rosa.regard_for(&"ernesto") > sore + 5.0, "scuse accettate: %.1f, prima %.1f" % [rosa.regard_for(&"ernesto"), sore])
	ctx.day += SocialIntentions.REST_AFTER_DONE
	assert_eq(_kind_toward(&"rosa"), &"", "delle stesse cose ci si scusa una volta")


func test_a_cold_character_does_not_feel_sorry() -> void:
	mind.personality.morality = 40.0
	mind.memory.add(_fact(&"ernesto", &"told_off", &"rosa", SocialIntentions.OWN_OUTBURST))
	assert_eq(_kind_toward(&"rosa"), &"")


func test_said_on_the_spot_when_they_meet() -> void:
	var giulia := _other(&"giulia")
	mind.memory.add(_fact(&"giulia", &"comforted", &"ernesto", 40.0))
	SocialIntentions.update(mind, ctx)
	var free: Array[StringName] = [&"rosa", &"giulia"]
	assert_eq(SocialIntentions.wants_to_speak_to(mind, free), &"giulia", "cerca lei")
	assert_eq(SocialIntentions.meet(giulia, mind, ctx.total_hours()), [Intention.THANK] as Array[StringName])
	assert_true(giulia.memory.memories.any(func(m: Memory) -> bool: return m.verb == &"thanked" and m.subject == &"ernesto"))
	assert_true(SocialIntentions.meet(giulia, mind, ctx.total_hours()).is_empty(), "poi sono chiacchiere normali")
	assert_eq(SocialIntentions.wants_to_speak_to(mind, free), &"")


func test_a_planned_visit_is_not_forgotten_on_the_way() -> void:
	mind.personality.impulsivity = 70.0
	_wronged_by_rosa()
	var step := GoalStep.create("Dirne quattro a {chi}", &"visita", 0.5)
	var def := GoalDefinition.create(&"dirlo_in_faccia", "Dirlo in faccia a {chi}", [step], 3, 0.6)
	def.auto = true
	def.intention = Intention.TELL_OFF
	mind.goals.definitions[def.id] = def
	var born := GoalTriggers.spawn(mind, ctx)
	assert_not_null(born)
	assert_eq(born.about, &"rosa")
	ctx.day += SocialIntentions.GIVE_UP_DAYS + 1
	assert_eq(_kind_toward(&"rosa"), Intention.TELL_OFF, "finché la visita è in agenda l'intenzione resta")
	# se poi la incontra e glielo dice lì, la visita non serve più
	mind.agenda.add(&"dirlo_in_faccia_0", "Dirne quattro a Rosa", [&"visita"], ctx.total_hours() + 2.0, 0.5)["goal"] = "dirlo_in_faccia"
	assert_eq(SocialIntentions.meet(mind, _other(&"rosa"), ctx.total_hours()), [Intention.TELL_OFF] as Array[StringName])
	assert_true(mind.goals.open_goals().is_empty(), "l'obiettivo è lasciato perdere")
	assert_true(mind.agenda.entries.is_empty(), "e la voce d'agenda sparisce")


## --- I3: inviti -------------------------------------------------------------------

func _lonely_friend_of_rosa() -> NpcMind:
	var social := Need.new()
	social.id = &"socialita"
	social.value = 10.0
	mind.needs[&"socialita"] = social
	mind.personality.sociability = 80.0
	mind.display_name = "Ernesto"
	mind.relationship_with(&"rosa").adjust_lasting(60.0, 0.0)
	SocialIntentions.update(mind, ctx)
	var rosa := _other(&"rosa")
	rosa.display_name = "Rosa"
	return rosa


func _date(m: NpcMind) -> Dictionary:
	for e in m.agenda.entries:
		if e.has("with"):
			return e
	return {}


func test_an_invitation_puts_the_same_evening_in_both_agendas() -> void:
	var rosa := _lonely_friend_of_rosa()
	# Rosa ha già da fare dalle 18 alle 19: si trova un'ora che va bene a tutti e due
	rosa.agenda.add(&"cena", "Cena", [&"mangiare"], ctx.total_hours() - ctx.hour + 18.0, 1.0)
	assert_eq(SocialIntentions.meet(mind, rosa, ctx.total_hours()), [Intention.BE_WITH] as Array[StringName])
	var mine := _date(mind)
	var hers := _date(rosa)
	assert_false(mine.is_empty() or hers.is_empty(), "l'impegno è nell'agenda di tutti e due")
	assert_eq(mine["with"], "rosa")
	assert_eq(hers["with"], "ernesto")
	assert_eq(mine["label"], "Un bicchiere con Rosa")
	assert_almost(float(mine["start"]), float(hers["start"]), 0.001)
	assert_true(fmod(float(mine["start"]), 24.0) >= 19.0, "dopo la cena di Rosa: %.2f" % fmod(float(mine["start"]), 24.0))
	assert_true(mind.agenda.pull(SocialIntentions.DATE_ACTION, float(mine["start"])) > 0.0, "e l'agenda lo chiama")
	assert_true(SocialIntentions.meet(mind, rosa, ctx.total_hours()).is_empty(), "non la invita due volte")


func test_too_late_in_the_day_he_asks_another_time() -> void:
	var rosa := _lonely_friend_of_rosa()
	ctx.hour = 19.0
	assert_true(SocialIntentions.meet(mind, rosa, ctx.total_hours()).is_empty())
	assert_true(_date(mind).is_empty())
	assert_not_null(mind.intentions.toward(&"rosa"), "la voglia gli resta")


func test_who_does_not_like_him_says_no() -> void:
	var rosa := _lonely_friend_of_rosa()
	rosa.relationship_with(&"ernesto").adjust_lasting(-30.0, 0.0)
	var before := mind.regard_for(&"rosa")
	assert_eq(SocialIntentions.invite(mind, rosa, ctx.total_hours()), SocialIntentions.INVITE_REFUSED)
	assert_true(_date(mind).is_empty() and _date(rosa).is_empty())
	assert_true(mind.regard_for(&"rosa") < before, "un no dispiace un po'")
	assert_true(mind.regard_for(&"rosa") > before - 10.0, "ma poco")


func test_the_evening_leaves_a_good_memory_and_being_stood_up_a_bad_one() -> void:
	var rosa := _lonely_friend_of_rosa()
	SocialIntentions.invite(mind, rosa, ctx.total_hours())
	var mine := _date(mind)
	var hers := _date(rosa)
	var before := mind.regard_for(&"rosa")
	mine["done"] = 1.0
	hers["done"] = 1.0
	hers["start"] = float(hers["start"]) + 0.3  # lei è arrivata tardi: resta lo stesso invito
	SocialIntentions.after_date(mind, mine, rosa, float(mine["start"]) + 1.0)
	assert_true(mind.regard_for(&"rosa") > before, "bella serata")
	# un'altra volta lei non si presenta
	var giulia := _other(&"giulia")
	mind.relationship_with(&"giulia").adjust_lasting(60.0, 0.0)
	SocialIntentions.update(mind, ctx)
	SocialIntentions.invite(mind, giulia, ctx.total_hours())
	var with_giulia: Dictionary = mind.agenda.entries.filter(func(e: Dictionary) -> bool: return e.get("with", "") == "giulia")[0]
	with_giulia["done"] = 1.0
	var liked := mind.regard_for(&"giulia")
	SocialIntentions.after_date(mind, with_giulia, giulia, float(with_giulia["start"]) + 1.0)
	assert_true(mind.regard_for(&"giulia") < liked - 5.0, "una buca brucia")
	# chi non c'è andato non ha niente da ricordare dell'altro
	var memories := giulia.memory.memories.size()
	SocialIntentions.after_date(giulia, _date(giulia), mind, float(with_giulia["start"]) + 1.0)
	assert_eq(giulia.memory.memories.size(), memories)
