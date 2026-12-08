extends TestCase
## Dialogo a scelta multipla (sim/dialogue/dialogue_session.gd) e tempo di
## attesa dell'affetto (PlayerTalk.gain_affection, debito D5).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")

var mind: NpcMind
var ctx: WorldContext
var books: Array[PhraseBook] = []


func _init() -> void:
	mind = NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	mind.satisfaction = 70.0
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0
	books = [mind.phrase_book, BASE]


func _start() -> DialogueSession:
	return DialogueSession.start(mind, ctx, books, MENU, ctx.rng, {&"rosa": "Rosa"})


func _choice(s: DialogueSession, id: StringName) -> DialogueChoice:
	for c in s.available_choices():
		if c.id == id:
			return c
	return null


func _affection() -> float:
	return mind.affection_for(AgentState.PLAYER_ID)


func test_spamming_dialogue_does_not_raise_affection_forever() -> void:
	for i in 50:
		var s := _start()
		s.choose(_choice(s, &"come_va"), ctx, ctx.rng)
	# saluto, due parole e "come va" contano una volta ciascuno (Warmth): non 50
	assert_true(_affection() <= 4.0, "50 dialoghi nello stesso momento: affetto %s" % _affection())


func test_affection_grows_again_after_cooldown() -> void:
	_start()
	var first := _affection()
	assert_true(first > 0.0, "il primo saluto conta")
	ctx.hour += 0.5
	_start()
	var second := _affection()
	assert_true(second > first, "ripassare a fare due parole è un gesto diverso dal saluto")
	ctx.hour += 0.5
	_start()
	assert_almost(_affection(), second, 0.001, "troppo presto: niente aumento")
	ctx.hour += Warmth.COOLDOWN[&"chiacchiera"]
	_start()
	assert_true(_affection() > second, "dopo l'attesa l'affetto cresce di nuovo")


func test_reading_affection_does_not_create_relationship() -> void:
	mind.relationships.clear()
	assert_almost(mind.affection_for(AgentState.PLAYER_ID), 0.0)
	assert_false(mind.relationships.has(AgentState.PLAYER_ID), "leggere non crea la relazione")


func test_choice_used_once_per_conversation() -> void:
	var s := _start()
	assert_not_null(_choice(s, &"come_va"))
	s.choose(_choice(s, &"come_va"), ctx, ctx.rng)
	assert_eq(_choice(s, &"come_va"), null, "già chiesto")
	assert_not_null(_choice(s, &"cosa_fai"), "le altre restano")


func test_goodbye_ends_dialogue() -> void:
	var s := _start()
	var text := s.choose(_choice(s, &"arrivederci"), ctx, ctx.rng)
	assert_true(s.over, "il dialogo è finito")
	assert_true(text != "" and text != "...", "l'NPC saluta: %s" % text)
	assert_true(s.available_choices().is_empty(), "niente più scelte")


func test_sleeping_npc_only_offers_leave_alone() -> void:
	for a in mind.actions:
		if a.id == &"dormire":
			mind.current = a
	var s := _start()
	assert_true(s.busy, "dorme")
	var ids: Array[StringName] = []
	for c in s.available_choices():
		ids.append(c.id)
	assert_eq(ids, [&"lascia_stare"] as Array[StringName], "scelte con l'NPC che dorme")


func test_insult_hurts_and_is_remembered() -> void:
	var s := _start()
	s.take_facts()
	var before := _affection()
	s.choose(_choice(s, &"insulto"), ctx, ctx.rng)
	assert_true(_affection() < before, "l'insulto fa calare l'affetto anche durante l'attesa")
	var facts := s.take_facts()
	assert_eq(facts.size(), 1, "un fatto da ricordare")
	assert_eq(facts[0].verb, &"insulted")
	assert_true(facts[0].emotional_weight < 0.0, "un ricordo spiacevole")


func test_greeting_mentions_remembered_insult() -> void:
	var rng := seeded_rng()
	for i in 20:
		var line := PhraseBook.pick(books, &"saluto", mind, 10.0, rng)
		assert_eq(line.remembers_verb, &"", "senza ricordo non ne parla: %s" % line.text)
	var m := Memory.new()
	m.subject = AgentState.PLAYER_ID
	m.verb = &"insulted"
	m.object = mind.npc_id
	m.emotional_weight = -40.0
	mind.memory.add(m)
	var found := false
	for i in 30:
		var line := PhraseBook.pick(books, &"saluto", mind, 10.0, rng)
		found = found or line.remembers_verb == &"insulted"
	assert_true(found, "ricordando l'insulto, a volte lo rinfaccia")


func test_tells_rumors_but_not_about_the_player() -> void:
	mind.relationship_with(AgentState.PLAYER_ID).affection = 100.0
	var mine := Memory.new()
	mine.subject = AgentState.PLAYER_ID
	mine.verb = &"took"
	mine.object = &"lampada"
	mine.emotional_weight = 90.0
	mind.memory.add(mine)
	var rumor := Memory.new()
	rumor.subject = &"rosa"
	rumor.verb = &"went_to"
	rumor.object = &"bosco"
	rumor.emotional_weight = 30.0
	mind.memory.add(rumor)
	var told := 0
	for i in 10:
		var s := _start()
		var text := s.choose(_choice(s, &"novita"), ctx, ctx.rng)
		assert_false(text.contains("forestiero"), "non racconta al giocatore cosa ha fatto lui: %s" % text)
		if text.contains("hanno visto Rosa andare verso bosco"):
			told += 1
	assert_true(told >= 5, "con molto affetto racconta quasi sempre: %d su 10" % told)


func test_no_rumors_gives_fallback_line() -> void:
	var s := _start()
	var text := s.choose(_choice(s, &"novita"), ctx, ctx.rng)
	assert_true(text != "...", "senza voci risponde comunque: %s" % text)


func test_every_choice_has_a_reply_in_the_phrase_book() -> void:
	for c in MENU.choices:
		var found := false
		for line in BASE.lines:
			found = found or line.situation == c.reply_situation
		assert_true(found, "manca una frase per la situazione %s (scelta %s)" % [c.reply_situation, c.id])


func test_lie_base_sets_how_often_a_topic_lies() -> void:
	var s := _start()
	var t := DialogueTopic.new()
	t.lie = "Niente."
	var normal := s.lie_chance(t)
	t.lie_base = 0.0
	assert_almost(s.lie_chance(t), maxf(normal - 0.2, 0.0))
	t.lie_base = 90.0
	assert_true(s.lie_chance(t) >= normal)
	assert_true(s.lie_chance(t) <= 0.9)


func test_asking_again_gets_the_short_answer_and_a_new_question_line() -> void:
	var t := DialogueTopic.new()
	t.id = &"prova_formaggio"
	t.question = "Sai di formaggio."
	t.answer_surface = "È il sapone. Sapone al formaggio. Nuovo, nuovo."
	t.again_surface = "Sapone al formaggio!"
	t.question_again = ["Ti ho già detto che sai di formaggio?"]
	var s := _start()
	var first := s.ask_topic(t, ctx, ctx.rng)
	assert_true(first.contains("Nuovo"), first)
	var again := s.ask_topic(t, ctx, ctx.rng)
	assert_true(again.contains("Sapone al formaggio!"), again)
	assert_false(again.contains("Nuovo"), again)
	var line := RepeatTalk.question(t, 1)
	assert_true(line != t.question and (line.ends_with(t.question) or t.question_again.has(line)), line)
	assert_eq(RepeatTalk.question(t, 1), line)


func test_answer_again_falls_back_to_the_full_answer() -> void:
	var t := DialogueTopic.new()
	t.answer_half = "Mezza."
	t.lie = "Bugia lunga."
	assert_eq(t.answer_again(2), "Mezza.")
	assert_eq(t.answer_again(3, true), "Bugia lunga.")
	t.lie_again = "Bugia."
	assert_eq(t.answer_again(3, true), "Bugia.")


func _awkward() -> DialogueTopic:
	var t := DialogueTopic.new()
	t.id = &"prova_scomoda"
	t.question = "Hai una famiglia?"
	t.style = DialogueTopic.Style.AWKWARD
	t.answer_surface = "Ma che ne so, capo."
	t.answer_half = "Un papà ce l'ho."
	t.answer_truth = "Il sindaco è mio padre."
	t.min_rapport_half = 30.0
	t.min_rapport_truth = 70.0
	t.lie = "Sono di passaggio."
	return t


func _rapport_to(value: float) -> void:
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	rel.trust = value
	rel.affection = 0.0
	rel.suspicion = 0.0


## Scomoda: chi è disonesto prima mente, poi con più stima ammette a metà, poi confessa.
func test_awkward_question_goes_lie_then_half_then_truth() -> void:
	mind.personality.morality = 10.0
	var t := _awkward()
	_rapport_to(0.0)
	var s := _start()
	assert_true(s.ask_topic(t, ctx, ctx.rng).contains("di passaggio"))
	assert_true(bool(mind.topic_state(t.id)["lied"]))
	assert_true(s.ask_topic(t, ctx, ctx.rng).contains("passaggio"), "richiesta: resta sulla bugia")
	_rapport_to(40.0)
	assert_true(s.ask_topic(t, ctx, ctx.rng).contains("papà"))
	_rapport_to(90.0)
	assert_true(s.ask_topic(t, ctx, ctx.rng).contains("sindaco"))


## Scomoda: chi è onesto non mente, svia.
func test_awkward_question_the_honest_dodges() -> void:
	mind.personality.morality = 80.0
	var t := _awkward()
	_rapport_to(0.0)
	assert_true(_start().ask_topic(t, ctx, ctx.rng).contains("che ne so"))
	assert_false(bool(mind.topic_state(t.id)["lied"]))


## Non scomoda: niente bugie, salvo chi è caotico, che mente per gioco anche a stima piena.
func test_plain_question_lies_only_for_the_chaotic() -> void:
	mind.personality.morality = 0.0
	_rapport_to(90.0)
	var t := _awkward()
	t.style = DialogueTopic.Style.PLAIN
	t.lie_base = 90.0
	for i in 20:
		mind.topic_progress.erase(t.id)
		_start().ask_topic(t, ctx, ctx.rng)
		assert_false(bool(mind.topic_state(t.id)["lied"]), "non caotico: mai")
	mind.personality.traits.append(CharacterTraits.CHAOTIC)
	var lied := 0
	for i in 20:
		mind.topic_progress.erase(t.id)
		_start().ask_topic(t, ctx, ctx.rng)
		lied += 1 if bool(mind.topic_state(t.id)["lied"]) else 0
	assert_true(lied > 5, "caotico: mente spesso (%d su 20)" % lied)
	mind.personality.traits.erase(CharacterTraits.CHAOTIC)
