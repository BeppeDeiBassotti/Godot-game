extends TestCase
## Le voci che si deformano (RumorDistortion, scheda 18 sezione 8).


func _mind(id: StringName, morality: float = 50.0, impulsivity: float = 50.0) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = id
	m.personality = Personality.new()
	m.personality.sociability = 100.0
	m.personality.morality = morality
	m.personality.impulsivity = impulsivity
	return m


func _theft(culprit: StringName = &"gigi", victim: StringName = &"pina") -> Memory:
	var m := Memory.new()
	m.subject = culprit
	m.verb = &"stole_from"
	m.object = victim
	m.place = &"negozio"
	m.emotional_weight = -40.0
	return m


func test_exaggeration_is_marked() -> void:
	var told := _theft().retold(&"rosa", 1.0, seeded_rng())
	assert_true(told.emotional_weight < -40.0, "più grave di com'era")
	assert_true(told.distorted.has(RumorDistortion.WEIGHT))
	assert_true(told.is_true, "esagerata, ma è successo davvero")
	assert_true(_theft().retold(&"rosa", 0.0, seeded_rng()).distorted.is_empty(), "raccontata com'era")


func test_witness_never_mistakes_the_place() -> void:
	var rosa := _mind(&"rosa")
	rosa.workplaces = {&"osteria": "ostessa"}
	var seen := _theft()
	for i in 50:
		var heard := seen.retold(&"rosa", 1.0, seeded_rng(i))
		assert_eq(RumorDistortion.detail(heard, seen, rosa, _mind(StringName("uno_%d" % i))), RumorDistortion.WEIGHT)
		assert_eq(heard.place, &"negozio")


func test_hearsay_can_move_the_place() -> void:
	var rosa := _mind(&"rosa")
	rosa.workplaces = {&"osteria": "ostessa"}
	var source := _theft().retold(&"aldo", 0.0, seeded_rng())
	var moved := 0
	for i in 100:
		var heard := source.retold(&"rosa", 1.0, seeded_rng(i))
		if RumorDistortion.detail(heard, source, rosa, _mind(StringName("uno_%d" % i))) == RumorDistortion.PLACE:
			moved += 1
			assert_eq(heard.place, &"osteria", "un posto che lei conosce")
			assert_true(heard.distorted.has(RumorDistortion.PLACE))
			assert_true(heard.is_true, "un particolare sbagliato non ne fa una bugia")
			assert_eq(heard.key(), source.key(), "è sempre lo stesso fatto")
	assert_true(moved > 30 and moved < 90, "più o meno PLACE_SHARE delle volte: %d" % moved)


func test_never_moves_into_a_home_or_where_the_listener_lives_or_works() -> void:
	var rosa := _mind(&"rosa")
	rosa.home_place = &"camera_rosa"
	rosa.workplaces = {&"osteria": "ostessa"}
	var visit := _theft(&"gigi", &"aldo")
	visit.place = &"casa_ernesto"
	rosa.memory.add(visit)
	var source := _theft().retold(&"aldo", 0.0, seeded_rng())
	var gigi := _mind(&"gigi")
	gigi.workplaces = {&"osteria": "oste"}
	for i in 100:
		source.object = StringName("derubato_%d" % i)
		var heard := source.retold(&"rosa", 1.0, seeded_rng(i))
		RumorDistortion.detail(heard, source, rosa, gigi)
		assert_eq(heard.place, &"negozio", "l'unico altro posto è dove lavora lui, o una casa")


func test_never_moves_into_a_home_with_another_name() -> void:
	# la baita di Tóni è casa sua anche se non si chiama "casa_"; e l'elenco vero delle
	# case copre anche i nomi che non si riconoscono
	assert_true(RumorDistortion.is_home(&"baita_margaro"))
	var toni := _mind(&"toni")
	toni.home_place = &"rifugio"
	var homes := RumorDistortion.homes_of({&"toni": toni, &"rosa": _mind(&"rosa")})
	assert_eq(homes, [&"rifugio"] as Array[StringName])
	var rosa := _mind(&"rosa")
	for place: StringName in [&"baita_margaro", &"rifugio"]:
		var visit := _theft(&"gigi", &"aldo")
		visit.place = place
		rosa.memory.add(visit)
	var source := _theft().retold(&"aldo", 0.0, seeded_rng())
	for i in 100:
		source.object = StringName("derubato_%d" % i)
		var heard := source.retold(&"rosa", 1.0, seeded_rng(i))
		RumorDistortion.detail(heard, source, rosa, _mind(&"aldo"), homes)
		assert_eq(heard.place, &"negozio")


func test_no_other_place_no_move() -> void:
	var rosa := _mind(&"rosa")
	var source := _theft().retold(&"aldo", 0.0, seeded_rng())
	var heard := source.retold(&"rosa", 1.0, seeded_rng())
	assert_eq(RumorDistortion.detail(heard, source, rosa, _mind(&"aldo")), RumorDistortion.WEIGHT)


func test_nothing_changes_when_distortion_did_not_fire() -> void:
	var rosa := _mind(&"rosa")
	rosa.workplaces = {&"osteria": "ostessa"}
	var source := _theft().retold(&"aldo", 0.0, seeded_rng())
	var heard := source.retold(&"rosa", 0.0, seeded_rng())
	assert_eq(RumorDistortion.detail(heard, source, rosa, _mind(&"aldo")), &"")
	assert_eq(heard.place, &"negozio")


## Rosa (poca morale) vuole bene a Gigi e non sopporta Bill.
func _rosa_covering() -> NpcMind:
	var rosa := _mind(&"rosa", 10.0)
	rosa.relationship_with(&"gigi").affection = 80.0
	rosa.relationship_with(&"bill").affection = -60.0
	rosa.memory.add(_theft())
	return rosa


func test_scapegoat_needs_low_morals_a_friend_and_an_enemy() -> void:
	var listener := _mind(&"aldo")
	var hits := 0
	for i in 100:
		var fact := _theft(&"gigi", StringName("derubato_%d" % i))
		var goat := RumorDistortion.scapegoat(_rosa_covering(), listener, fact)
		assert_eq(RumorDistortion.scapegoat(_rosa_covering(), listener, fact), goat, "sempre la stessa scelta per lo stesso fatto")
		if goat == &"bill":
			hits += 1
	assert_true(hits > 15 and hits < 70, "qualche volta, non sempre: %d" % hits)
	# una persona per bene non lo fa mai
	var honest := _rosa_covering()
	honest.personality.morality = 70.0
	# senza un nemico non c'è a chi darla
	var no_enemy := _rosa_covering()
	no_enemy.relationship_with(&"bill").affection = 10.0
	# se non stima il colpevole la racconta com'è
	var no_friend := _rosa_covering()
	no_friend.relationship_with(&"gigi").affection = 0.0
	for i in 100:
		var fact := _theft(&"gigi", StringName("derubato_%d" % i))
		assert_eq(RumorDistortion.scapegoat(honest, listener, fact), &"")
		assert_eq(RumorDistortion.scapegoat(no_enemy, listener, fact), &"")
		assert_eq(RumorDistortion.scapegoat(no_friend, listener, fact), &"")


func test_never_blames_listener_victim_or_for_grave_facts() -> void:
	var rosa := _rosa_covering()
	for i in 100:
		var victim := StringName("derubato_%d" % i)
		assert_eq(RumorDistortion.scapegoat(rosa, _mind(&"bill"), _theft(&"gigi", victim)), &"", "non in faccia a lui")
		var murder := _theft(&"gigi", victim)
		murder.verb = &"killed"
		assert_eq(RumorDistortion.scapegoat(rosa, _mind(&"aldo"), murder), &"", "non per un morto")
	assert_eq(RumorDistortion.scapegoat(rosa, _mind(&"aldo"), _theft(&"gigi", &"bill")), &"", "non il derubato")


func test_blamed_version_is_a_lie_with_an_author() -> void:
	var heard := RumorDistortion.blame(_theft(), &"rosa", &"bill", seeded_rng())
	assert_eq(heard.subject, &"bill")
	assert_false(heard.is_true)
	assert_eq(heard.origin, &"rosa", "l'ha messa in giro lei")
	assert_true(heard.distorted.has(RumorDistortion.CULPRIT))
	assert_true(heard.key() != _theft().key(), "è un'altra storia")


func test_exchange_spreads_the_blame_and_the_innocent_resents_it() -> void:
	var blamed := 0
	for i in 60:
		var rng := seeded_rng(i)
		var fact := _theft(&"gigi", StringName("derubato_%d" % i))
		var rosa := _rosa_covering()
		rosa.memory.memories.clear()
		rosa.memory.add(fact)
		var aldo := _mind(&"aldo")
		var heard := RumorExchange.tell(rosa, aldo, rng)
		assert_true(aldo.memory.find_by_key(fact.key()) == null, "il male di Gigi non lo racconta mai")
		if heard == null:
			continue
		blamed += 1
		assert_eq(heard.subject, &"bill")
		assert_not_null(rosa.memory.find_by_key(fact.key()), "lei sa com'è andata")
		# la voce arriva a Bill: sa che è falsa e sa chi l'ha messa in giro
		var bill := _mind(&"bill")
		assert_true(RumorExchange.react_to_rumor_about_self(bill, heard.retold(&"aldo", 0.0, rng)))
		assert_true(bill.trust_for(&"rosa") < 0.0)
	assert_true(blamed > 5, "qualche volta dà la colpa a Bill: %d" % blamed)


func test_other_versions_and_notebook() -> void:
	var pk := PlayerKnowledge.new()
	var real := _theft().retold(&"aldo", 0.0, seeded_rng())
	var fake := RumorDistortion.blame(_theft(), &"rosa", &"bill", seeded_rng())
	pk.hear(real)
	pk.hear(fake)
	assert_eq(RumorDistortion.other_versions(pk.rumors, real).size(), 1)
	for row in Notebook.rumors(pk, {&"bill": "Bill", &"gigi": "Gigi"}):
		var others: Array = row["others"]
		assert_eq(others.size(), 1)
		assert_eq(others[0], "Gigi" if row["about"] == &"bill" else "Bill")


func test_two_thefts_on_different_days_are_not_versions() -> void:
	# due furti veri alla stessa persona, in giorni diversi, sono due fatti
	var pk := PlayerKnowledge.new()
	var first := _theft(&"gigi")
	first.game_time = 10.0
	var second := _theft(&"bill")
	second.game_time = 100.0
	pk.hear(first.retold(&"aldo", 0.0, seeded_rng()))
	pk.hear(second.retold(&"aldo", 0.0, seeded_rng()))
	assert_true(RumorDistortion.other_versions(pk.rumors, pk.rumors.memories[0]).is_empty())
	for row in Notebook.rumors(pk, {}):
		assert_true((row["others"] as Array).is_empty(), "nessun \"altri dicono\"")
	# la versione nata da una colpa scaricata tiene l'ora del fatto vero
	var fake := RumorDistortion.blame(first, &"rosa", &"toni", seeded_rng())
	pk.hear(fake)
	var versions := RumorDistortion.other_versions(pk.rumors, pk.rumors.find_by_key(fake.key()))
	assert_eq(versions.size(), 1)
	assert_eq(versions[0].subject, &"gigi")


func test_distorted_survives_save() -> void:
	var heard := RumorDistortion.blame(_theft(), &"rosa", &"bill", seeded_rng())
	var back := Memory.from_dict(JSON.parse_string(JSON.stringify(heard.to_dict())))
	assert_true(back.distorted.has(RumorDistortion.CULPRIT))
	assert_true(Memory.from_dict({}).distorted.is_empty(), "un salvataggio vecchio si carica")


# --- Niente assurdità, e l'opzione per spegnerle ------------------------------------

func _heard(verb: StringName, place: StringName) -> Memory:
	var m := _theft()
	m.verb = verb
	m.place = place
	return m.retold(&"aldo", 0.0, seeded_rng())


func test_a_story_never_outgrows_its_grade() -> void:
	var source := _theft()
	var m := source
	for i in 6:
		var next := m.retold(StringName("uno_%d" % i), 1.0, seeded_rng(i))
		RumorDistortion.cap_weight(next, m)
		m = next
	assert_almost(m.emotional_weight, -RumorDistortion.WEIGHT_CAP[Offense.Grade.THEFT], 0.01, "un furto resta un furto")
	var chair := _theft()
	chair.verb = &"moved_thing"
	chair.emotional_weight = -10.0
	m = chair
	for i in 6:
		var next := m.retold(StringName("uno_%d" % i), 1.0, seeded_rng(i))
		RumorDistortion.cap_weight(next, m)
		m = next
	assert_true(absf(m.emotional_weight) <= 30.0, "una sedia spostata non diventa un fatto grave: %.1f" % m.emotional_weight)
	# non la fa mai pesare meno di com'era arrivata
	var heavy := _theft()
	heavy.emotional_weight = -90.0
	var told := heavy.retold(&"rosa", 1.0, seeded_rng())
	RumorDistortion.cap_weight(told, heavy)
	assert_almost(told.emotional_weight, -90.0, 0.01)


func test_place_bound_and_violent_facts_never_move() -> void:
	var rosa := _mind(&"rosa")
	rosa.workplaces = {&"osteria": "ostessa"}
	var fixed: Array[Memory] = [_heard(&"forced_lock", &"negozio"), _heard(&"climbed_window", &"negozio"),
		_heard(&"killed", &"negozio"), _heard(&"hit", &"negozio"), _heard(&"stole_from", &"casa_ernesto")]
	for source in fixed:
		assert_false(RumorDistortion.can_move(source), "%s a %s resta dov'è" % [source.verb, source.place])
		for i in 30:
			var heard := source.retold(&"rosa", 1.0, seeded_rng(i))
			RumorDistortion.detail(heard, source, rosa, _mind(StringName("uno_%d" % i)))
			assert_eq(heard.place, source.place)
	assert_true(RumorDistortion.can_move(_heard(&"stole_from", &"negozio")), "un furto in bottega sì")


func _blamed(rules: RumorDistortion.Setup, verb: StringName = &"stole_from") -> int:
	var n := 0
	for i in 100:
		var fact := _theft(&"gigi", StringName("derubato_%d" % i))
		fact.verb = verb
		if RumorDistortion.scapegoat(_rosa_covering(), _mind(&"aldo"), fact, rules) == &"bill":
			n += 1
	return n


func test_the_lie_must_stand_up() -> void:
	var rules := RumorDistortion.Setup.new()
	assert_true(_blamed(rules) > 15, "di solito ogni tanto scarica su Bill")
	rules.off_limits = [&"bill"] as Array[StringName]
	assert_eq(_blamed(rules), 0, "mai un morto o un bambino")
	rules.off_limits = []
	rules.home_of = {&"bill": &"negozio"}
	assert_eq(_blamed(rules), 0, "mai uno che lì ci abita")
	rules.home_of = {&"bill": &"casa_x"}
	for i in 100:
		rules.home_of[StringName("derubato_%d" % i)] = &"casa_x"
	assert_eq(_blamed(rules), 0, "mai uno che abita con il derubato")
	rules.home_of = {}
	for verb: StringName in RumorDistortion.NEVER_BLAMED:
		assert_eq(_blamed(rules, verb), 0, "%s non si dà a un altro" % verb)


func test_setup_keeps_children_and_the_dead_out() -> void:
	var kid := _mind(&"nino")
	kid.age = 9
	var man := _mind(&"aldo")
	man.age = 60
	man.home_place = &"municipio"
	var rules := RumorDistortion.setup({&"nino": kid, &"aldo": man}, [&"toni"] as Array[StringName])
	assert_true(rules.off_limits.has(&"nino") and rules.off_limits.has(&"toni"))
	assert_false(rules.off_limits.has(&"aldo"))
	assert_eq(rules.home_of[&"aldo"], &"municipio")


func test_switched_off_rumors_pass_unchanged() -> void:
	var off := RumorDistortion.Setup.new()
	off.enabled = false
	assert_eq(_blamed(off), 0, "nessuno dà la colpa a un altro")
	for i in 40:
		var rosa := _mind(&"rosa")
		rosa.personality.sociability = 100.0
		rosa.personality.impulsivity = 100.0
		rosa.workplaces = {&"osteria": "ostessa"}
		rosa.memory.add(_heard(&"stole_from", &"negozio"))
		var heard := RumorExchange.tell(rosa, _mind(StringName("uno_%d" % i)), seeded_rng(i), 0.0, [], off)
		if heard != null:
			assert_almost(heard.emotional_weight, -40.0, 0.01, "com'era")
			assert_eq(heard.place, &"negozio")
			assert_true(heard.distorted.is_empty())
