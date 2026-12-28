extends TestCase
## Detestare qualcuno, apertamente o di nascosto (sim/social/loathing.gd).


func _mind(id: StringName, impulsivity := 30.0, sociability := 50.0, courage := 60.0, traits: Array[StringName] = []) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = id
	m.personality = Personality.new()
	m.personality.impulsivity = impulsivity
	m.personality.sociability = sociability
	m.personality.courage = courage
	m.personality.morality = 60.0
	m.personality.traits = traits
	return m


func _hates(m: NpcMind, other: StringName, mode: StringName) -> void:
	m.relationships[other] = Relationship.create(-55.0, 0.0)
	Loathing.start(m, other, mode)


func test_hidden_is_polite_to_the_face_and_open_is_not() -> void:
	var hidden := _mind(&"rosa")
	_hates(hidden, &"chiara", Loathing.MODE_HIDDEN)
	var open := _mind(&"ottavio")
	_hates(open, &"toni", Loathing.MODE_OPEN)
	assert_true(Loathing.detests(hidden, &"chiara"))
	assert_true(Loathing.hides(hidden, &"chiara"))
	assert_false(Loathing.hides(open, &"toni"))
	assert_true(Loathing.shown_regard(hidden, &"chiara") >= MindMemory.GRUDGE, "in faccia è cortese")
	assert_true(Loathing.shown_regard(open, &"toni") <= Loathing.DETESTS)
	# chi nasconde ci parla e ci fa affari, chi non nasconde no
	var people: Array[StringName] = [&"chiara"]
	assert_eq(MindMemory.pick_partner(hidden, people, seeded_rng()), &"chiara")
	people = [&"toni"]
	assert_eq(MindMemory.pick_partner(open, people, seeded_rng()), &"")
	assert_true(Appraisal.will_deal(hidden, &"chiara"))
	assert_false(Appraisal.will_deal(open, &"toni"))
	assert_true(MindMemory.place_cost(open, people) > 1.0, "chi non nasconde gira alla larga")
	people = [&"chiara"]
	assert_eq(MindMemory.place_cost(hidden, people), 1.0)


func test_without_a_label_character_decides() -> void:
	var hot := _mind(&"a", 70.0)
	hot.relationships[&"x"] = Relationship.create(-60.0, 0.0)
	assert_false(Loathing.hides(hot, &"x"), "l'impulsivo non nasconde")
	var schemer := _mind(&"b", 30.0, 50.0, 60.0, [&"calcolatore"])
	schemer.relationships[&"x"] = Relationship.create(-60.0, 0.0)
	assert_true(Loathing.hides(schemer, &"x"), "il calcolatore sì")
	var timid := _mind(&"c", 30.0, 50.0, 20.0)
	timid.relationships[&"x"] = Relationship.create(-60.0, 0.0)
	assert_true(Loathing.hides(timid, &"x"), "e chi ha poco coraggio")
	timid.relationships[&"y"] = Relationship.create(-20.0, 0.0)
	assert_false(Loathing.hides(timid, &"y"), "un rancore normale non è detestare")
	assert_false(Loathing.hides(timid, AgentState.PLAYER_ID))


func test_old_hatred_never_becomes_an_outburst_from_nothing() -> void:
	var ctx := WorldContext.new()
	ctx.day = 3
	# impulsivo e apertamente: senza un torto fresco gira alla larga, non fa sfuriate
	var open := _mind(&"ottavio", 70.0, 20.0)
	_hates(open, &"toni", Loathing.MODE_OPEN)
	SocialIntentions.update(open, ctx)
	var held := open.intentions.toward(&"toni")
	assert_true(held != null, "ce l'ha in testa")
	assert_eq(held.kind, Intention.AVOID)
	# di nascosto: ne parla male alle spalle, anche se è uno che parla poco
	var hidden := _mind(&"don_livio", 70.0, 20.0)
	_hates(hidden, &"aldo", Loathing.MODE_HIDDEN)
	SocialIntentions.update(hidden, ctx)
	assert_eq(hidden.intentions.toward(&"aldo").kind, Intention.BADMOUTH)


func test_slander_reaches_only_safe_ears_when_hidden() -> void:
	var ctx := WorldContext.new()
	ctx.day = 3
	var rosa := _mind(&"rosa")
	_hates(rosa, &"chiara", Loathing.MODE_HIDDEN)
	SocialIntentions.update(rosa, ctx)
	var friend := _mind(&"nino")
	friend.relationships[&"chiara"] = Relationship.create(55.0, 50.0)
	assert_eq(Loathing.slander(rosa, friend, 50.0), &"", "a chi le vuole bene non lo dice")
	assert_true(Loathing.holds_tongue(rosa, friend, &"chiara"))
	var other := _mind(&"gigi")
	assert_false(Loathing.holds_tongue(rosa, other, &"chiara"))
	assert_eq(Loathing.slander(rosa, other, 50.0), &"chiara")
	assert_true(other.memory.knows("rosa|badmouthed|chiara"))
	assert_eq(Loathing.slander(rosa, other, 51.0), &"", "una volta sola")
	# chi non nasconde lo dice a tutti, e chi vuole bene all'altro lo guarda storto
	var bill := _mind(&"bill", 30.0, 60.0)
	_hates(bill, &"aldo", Loathing.MODE_OPEN)
	SocialIntentions.update(bill, ctx)
	var fan := _mind(&"pina")
	fan.relationships[&"aldo"] = Relationship.create(50.0, 50.0)
	assert_eq(Loathing.slander(bill, fan, 50.0), &"aldo")
	assert_true(fan.affection_for(&"bill") < 0.0)


func test_an_outburst_drops_the_mask() -> void:
	var a := _mind(&"pina")
	_hates(a, &"gigi", Loathing.MODE_HIDDEN)
	var b := _mind(&"gigi")
	assert_true(SocialIntentions.outburst(a, b, 30.0))
	assert_true(Loathing.detests(a, &"gigi"))
	assert_false(Loathing.hides(a, &"gigi"), "dopo la scenata non nasconde più")


func test_the_village_starts_with_hatreds_both_ways() -> void:
	var hidden := 0
	var open := 0
	for id: String in ["ernesto", "ottavio", "toni", "bill", "aldo", "don_livio", "rosa", "pina"]:
		var mind := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		for other: StringName in mind.relationships:
			if Loathing.detests(mind, other):
				assert_true(Loathing.standing(mind, other))
				if Loathing.hides(mind, other):
					hidden += 1
				else:
					open += 1
	assert_eq(open, 5)
	assert_eq(hidden, 4)
	# e si salva: l'etichetta viaggia con la relazione
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	var back := Relationship.from_dict(JSON.parse_string(JSON.stringify(rosa.relationships[&"chiara"].to_dict())))
	assert_true(back.has_tag(Loathing.TAG_HIDDEN))
