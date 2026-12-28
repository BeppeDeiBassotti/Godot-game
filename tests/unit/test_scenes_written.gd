extends TestCase
## Le scene scritte a mano (data/dialogue/ink/, scheda 19): ogni strada di ogni scena
## finisce bene, ogni nome (indizi, segreti, oggetti, obiettivi, fatti) esiste davvero, e
## le conseguenze nuove (fatti, voci svelate, conseguenze rimandate, partenze) funzionano.

const SCENES_WANTED := 22


func _npcs() -> Array[StringName]:
	var out: Array[StringName] = []
	for file in DirAccess.get_files_at("res://data/npcs"):
		if file.ends_with(".tres"):
			out.append(StringName(file.get_basename()))
	return out


func _effects(ends: Dictionary) -> Array:
	var out: Array = []
	for ending: StringName in ends:
		for q: Dictionary in ends[ending]:
			out.append(q)
			if q.has("later"):
				out.append(q["later"])
	return out


func test_ogni_strada_di_ogni_scena() -> void:
	var npcs := _npcs()
	var scenes := InkSceneRun.load_dir(InkSceneRun.DIR)
	assert_true(scenes.size() >= SCENES_WANTED, "le scene si caricano tutte (%d)" % scenes.size())
	var catalog := SecretCatalog.shared()
	var clues := {}
	for s in catalog.all():
		clues[StringName("confessato@%s" % s.id)] = true
		for c in s.clues:
			clues[c.id] = true
	for scene in scenes:
		var report := InkSceneCheck.explore(scene, npcs)
		for p in InkSceneCheck.problems_of(report):
			assert_true(false, "%s: %s" % [scene.id, p])
		assert_true(npcs.has(scene.npc_id), "%s: abitante" % scene.id)
		assert_true(scene.secret_id == &"" or catalog.find(scene.secret_id) != null, "%s: segreto" % scene.id)
		assert_false(scene.opens.is_empty(), "%s: quando comincia" % scene.id)
		var goals: Array = (load("res://data/npcs/%s.tres" % scene.npc_id) as NpcDefinition).goals.map(func(g: GoalDefinition) -> StringName: return g.id)
		for q: Dictionary in _effects(report["requests"]):
			var key := StringName(q.get("key", &""))
			match StringName(q["kind"]):
				SceneEffect.CLUE:
					assert_true(clues.has(key), "%s: indizio %s" % [scene.id, key])
				SceneEffect.PACT, SceneEffect.REVEAL, SceneEffect.PAUSE, SceneEffect.DENY:
					assert_true(catalog.find(key) != null, "%s: segreto %s" % [scene.id, key])
				SceneEffect.GIVE, SceneEffect.TAKE:
					assert_true(ItemDefinition.find(key) != null, "%s: oggetto %s" % [scene.id, key])
				SceneEffect.GOAL:
					assert_true(goals.has(key), "%s: obiettivo %s" % [scene.id, key])
				SceneEffect.REMEMBER, SceneEffect.FACT:
					assert_true(MemoryText.VERBS.has(key), "%s: il fatto %s non si sa raccontare" % [scene.id, key])
			for who: String in [String(q.get("subject", "")), String(q.get("object", ""))]:
				if StringName(q["kind"]) in [SceneEffect.BETWEEN, SceneEffect.REGARD, SceneEffect.TRUST, SceneEffect.SUSPICION, SceneEffect.MOOD] and who != "":
					assert_true(npcs.has(StringName(who)), "%s: %s non è un abitante" % [scene.id, who])


func test_parole_delle_conseguenze() -> void:
	var errors: Array[String] = []
	var fact := SceneWords.effect("fatto giocatore mocked ernesto -22 ernesto toni", errors)
	assert_eq(fact.kind, SceneEffect.FACT)
	assert_eq(fact.subject, AgentState.PLAYER_ID)
	assert_eq(fact.text, "ernesto toni")
	var other := SceneWords.effect("stima -8 cuccurullo", errors)
	assert_eq(other.subject, &"cuccurullo")
	var later := SceneWords.effect("dopo domenica svela gemello paese", errors)
	assert_eq(later.kind, SceneEffect.LATER)
	assert_eq(later.later.kind, SceneEffect.REVEAL)
	assert_true(errors.is_empty(), "%s" % [errors])
	assert_eq(SceneWords.effect("dopo mai svela gemello paese", errors), null)
	assert_false(errors.is_empty())


func test_le_conseguenze_rimandate_si_salvano() -> void:
	var book := SceneBook.new()
	var q := SceneWords.effect("dopo 3 stima +10 pina").to_request()
	book.postpone(q, &"nino", &"scena", 10.0)
	var again := SceneBook.new()
	again.load_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(book.to_dict()))))
	assert_true(again.take_due(81.0).is_empty(), "non ancora")
	var due := again.take_due(82.5)
	assert_eq(due.size(), 1)
	assert_eq(due[0]["npc"], &"nino")
	assert_eq(StringName(due[0]["request"]["kind"]), SceneEffect.REGARD)
	assert_eq(StringName(due[0]["request"]["subject"]), &"pina")
	assert_true(again.pending.is_empty())


func test_di_domenica_vuol_dire_la_prossima() -> void:
	# il giorno 1 è un lunedì: la domenica dopo è il giorno 7, alle undici
	var q := SceneWords.effect("dopo domenica umore +20").to_request()
	assert_eq(SceneBook.due_hour(q, 12.0), 6.0 * 24.0 + 11.0)


func test_chi_parte_non_torna() -> void:
	var gone := Departures.new()
	assert_true(gone.record(&"chiara", "Torino", 50.0))
	assert_false(gone.record(&"chiara", "Milano", 60.0), "si parte una volta sola")
	var again := Departures.new()
	again.load_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(gone.to_dict()))))
	assert_true(again.is_gone(&"chiara"))
	assert_eq(again.where_is(&"chiara"), "Torino")


func test_senza_maestra_niente_scuola() -> void:
	var minds := {}
	for id: StringName in [&"michele", &"nino", &"chiara"]:
		minds[id] = NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	Departures.close_school(minds)
	assert_true((minds[&"nino"] as NpcMind).schedule.any(func(c: Commitment) -> bool: return c.action_id == &"scuola"), "con la maestra la scuola resta")
	minds.erase(&"chiara")
	Departures.close_school(minds)
	for id: StringName in minds:
		assert_false((minds[id] as NpcMind).schedule.any(func(c: Commitment) -> bool: return c.action_id == &"scuola"), "%s non va più a scuola" % id)


func test_a_chi_resta_dispiace() -> void:
	var michele := NpcMind.from_definition(load("res://data/npcs/michele.tres"))
	michele.relationship_with(&"chiara").adjust_lasting(60.0, 40.0)
	Departures.on_left({&"michele": michele}, &"chiara")
	assert_true(michele.agent.mood_bonus < -5.0, "umore di Michele: %s" % michele.agent.mood_bonus)
