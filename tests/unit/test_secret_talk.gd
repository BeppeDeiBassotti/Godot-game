extends TestCase
## Le leve sui segreti nel dialogo (scheda 18, S5): "Quello che so…", ammettere,
## promettere il silenzio, ricattare, il fatto che diventa raccontabile, i patti rotti.

const S := preload("res://tools/segreti/_base.gd")


func _secret(stake := 60.0, kind := Secret.Kind.SMALL) -> Secret:
	return S.secret(&"forno", &"berto", {
		"title": "Berto ruba la farina", "vague_title": "Il forno di Berto", "kind": kind,
		"fact_verb": &"embezzled", "fact_object": &"farina", "told_as": "{s} ruba la farina", "stake": stake,
	}, [
		S.place(&"sacchi", &"sacchi", &"forno", 40.0, "Sacchi senza timbro."),
		S.evidence(&"registro", &"registro", &"forno", 60.0, "Il registro non torna."),
	])


func _setup(found: Array, stake := 60.0, kind := Secret.Kind.SMALL, courage := 50.0) -> Dictionary:
	var catalog := SecretCatalog.new()
	var secret := _secret(stake, kind)
	catalog.add(secret)
	var mind := NpcMind.new()
	mind.npc_id = &"berto"
	mind.personality = Personality.new()
	# il fegato viene dall'impulsività e dalla poca fiducia (Assault.courage)
	mind.personality.impulsivity = courage
	mind.personality.trust = 100.0 - courage
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng(3)
	ctx.secrets = SecretBook.new()
	ctx.player = AgentState.create(AgentState.PLAYER_ID)
	var payer := mind.agent
	payer.money = 100
	ctx.agents = {&"berto": payer, AgentState.PLAYER_ID: ctx.player}
	var k := PlayerKnowledge.new()
	k.catalog = catalog
	for id: StringName in found:
		k.find_clue(id, 1.0)
	var s := DialogueSession.start(mind, ctx, [], null, ctx.rng, {}, null, k)
	return {"s": s, "ctx": ctx, "secret": secret, "k": k, "mind": mind, "payer": payer}


func _kinds(options: Array[DialogueOption]) -> Array:
	return options.map(func(o: DialogueOption) -> int: return o.kind)


func _acts(options: Array[DialogueOption]) -> Array:
	return options.map(func(o: DialogueOption) -> StringName: return o.act)


func test_the_row_appears_only_with_a_suspicion() -> void:
	var none := _setup([])
	assert_true(SecretTalk.root_options(none["s"]).is_empty(), "senza indizi niente riga")
	var some := _setup([&"sacchi"])
	var s: DialogueSession = some["s"]
	assert_eq(SecretTalk.root_options(s).size(), 1, "con un sospetto compare")
	assert_true(_kinds(s.options()).has(DialogueOption.Kind.OPEN_SECRET), "ed è nell'elenco principale")
	var pick := SecretTalk.pick_options(s)
	assert_eq(pick[0].label, "Il forno di Berto", "chi sospetta vede il titolo vago")
	s.secret_pick = some["secret"]
	assert_eq(_acts(SecretTalk.lever_options(s)), [SecretTalk.CONFRONT], "con un sospetto si può solo metterglielo davanti")


func test_with_proof_he_admits_and_all_levers_open() -> void:
	var d := _setup([&"sacchi", &"registro"], 20.0)
	var s: DialogueSession = d["s"]
	var secret: Secret = d["secret"]
	s.secret_pick = secret
	assert_eq(_acts(SecretTalk.lever_options(s)), [SecretTalk.CONFRONT, SecretTalk.SILENCE, SecretTalk.BLACKMAIL])
	assert_true(SecretTalk.confront_chance(s, secret) > 0.8, "con la prova in mano è quasi sicuro")
	var line := SecretTalk.confront(s, secret, d["ctx"], d["ctx"].rng)
	assert_true(SecretTalk.admitted(s, secret), "ha ammesso: %s" % line)
	assert_false(_acts(SecretTalk.lever_options(s)).has(SecretTalk.CONFRONT), "e non c'è più niente da mettergli davanti")


func test_a_promise_is_a_pact_and_builds_trust() -> void:
	var d := _setup([&"sacchi", &"registro"])
	var s: DialogueSession = d["s"]
	var mind: NpcMind = d["mind"]
	var before := mind.trust_for(AgentState.PLAYER_ID)
	SecretTalk.promise(s, d["secret"], d["ctx"], d["ctx"].rng)
	assert_true(mind.trust_for(AgentState.PLAYER_ID) > before + 10.0, "la fiducia sale in proporzione alla posta")
	var pact: Dictionary = SecretTalk.pact_of(s, d["secret"])
	assert_eq(String(pact["kind"]), SecretTalk.PACT_SILENCE)
	s.secret_pick = d["secret"]
	assert_false(_acts(SecretTalk.lever_options(s)).has(SecretTalk.SILENCE), "non si promette due volte")


func test_the_known_fact_can_be_told_and_telling_breaks_the_promise() -> void:
	var d := _setup([&"sacchi", &"registro"])
	var s: DialogueSession = d["s"]
	var k: PlayerKnowledge = d["k"]
	var secret: Secret = d["secret"]
	var fact := k.rumors.find_by_key(secret.fact_key())
	assert_not_null(fact, "quello che sa per certo lo può raccontare")
	SecretTalk.promise(s, secret, d["ctx"], d["ctx"].rng)
	assert_eq(SecretTalk.told_around(s.secret_book, k.secrets_catalog(), fact, 30.0), 1, "raccontarlo rompe il patto")
	assert_true(SecretTalk.pact_of(s, secret).has("broken"))
	assert_eq(SecretTalk.told_around(s.secret_book, k.secrets_catalog(), fact, 31.0), 0, "una volta sola")


func test_blackmail_pays_once_and_gets_harder() -> void:
	var d := _setup([&"sacchi", &"registro"], 90.0, Secret.Kind.SMALL, 10.0)
	var s: DialogueSession = d["s"]
	var secret: Secret = d["secret"]
	var ctx: WorldContext = d["ctx"]
	var first := SecretTalk.blackmail_chance(s, secret, ctx)
	assert_true(first > 0.8, "pauroso, con la prova e tanto da perdere: %.2f" % first)
	SecretTalk.blackmail(s, secret, ctx, ctx.rng)
	assert_eq(ctx.player.money, SecretTalk.price(secret), "ha pagato")
	assert_eq((d["payer"] as AgentState).money, 100 - SecretTalk.price(secret), "di tasca sua")
	assert_eq(int(SecretTalk.pact_of(s, secret)["count"]), 1)
	assert_true(SecretTalk.blackmail_chance(s, secret, ctx) < first, "la seconda volta è più difficile")
	var facts := s.pending_facts.map(func(m: Memory) -> StringName: return m.verb)
	assert_true(facts.has(SecretTalk.VERB_BLACKMAIL), "e il ricatto è un fatto che resta")
	assert_eq(int(Offense.GRADES[SecretTalk.VERB_BLACKMAIL]), Offense.Grade.VIOLENCE)


func test_a_dark_secret_and_guts_end_in_a_fight() -> void:
	var d := _setup([&"sacchi"], 10.0, Secret.Kind.DARK, 95.0)
	var s: DialogueSession = d["s"]
	var ctx: WorldContext = d["ctx"]
	# solo un sospetto: il ricatto non ha su cosa poggiare
	assert_eq(SecretTalk.blackmail_chance(s, d["secret"], ctx), 0.0)
	SecretTalk.blackmail(s, d["secret"], ctx, ctx.rng)
	assert_eq(ctx.player.money, 0, "non paga")
	assert_eq((d["mind"] as NpcMind).hostility_toward(AgentState.PLAYER_ID), Hostility.Level.HOSTILE, "chi ha fegato e un segreto scuro passa alle mani")
	assert_true(s.over)


func test_pacts_are_saved() -> void:
	var book := SecretBook.new()
	book.pacts[&"forno@berto"] = {"kind": SecretTalk.PACT_BLACKMAIL, "hour": 12.0, "count": 2}
	var back := SecretBook.new()
	back.load_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	assert_eq(int((back.pacts[&"forno@berto"] as Dictionary)["count"]), 2)


func _officer_setup(found: Array) -> Dictionary:
	var d := _setup(found)
	var catalog: SecretCatalog = (d["k"] as PlayerKnowledge).catalog
	var officer := NpcMind.new()
	officer.npc_id = &"appuntato"
	officer.personality = Personality.new()
	officer.workplaces = {Justice.OFFICER_PLACE: "appuntato"}
	var k := PlayerKnowledge.new()
	k.catalog = catalog
	for id: StringName in found:
		k.find_clue(id, 1.0)
	var ctx: WorldContext = d["ctx"]
	d["s"] = DialogueSession.start(officer, ctx, [], null, ctx.rng, {}, null, k)
	d["officer"] = officer
	return d


func test_a_crime_can_be_denounced_to_the_officer_with_proof() -> void:
	var d := _officer_setup([&"sacchi", &"registro"])
	var s: DialogueSession = d["s"]
	var secret: Secret = d["secret"]
	var officer: NpcMind = d["officer"]
	assert_true(SecretTalk.secrets(s).has(secret), "all'appuntato si può dire il segreto di un altro")
	s.secret_pick = secret
	assert_eq(_acts(SecretTalk.lever_options(s)), [SecretTalk.DENOUNCE], "e solo denunciarlo")
	assert_eq(SecretTalk.denounce_chance(s, secret), 1.0, "con la prova ci crede")
	SecretTalk.denounce(s, secret, d["ctx"], d["ctx"].rng)
	var m := officer.memory.find_by_key(secret.fact_key())
	assert_not_null(m, "adesso lo sa")
	assert_true(Justice.credible(m), "abbastanza da muoversi")
	assert_true(s.secret_book.has_fired(secret.id, SecretTalk.DENOUNCED))
	assert_false(SecretTalk.secrets(s).has(secret), "non si denuncia due volte")


func test_only_suspicions_or_other_people_cannot_be_denounced() -> void:
	var d := _officer_setup([&"sacchi"])
	assert_true(SecretTalk.secrets(d["s"]).is_empty(), "un sospetto non è una denuncia")
	var berto := _setup([&"sacchi", &"registro"])
	(berto["s"] as DialogueSession).secret_pick = berto["secret"]
	assert_false(_acts(SecretTalk.lever_options(berto["s"])).has(SecretTalk.DENOUNCE), "e non si denuncia al diretto interessato")


func test_the_fearful_owner_offers_money_for_silence_once() -> void:
	var d := _setup([&"sacchi", &"registro"], 80.0, Secret.Kind.SMALL, 10.0)
	var s: DialogueSession = d["s"]
	var secret: Secret = d["secret"]
	var ctx: WorldContext = d["ctx"]
	assert_eq(SecretTalk.opening(s, ctx, ctx.rng), "", "finché non sa che lo sai non offre niente")
	(d["k"] as PlayerKnowledge).find_clue(Clue.confessed_id(secret.id), 2.0)
	assert_true(SecretTalk.opening(s, ctx, ctx.rng) != "", "adesso sì")
	assert_eq(_acts(SecretTalk.offer_options(s)), [SecretTalk.TAKE, SecretTalk.DECLINE])
	SecretTalk.answer_offer(s, true, ctx, ctx.rng)
	assert_eq(ctx.player.money, SecretTalk.price(secret), "ha pagato lui")
	assert_eq(String(SecretTalk.pact_of(s, secret)["kind"]), SecretTalk.PACT_SILENCE, "ed è una promessa")
	assert_true(SecretTalk.offer_options(s).is_empty())
	assert_eq(SecretTalk.opening(s, ctx, ctx.rng), "", "una volta sola")


func test_who_has_guts_does_not_pay_for_silence() -> void:
	var d := _setup([&"sacchi", &"registro"], 80.0, Secret.Kind.SMALL, 95.0)
	(d["k"] as PlayerKnowledge).find_clue(Clue.confessed_id((d["secret"] as Secret).id), 2.0)
	assert_eq(SecretTalk.opening(d["s"], d["ctx"], d["ctx"].rng), "")
