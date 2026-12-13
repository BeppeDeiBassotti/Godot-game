extends TestCase
## La voce con Claude (LiveVoice): al modello arriva il carattere, la situazione e la
## battuta decisa dal gioco; i segreti e gli argomenti legati a indizi che il giocatore
## non ha non ci arrivano mai.

const DEF: NpcDefinition = preload("res://data/npcs/ernesto.tres")
const TOPICS: TopicBook = preload("res://data/dialogue/argomenti/ernesto.tres")
## Parole che non devono mai uscire verso il modello per Ernesto.
const NEVER := ["metanfetamina", "laborator", "pacco", "spaccia", "cuocere", "cucina la", "cristall"]


func _mind() -> NpcMind:
	var mind := NpcMind.from_definition(DEF)
	mind.voice = VoiceProfile.for_npc(&"ernesto")
	return mind


## Gli argomenti senza condizioni: quelli che un giocatore appena arrivato può chiedere.
func _open_topics() -> Array[DialogueTopic]:
	var out: Array[DialogueTopic] = []
	for t in TOPICS.topics:
		if t.requires_knowledge.is_empty() and t.requires_any_clue.is_empty() and t.seen_things.is_empty():
			out.append(t)
	return out


func test_ernesto_has_a_card() -> void:
	assert_true(LiveVoice.has_card(&"ernesto"))
	assert_false(LiveVoice.card_for(&"ernesto").pilot_only)
	assert_true(LiveVoice.card_for(&"bill").pilot_only, "la scheda di Bill vale solo con Bill AI acceso")
	assert_false(LiveVoice.has_card(&"rosa"))


func test_prompt_has_character_and_no_secrets() -> void:
	var mind := _mind()
	for rapport: float in [-50.0, 0.0, 40.0, 100.0]:
		var p := LiveVoice.system_prompt(mind, LiveVoice.card_for(&"ernesto"), _open_topics(), rapport, seeded_rng())
		assert_true(p.contains("Ernesto"))
		assert_true(p.contains("Ines") and p.contains("Michele") and p.contains("Contessa"), "la famiglia c'è")
		assert_true(p.contains("neh"), "come parla c'è")
		var low := p.to_lower()
		for w: String in NEVER:
			assert_false(low.contains(w), "'%s' non deve arrivare al modello (intesa %d)" % [w, int(rapport)])
	var stranger := LiveVoice.system_prompt(mind, LiveVoice.card_for(&"ernesto"), _open_topics(), 0.0, seeded_rng())
	assert_true(stranger.contains("Lei"), "al forestiero dà del Lei")
	assert_false(stranger.contains("Non so leggere"), "da forestiero non sa che non sa leggere")
	assert_false(stranger.contains("<<"), "Lei e tu già scelti, niente segni del frasario")


func test_turn_message_carries_what_the_game_decided() -> void:
	var mind := _mind()
	var ctx := WorldContext.new()
	ctx.day = 2
	ctx.hour = 18.5
	var t := LiveVoice.turn_message(mind, null, ctx, " Come va la legna? ", "Bene, neh.", false)
	assert_true(t.contains("martedì"), "il giorno")
	assert_true(t.contains("18:30"), "l'ora")
	assert_true(t.contains("Bene, neh."), "la battuta decisa dal gioco")
	assert_true(t.contains("Come va la legna?"), "la frase del giocatore")
	assert_false(t.contains("LIBERA"))
	assert_true(LiveVoice.turn_message(mind, null, ctx, "boh", "Eh?", true).contains("LIBERA"))


func test_messages_start_with_the_player_and_end_with_the_turn() -> void:
	var history: Array = []
	for i in 40:
		history.append({"role": "user" if i % 2 == 0 else "assistant", "content": str(i)})
	var msgs := LiveVoice.messages(history, "adesso")
	assert_eq(str((msgs[0] as Dictionary).role), "user")
	assert_eq(str((msgs[msgs.size() - 1] as Dictionary).content), "adesso")
	assert_true(msgs.size() <= LiveVoice.HISTORY_MESSAGES + 1)


func test_body_and_response() -> void:
	var body := LiveVoice.request_body("sys", [{"role": "user", "content": "ciao"}])
	assert_eq(str(body.model), "claude-haiku-5-5")
	assert_false(body.has("temperature"), "la versione dell'API non vuole temperature")
	var ok := LiveVoice.read_response({"stop_reason": "end_turn", "content": [{"type": "thinking", "thinking": ""}, {"type": "text", "text": "Ernesto: *si gratta la barba* Cerea, neh."}]}, "Ernesto")
	assert_eq(str(ok.text), "Cerea, neh.")
	assert_eq(str(ok.error), "")
	assert_true(str(LiveVoice.read_response({"stop_reason": "refusal", "content": []}, "Ernesto").error) != "")
	assert_true(str(LiveVoice.read_response({"type": "error", "error": {"message": "x"}}, "Ernesto").error) != "")


func test_key_is_recognised() -> void:
	assert_true(DialogueAiVoice.looks_like_key("  sk-ant-api03-abc "))
	assert_false(DialogueAiVoice.looks_like_key("ciao Ernesto"))
