extends TestCase
## Quando un segreto esce (scheda 18, S6): la promessa rotta arriva al padrone, e le
## conseguenze scattano una volta sola quando lo sanno tutti.

const S := preload("res://tools/segreti/_base.gd")


func _secret(aftermath: Array[StringName]) -> Secret:
	var s := S.secret(&"forno", &"berto", {
		"title": "Berto ruba la farina", "vague_title": "Il forno di Berto", "kind": Secret.Kind.SMALL,
		"fact_verb": &"embezzled", "fact_object": &"farina", "told_as": "{s} ruba la farina", "stake": 60.0,
	}, [])
	s.aftermath = aftermath
	return s


func _mind(id: StringName) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = id
	m.home_place = StringName("casa_%s" % id)
	return m


func test_nothing_happens_while_it_is_buried() -> void:
	var book := SecretBook.new()
	var s := _secret([SecretAftermath.SHAME])
	var minds := {&"berto": _mind(&"berto")}
	assert_true(SecretAftermath.check(book, s, minds, SecretRules.PUBLIC - 1.0, 10.0, 1).is_empty())
	assert_false(SecretAftermath.is_ashamed(minds[&"berto"], 1))


func test_public_secret_fires_each_entry_once() -> void:
	var book := SecretBook.new()
	var s := _secret([SecretAftermath.SHAME, SecretAftermath.STOPS, &"voce_futura"])
	var berto := _mind(&"berto")
	var minds := {&"berto": berto}
	var fired := SecretAftermath.check(book, s, minds, 80.0, 10.0, 4)
	assert_eq(fired, [SecretAftermath.SHAME, SecretAftermath.STOPS] as Array[StringName], "le voci non ancora fatte restano da scattare")
	assert_true(SecretAftermath.is_ashamed(berto, 4 + SecretAftermath.SHAME_DAYS))
	assert_false(SecretAftermath.is_ashamed(berto, 5 + SecretAftermath.SHAME_DAYS), "la vergogna passa")
	assert_true(CovertRules.is_wary(berto, &"forno", 500), "l'attività nascosta è finita per sempre")
	assert_true(SecretAftermath.check(book, s, minds, 90.0, 11.0, 4).is_empty(), "una volta sola")
	assert_false(book.has_fired(&"forno", &"voce_futura"))


func test_the_ashamed_skips_what_is_out_of_home_but_not_work() -> void:
	var berto := _mind(&"berto")
	berto.workplaces = {&"forno": "fornaio"}
	for row: Array in [[&"carte", &"osteria"], [&"infornare", &"forno"], [&"cena", &"casa_berto"]]:
		var a := NpcAction.new()
		a.id = row[0]
		a.target_place = row[1]
		berto.actions.append(a)
		berto.agenda.add(row[0], String(row[0]), [row[0]] as Array[StringName], 30.0, 1.0, 0.5, 0.5, 2)
	berto.covert[SecretAftermath.SHAME_KEY] = {"scares": 0, "wary_until": 3}
	SecretAftermath.after_plan(berto, 2)
	var outcomes := {}
	for e in berto.agenda.entries:
		outcomes[e["id"]] = e["outcome"]
	assert_eq(outcomes["carte"], CovertRules.GIVEN_UP, "all'osteria non ci va")
	assert_eq(outcomes["infornare"], "PENDING", "il lavoro sì")
	assert_eq(outcomes["cena"], "PENDING", "e a casa sua pure")


func test_owner_learns_of_the_broken_promise_once() -> void:
	var book := SecretBook.new()
	var s := _secret([])
	var berto := _mind(&"berto")
	book.pacts[SecretTalk.pact_key(s, &"berto")] = {"kind": SecretTalk.PACT_SILENCE, "hour": 1.0}
	assert_true(SecretAftermath.betrayal(book, s, berto, 50.0, 5.0) == null, "promessa mantenuta")
	(book.pacts[SecretTalk.pact_key(s, &"berto")] as Dictionary)["broken"] = 4.0
	assert_true(SecretAftermath.betrayal(book, s, berto, 5.0, 5.0) == null, "finché non gira non lo sa")
	var m := SecretAftermath.betrayal(book, s, berto, 30.0, 6.0)
	assert_not_null(m)
	assert_eq(m.verb, SecretTalk.VERB_BETRAYED)
	assert_eq(m.subject, AgentState.PLAYER_ID)
	assert_true(SecretAftermath.betrayal(book, s, berto, 40.0, 7.0) == null, "una volta sola")


func test_worry_follows_what_the_owner_knows_you_know() -> void:
	var book := SecretBook.new()
	var s := _secret([])  # posta 60
	assert_eq(SecretAftermath.worry(book, s, &"berto", 0.0, false), 0.0, "nessuno sa niente")
	var known := SecretAftermath.worry(book, s, &"berto", 0.0, true)
	assert_true(known > 0.0, "sa che lo sai")
	book.pacts[SecretTalk.pact_key(s, &"berto")] = {"kind": SecretTalk.PACT_SILENCE, "hour": 1.0}
	assert_true(SecretAftermath.worry(book, s, &"berto", 0.0, true) < known, "la promessa lo tranquillizza")
	book.pacts[SecretTalk.pact_key(s, &"berto")] = {"kind": SecretTalk.PACT_BLACKMAIL, "hour": 1.0, "count": 1}
	assert_true(SecretAftermath.worry(book, s, &"berto", 0.0, true) > known, "il ricatto no")
	assert_eq(SecretAftermath.worry(book, s, &"berto", SecretRules.PUBLIC, true), 0.0, "quando lo sanno tutti non c'è più niente da temere")


func test_the_worried_owner_suspends_the_hidden_activity() -> void:
	var book := SecretBook.new()
	var s := _secret([])
	var berto := _mind(&"berto")
	var minds := {&"berto": berto}
	SecretAftermath.fret(book, s, minds, 0.0, false, 5)
	assert_false(CovertRules.is_wary(berto, &"forno", 5), "tranquillo: continua")
	book.pacts[SecretTalk.pact_key(s, &"berto")] = {"kind": SecretTalk.PACT_BLACKMAIL, "hour": 1.0, "count": 1}
	var mood := berto.agent.mood_bonus
	SecretAftermath.fret(book, s, minds, 0.0, true, 5)
	assert_true(CovertRules.is_wary(berto, &"forno", 6), "ricattato: per ora lascia perdere")
	assert_false(CovertRules.is_wary(berto, &"forno", 7), "ma solo finché dura il pensiero")
	assert_true(berto.agent.mood_bonus < mood, "e l'umore ne risente")


func test_the_spouse_takes_it_badly_but_stays() -> void:
	var book := SecretBook.new()
	var s := _secret([SecretAftermath.JEALOUSY])
	var berto := _mind(&"berto")
	var lina := _mind(&"lina")
	berto.relationship_with(&"lina").add_tag(Bonds.TAG_COUPLE)
	lina.relationship_with(&"berto").add_tag(Bonds.TAG_COUPLE)
	var before := lina.trust_for(&"berto")
	SecretAftermath.check(book, s, {&"berto": berto, &"lina": lina}, 80.0, 10.0, 2)
	assert_true(lina.trust_for(&"berto") < before - 10.0, "la fiducia crolla")
	assert_eq(Bonds.partner_of(lina), &"berto", "ma restano insieme")


func test_who_denies_forever_never_admits() -> void:
	var book := SecretBook.new()
	var s := _secret([SecretAftermath.DENIES])
	assert_false(SecretAftermath.denies_forever(book, s))
	SecretAftermath.check(book, s, {&"berto": _mind(&"berto")}, 80.0, 10.0, 2)
	assert_true(SecretAftermath.denies_forever(book, s))


func test_the_worried_owner_makes_unfound_proofs_disappear() -> void:
	var book := SecretBook.new()
	var s := S.secret(&"forno", &"berto", {
		"title": "Berto ruba la farina", "vague_title": "Il forno di Berto", "kind": Secret.Kind.SMALL,
		"fact_verb": &"embezzled", "fact_object": &"farina", "told_as": "{s} ruba la farina", "stake": 60.0,
	}, [
		S.place(&"sacchi", &"sacchi", &"forno", 40.0, "Sacchi senza timbro."),
		S.evidence(&"registro", &"registro", &"forno", 60.0, "Il registro non torna."),
		S.evidence(&"ricevute", &"ricevute", &"forno", 60.0, "Le ricevute."),
	])
	var k := PlayerKnowledge.new()
	k.find_clue(&"ricevute", 1.0)
	assert_true(SecretAftermath.hide_evidence(book, s, k, 0.1).is_empty(), "tranquillo: lascia tutto dov'è")
	assert_eq(SecretAftermath.hide_evidence(book, s, k, 0.5), [&"registro"] as Array[StringName], "solo le prove che non hai già trovato")
	assert_true(SecretAftermath.is_gone(book, &"registro"))
	assert_false(SecretAftermath.is_gone(book, &"sacchi"), "un indizio qualunque resta")
	assert_true(SecretAftermath.hide_evidence(book, s, k, 0.9).is_empty(), "una volta sola")


func test_who_makes_amends_is_forgiven_a_little_by_those_who_know() -> void:
	var book := SecretBook.new()
	var s := _secret([SecretAftermath.REMEDY, SecretAftermath.SCENE])
	var berto := _mind(&"berto")
	var lina := _mind(&"lina")
	var fact := s.fact_memory(1.0)
	fact.source = Memory.Source.SEEN
	lina.memory.add(fact)
	var before := lina.memory.find_by_key(s.fact_key()).salience
	var fired := SecretAftermath.check(book, s, {&"berto": berto, &"lina": lina}, 80.0, 10.0, 2)
	assert_true(fired.has(SecretAftermath.SCENE), "la scena la legge chi chiama")
	var after := lina.memory.find_by_key(s.fact_key())
	assert_true(after.apologized, "le ha chiesto scusa")
	assert_true(after.salience < before, "e la cosa pesa meno")


func test_who_is_found_out_keeps_the_job_but_is_discredited() -> void:
	var book := SecretBook.new()
	var s := _secret([SecretAftermath.DISCREDIT])
	var berto := _mind(&"berto")
	berto.workplaces = {&"forno": "fornaio"}
	var lina := _mind(&"lina")
	var before := lina.trust_for(&"berto")
	SecretAftermath.check(book, s, {&"berto": berto, &"lina": lina}, 80.0, 10.0, 2)
	assert_true(lina.trust_for(&"berto") < before - 20.0, "il paese si fida molto meno")
	assert_true(berto.workplaces.has(&"forno"), "ma il posto lo tiene")
