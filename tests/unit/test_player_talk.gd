extends TestCase

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")


func _ernesto() -> Array:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	var mind := NpcMind.from_definition(def)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0
	var books: Array[PhraseBook] = [mind.phrase_book, BASE]
	return [mind, ctx, books]


func test_first_greets_then_chats() -> void:
	var e := _ernesto()
	var mind: NpcMind = e[0]
	var rng := seeded_rng()
	PlayerTalk.respond(mind, e[1], e[2], rng)
	assert_almost(mind.last_player_talk, e[1].total_hours(), 0.001, "segna l'ora della chiacchierata")
	var line := PhraseBook.pick(e[2], &"saluto", mind, 10.0, rng)
	assert_not_null(line)
	assert_eq(line.situation, &"saluto")


func test_placeholders_are_filled() -> void:
	var e := _ernesto()
	var text := PlayerTalk.fill("{saluto}, sono {npc}. Sto {azione}.", e[0], 20.0)
	assert_eq(text, "Cerea, sono Ernesto. Sto niente di speciale.", "Ernesto saluta a modo suo (VoiceProfile.greeting)")


func test_sleeping_npc_is_busy() -> void:
	var e := _ernesto()
	var mind: NpcMind = e[0]
	for a in mind.actions:
		if a.id == &"dormire":
			mind.current = a
	var text := PlayerTalk.respond(mind, e[1], e[2], seeded_rng())
	assert_true(text.begins_with("Zzz"), "dorme: %s" % text)
	assert_almost(mind.last_player_talk, -1.0, 0.001, "non conta come chiacchierata")


func test_hostile_npc_never_says_friendly_lines() -> void:
	var e := _ernesto()
	var mind: NpcMind = e[0]
	mind.relationship_with(&"player").affection = -60.0
	var rng := seeded_rng()
	for i in 30:
		var line := PhraseBook.pick(e[2], &"saluto", mind, 10.0, rng)
		assert_true(line.min_affection <= -60.0 and line.max_affection >= -60.0, "frase fuori tono: %s" % line.text)


func test_complains_about_lowest_need() -> void:
	var e := _ernesto()
	var mind: NpcMind = e[0]
	var line := PhraseBook.pick(e[2], &"lamentela", mind, 10.0, seeded_rng(), &"sete")
	assert_not_null(line)
	assert_eq(line.need_id, &"sete")


func test_does_not_repeat_itself() -> void:
	var e := _ernesto()
	var mind: NpcMind = e[0]
	var rng := seeded_rng()
	PlayerTalk.respond(mind, e[1], e[2], rng)  # saluto
	var previous := ""
	for i in 6:
		var text := PlayerTalk.respond(mind, e[1], e[2], rng)
		assert_true(text != previous, "ripete due volte di fila: %s" % text)
		previous = text


# --- lo stato d'animo comanda le parole (PhraseBook.narrow) ---

func _line(text: String, max_affection: float = 100.0, max_satisfaction: float = 100.0, min_satisfaction: float = 0.0, state: StringName = &"") -> DialogueLine:
	var l := DialogueLine.new()
	l.situation = &"saluto"
	l.text = text
	l.max_affection = max_affection
	l.max_satisfaction = max_satisfaction
	l.min_satisfaction = min_satisfaction
	l.mood_state = state
	return l


func test_dark_lines_silence_the_everyday_ones() -> void:
	var plain: Array[DialogueLine] = [_line("a"), _line("b"), _line("c"), _line("d")]
	assert_eq(PhraseBook.narrow(plain).size(), 4, "senza frasi di stato restano tutte")
	var with_enemy: Array[DialogueLine] = plain.duplicate()
	with_enemy.append(_line("nemico", -15.0))
	assert_eq(PhraseBook.narrow(with_enemy).size(), 1, "con chi ce l'ha, solo la frase del rancore")
	var with_low: Array[DialogueLine] = plain.duplicate()
	with_low.append(_line("giù", 100.0, 35.0))
	assert_eq(PhraseBook.narrow(with_low)[0].text, "giù", "giù di morale, solo la frase da giù")
	var with_shaken: Array[DialogueLine] = with_enemy.duplicate()
	with_shaken.append(_line("scosso", 100.0, 100.0, 0.0, MoodRules.SHAKEN))
	assert_eq(PhraseBook.narrow(with_shaken)[0].text, "scosso", "lo spavento viene prima del rancore")


func test_bright_lines_win_only_when_there_are_enough() -> void:
	var few: Array[DialogueLine] = [_line("a"), _line("b"), _line("su1", 100.0, 100.0, 70.0), _line("su2", 100.0, 100.0, 70.0)]
	assert_eq(PhraseBook.narrow(few).size(), 4, "due frasi da contento non bastano: le ripeterebbe")
	few.append(_line("su3", 100.0, 100.0, 70.0))
	assert_eq(PhraseBook.narrow(few).size(), PhraseBook.BRIGHT_MIN, "da tre in su, nelle giornate buone dice quelle")


func test_shaken_line_needs_the_shaken_state() -> void:
	var e := _ernesto()
	var mind: NpcMind = e[0]
	var l := _line("scosso", 100.0, 100.0, 0.0, MoodRules.SHAKEN)
	assert_false(l.matches(&"saluto", mind, 10.0, &""), "tranquillo: la frase da scosso non vale")
	assert_true(l.matches(&"saluto", mind, 10.0, &"", &"", MoodRules.SHAKEN))


func test_enemy_of_every_villager_never_greets_warmly() -> void:
	for id: String in ["ernesto", "rosa", "aldo", "pina", "bill", "michele"]:
		var mind := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		mind.relationship_with(&"player").affection = -60.0
		var books: Array[PhraseBook] = [mind.voice.book, mind.phrase_book, BASE]
		var rng := seeded_rng()
		var seen := {}
		for i in 40:
			var line := PhraseBook.pick(books, &"saluto", mind, 10.0, rng)
			assert_true(line.max_affection < 100.0, "%s saluta da amico chi odia: %s" % [id, line.text])
			seen[line.text] = true
			PlayerTalk.note_said(mind, StringName(line.text))
		assert_true(seen.size() >= 3, "%s ha almeno tre saluti da rancore (ne ha %d)" % [id, seen.size()])


func test_shaken_villager_greets_shaken() -> void:
	var mind := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	var books: Array[PhraseBook] = [mind.voice.book, mind.phrase_book, BASE]
	var rng := seeded_rng()
	for i in 10:
		var line := PhraseBook.pick(books, &"saluto", mind, 10.0, rng, &"", &"", MoodRules.SHAKEN)
		assert_eq(line.mood_state, MoodRules.SHAKEN, "scossa, non saluta come sempre: %s" % line.text)


func test_greeting_placeholder_outside_the_dialogue() -> void:
	var e := _ernesto()
	assert_eq(PlayerTalk.with_greeting("{saluto}, {tuo_nome}.", e[0], 20.0), "Cerea, {tuo_nome}.", "al passaggio {saluto} non resta scritto com'è")
	assert_eq(PlayerTalk.with_greeting("Mh.", e[0], 20.0), "Mh.")
	assert_eq(PlayerTalk.with_greeting("{saluto}.", null, 9.0), "Buongiorno.")
