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
