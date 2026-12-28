extends TestCase
## Segreti (scheda 18, S1): gradi dagli indizi, esposizione calcolata dalle menti,
## chi sa dall'inizio e se lo tiene, salvataggio.

const S := preload("res://tools/segreti/_base.gd")
const ME := AgentState.PLAYER_ID


func _mind(id: StringName) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = id
	m.display_name = String(id).capitalize()
	m.personality = Personality.new()
	return m


func _secret() -> Secret:
	return S.secret(&"doppio_lavoro", &"anna", {
		"title": "Il doppio lavoro di Anna", "vague_title": "Anna di notte esce",
		"fact_verb": &"cooks_drugs", "fact_object": &"cristalli", "known_by": [&"carla"], "involved": [&"berto"],
	}, [
		S.item(&"registro", &"quaderno", 40.0, "Un registro con delle cifre.", true),
		S.place(&"impronte", &"impronte@miniera", &"miniera", 30.0, "Impronte fresche.", {"hours": Vector2(22.0, 5.0)}),
		S.item(&"chiave", &"chiave_strana", 30.0, "Una chiave che apre la cassa.", false, {"needs": [&"impronte"]}),
		S.told(&"ammette", &"a_notte", 80.0, "Me l'ha detto lei."),
	])


func _village(s: Secret) -> Dictionary:
	var cat := SecretCatalog.new()
	cat.add(s)
	var minds := {}
	for id: StringName in [&"anna", &"berto", &"carla", &"dino", &"elsa"]:
		minds[id] = _mind(id)
	SecretRules.seed(cat, minds, 10.0)
	return minds


func test_level_grows_with_clues() -> void:
	var s := _secret()
	var k := PlayerKnowledge.new()
	assert_eq(SecretRules.level(k, s), SecretRules.Level.NONE)
	assert_true(k.find_clue(&"impronte", 5.0, "visto"))
	assert_false(k.find_clue(&"impronte", 6.0), "lo stesso indizio una volta sola")
	assert_eq(SecretRules.level(k, s), SecretRules.Level.SUSPECT)
	k.find_clue(&"registro", 6.0)
	assert_almost(SecretRules.strength(k, s), 70.0)
	assert_eq(SecretRules.level(k, s), SecretRules.Level.KNOWS, "senza il registro addosso lo sa soltanto")
	var carried: Array[StringName] = [&"quaderno"]
	assert_eq(SecretRules.level(k, s, carried), SecretRules.Level.PROOF)
	carried.clear()
	assert_eq(SecretRules.level(k, s, carried), SecretRules.Level.KNOWS, "prova persa: si torna a saperlo")


func test_clue_with_needs_speaks_only_after_the_others() -> void:
	var s := _secret()
	var k := PlayerKnowledge.new()
	k.find_clue(&"chiave", 1.0)
	assert_almost(SecretRules.strength(k, s), 0.0, 0.001, "una chiave senza la porta non dice niente")
	k.find_clue(&"impronte", 2.0)
	assert_almost(SecretRules.strength(k, s), 60.0)
	assert_eq(SecretRules.needs_cycles(s).size(), 0)
	s.clue(&"impronte").needs = [&"chiave"]
	assert_true(SecretRules.needs_cycles(s).has(&"chiave"), "un giro in needs si vede")


func test_told_by_the_owner() -> void:
	var s := _secret()
	var k := PlayerKnowledge.new()
	assert_false(SecretRules.told(k, s, &"altro", 1, 1.0), "una risposta di superficie non dice niente")
	assert_true(SecretRules.told(k, s, &"altro", 2, 1.0))
	assert_eq(SecretRules.level(k, s), SecretRules.Level.SUSPECT, "una mezza verità è un sospetto")
	assert_true(SecretRules.told(k, s, &"a_notte", 3, 2.0))
	assert_true(k.has_clue(&"ammette"), "l'indizio scritto per quell'argomento")
	assert_eq(SecretRules.level(k, s), SecretRules.Level.KNOWS, "una confessione vale come saperlo")
	var bare := S.draft(&"bozza", &"anna", "T", "V", "testo")
	var k2 := PlayerKnowledge.new()
	SecretRules.told(k2, bare, &"x", 3, 1.0)
	assert_eq(SecretRules.level(k2, bare), SecretRules.Level.KNOWS, "anche per una bozza senza indizi")


func test_clue_hours() -> void:
	var c := _secret().clue(&"impronte")
	assert_true(c.valid_at(23.0))
	assert_true(c.valid_at(3.0))
	assert_false(c.valid_at(12.0))
	assert_true(_secret().clue(&"registro").valid_at(12.0), "senza fascia vale sempre")


func test_seed_gives_the_fact_to_who_knows_and_they_keep_it() -> void:
	var s := _secret()
	var minds := _village(s)
	var carla: NpcMind = minds[&"carla"]
	var berto: NpcMind = minds[&"berto"]
	var dino: NpcMind = minds[&"dino"]
	assert_true(carla.memory.knows(s.fact_key()), "chi lo sa dall'inizio parte con il ricordo")
	assert_false(dino.memory.knows(s.fact_key()))
	assert_eq(berto.secrets.size(), 1, "il complice ha il segreto come suo")
	assert_eq((minds[&"anna"] as NpcMind).secrets.size(), 1)
	var cat := SecretCatalog.new()
	cat.add(s)
	SecretRules.seed(cat, minds, 20.0)
	assert_eq(carla.memory.about(&"anna").size(), 1, "richiamata non raddoppia")
	# né chi lo sa né chi c'è dentro lo racconta chiacchierando
	carla.personality.sociability = 100.0
	var rng := seeded_rng()
	for i in 30:
		RumorExchange.tell(carla, dino, rng, 30.0 + i)
	assert_false(dino.memory.knows(s.fact_key()), "se lo tiene")
	assert_true(SecretRules.keeps(carla, carla.memory.find_by_key(s.fact_key())))
	assert_false(SecretRules.keeps(dino, carla.memory.find_by_key(s.fact_key())), "chi non c'entra può raccontarlo")


func test_exposure_is_computed_from_minds() -> void:
	var s := _secret()
	var minds := _village(s)
	var base := SecretRules.exposure(s, minds)
	assert_true(base > 0.0 and base < 50.0, "lo sa solo Carla: %.1f" % base)
	assert_eq(SecretRules.believers(s, minds), [&"carla"] as Array[StringName])
	var heard := s.fact_memory(40.0).retold(&"carla", 0.0, seeded_rng())
	(minds[&"dino"] as NpcMind).memory.add(heard)
	var more := SecretRules.exposure(s, minds)
	assert_true(more > base, "uno in più che ci crede")
	# una diceria poco credibile non conta
	var weak := s.fact_memory(40.0).retold(&"carla", 0.0, seeded_rng())
	weak.reliability = 0.2
	(minds[&"elsa"] as NpcMind).memory.add(weak)
	assert_almost(SecretRules.exposure(s, minds), more)
	# chi sta a cuore al padrone pesa di più
	(minds[&"anna"] as NpcMind).relationship_with(&"dino").affection = 90.0
	assert_true(SecretRules.exposure(s, minds) > more)
	# il giocatore conta per quello che sa, i morti no
	assert_true(SecretRules.exposure(s, minds, SecretRules.Level.KNOWS) > SecretRules.exposure(s, minds))
	weak.reliability = 1.0
	heard.reliability = 1.0
	assert_almost(SecretRules.exposure(s, minds, SecretRules.Level.PROOF), 100.0, 0.001, "lo sanno tutti")
	assert_true(SecretRules.exposure(s, minds, SecretRules.Level.NONE, {&"dino": true}) <= 100.0)
	var draft := S.draft(&"bozza", &"anna", "T", "V", "testo")
	assert_almost(SecretRules.exposure(draft, minds), 0.0, 0.001, "una bozza senza fatto non circola")


func test_book_caches_exposure_for_an_hour_and_saves() -> void:
	var s := _secret()
	var minds := _village(s)
	var book := SecretBook.new()
	var first := book.exposure_of(s, minds, SecretRules.Level.NONE, 10.0)
	(minds[&"dino"] as NpcMind).memory.add(s.fact_memory(10.0))
	assert_almost(book.exposure_of(s, minds, SecretRules.Level.NONE, 10.5), first, 0.001, "entro l'ora è quella di prima")
	assert_true(book.exposure_of(s, minds, SecretRules.Level.NONE, 11.5) > first, "dopo un'ora si ricalcola")
	assert_true(book.exposure_of(s, minds, SecretRules.Level.KNOWS, 11.6) > book.exposure_of(s, minds, SecretRules.Level.NONE, 11.6), "se il giocatore ne sa di più si ricalcola subito")
	assert_true(book.fire(s.id, &"smette"))
	assert_false(book.fire(s.id, &"smette"), "una conseguenza scatta una volta sola")
	book.pacts[s.id] = {"kind": "silenzio", "hour": 12.0}
	var json: Variant = JSON.parse_string(JSON.stringify(book.to_dict()))
	var back := SecretBook.new()
	back.load_dict(json)
	assert_true(back.has_fired(s.id, &"smette"))
	assert_eq(String((back.pacts[s.id] as Dictionary)["kind"]), "silenzio")
	back.load_dict({})
	assert_eq(back.pacts.size(), 0, "un salvataggio senza la sezione parte vuoto")


func test_player_clues_are_saved() -> void:
	var k := PlayerKnowledge.new()
	k.find_clue(&"registro", 12.5, "trovato")
	var json: Variant = JSON.parse_string(JSON.stringify(k.to_dict()))
	var back := PlayerKnowledge.from_dict(json)
	assert_true(back.has_clue(&"registro"))
	assert_almost(float((back.clues[&"registro"] as Dictionary)["hour"]), 12.5)
	assert_eq(PlayerKnowledge.from_dict({}).clues.size(), 0, "un salvataggio vecchio si carica")


func test_old_save_format_drops_stored_exposure() -> void:
	var old := {"format": 1, "sections": {"menti": {"ernesto": {"secrets": {"miniera_1974": 25.0}, "now": 3.0}}}}
	var data := SaveRegistry.migrate(old)
	assert_eq(int(data["format"]), SaveRegistry.FORMAT)
	assert_false((data["sections"]["menti"]["ernesto"] as Dictionary).has("secrets"))
	assert_almost(float(data["sections"]["menti"]["ernesto"]["now"]), 3.0)
	var mind := NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	MindSave.load_dict(mind, {"secrets": {"miniera_1974": 25.0}})
	assert_eq(mind.secrets.size(), SecretCatalog.shared().of(&"ernesto").size(), "i segreti vengono dal catalogo, non dal salvataggio")


func test_accusation_stings_only_while_the_player_does_not_know() -> void:
	var mind := NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
	var k := PlayerKnowledge.new()
	assert_true(SecretRules.hides_from_player(mind, k))
	for s in mind.secrets:
		k.find_clue(Clue.confessed_id(s.id), 1.0)
	assert_false(SecretRules.hides_from_player(mind, k), "quello che sai già non lo punge più")
