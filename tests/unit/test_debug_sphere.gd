extends TestCase
## La sfera onnisciente (ui/debug_sphere/): la conversazione con Claude (ClaudeChat)
## e gli strumenti di sola lettura (SphereTools). Niente rete: le risposte dell'API
## sono finte, scritte qui.


func _tool_reply() -> Dictionary:
	return {
		"type": "message", "role": "assistant", "stop_reason": "tool_use",
		"content": [
			{"type": "thinking", "thinking": "", "signature": "abc"},
			{"type": "tool_use", "id": "toolu_1", "name": "scheda_abitante", "input": {"chi": "rosa"}},
		],
		"usage": {"input_tokens": 1000, "output_tokens": 50},
	}


func _answer_reply(text: String) -> Dictionary:
	return {"type": "message", "role": "assistant", "stop_reason": "end_turn",
		"content": [{"type": "text", "text": text}], "usage": {"input_tokens": 1200, "output_tokens": 80}}


func test_body_is_a_valid_messages_request() -> void:
	var chat := ClaudeChat.new("sistema", SphereToolList.DEFINITIONS)
	chat.ask("Dov'è Rosa?", "giorno 1")
	var b := chat.body()
	assert_eq(b["model"], "claude-haiku-5-5")
	assert_eq(b["thinking"], {"type": "adaptive"})
	assert_false(b.has("temperature"), "la versione 2026-10-21 non accetta temperature")
	assert_eq((b["messages"] as Array).size(), 1)
	assert_true(str(b["messages"][0]["content"][0]["text"]).contains("[contesto: giorno 1]"))
	assert_true(ClaudeChat.headers("k").has("anthropic-version: 2026-10-21"))
	# si serializza in JSON senza perdere niente
	var back: Variant = JSON.parse_string(JSON.stringify(b))
	assert_true(back is Dictionary)


func test_tool_round_keeps_thinking_and_answers() -> void:
	var chat := ClaudeChat.new("sistema", SphereToolList.DEFINITIONS)
	chat.ask("Perché Rosa è scappata?")
	var step := chat.read_response(_tool_reply())
	assert_eq(step["kind"], "tools")
	assert_eq((step["calls"] as Array).size(), 1)
	assert_eq(step["calls"][0]["name"], "scheda_abitante")
	# il blocco thinking torna nella storia identico
	assert_eq(chat.messages[1]["content"][0]["signature"], "abc")
	chat.add_results([{"id": "toolu_1", "text": "Rosa: terrorizzata", "error": false}])
	var last: Dictionary = chat.messages[-1]
	assert_eq(last["role"], "user")
	assert_eq(last["content"][0]["type"], "tool_result")
	assert_eq(last["content"][0]["tool_use_id"], "toolu_1")
	var done := chat.read_response(_answer_reply("Ha visto uno sparo."))
	assert_eq(done["kind"], "answer")
	assert_eq(done["text"], "Ha visto uno sparo.")
	assert_eq(chat.input_tokens, 2200)
	assert_true(chat.cost_dollars() > 0.0)


func test_failed_question_is_removed_from_history() -> void:
	var chat := ClaudeChat.new()
	chat.ask("prima")
	chat.read_response(_answer_reply("ok"))
	chat.ask("seconda")
	chat.read_response(_tool_reply())
	chat.add_results([{"id": "toolu_1", "text": "x"}])
	chat.abandon_question()
	assert_eq(chat.messages.size(), 2, "resta solo la prima domanda con la sua risposta")
	assert_eq(chat.messages[-1]["role"], "assistant")


func test_api_errors_in_italian() -> void:
	var chat := ClaudeChat.new()
	chat.ask("x")
	var r := chat.read_response({"type": "error", "error": {"type": "authentication_error", "message": "invalid x-api-key"}})
	assert_eq(r["kind"], "error")
	assert_true(str(r["text"]).contains("chiave"))
	var refused := chat.read_response({"type": "message", "stop_reason": "refusal", "content": []})
	assert_eq(refused["kind"], "error")


func test_long_tool_results_are_cut_and_rounds_capped() -> void:
	var chat := ClaudeChat.new()
	chat.ask("x")
	chat.rounds = ClaudeChat.MAX_TOOL_ROUNDS
	chat.add_results([{"id": "t", "text": "a".repeat(ClaudeChat.MAX_RESULT_CHARS + 500)}])
	var blocks: Array = chat.messages[-1]["content"]
	assert_true(str(blocks[0]["content"]).length() < ClaudeChat.MAX_RESULT_CHARS + 100)
	assert_eq(blocks[-1]["type"], "text", "dopo troppi giri chiede di rispondere")


func test_tool_definitions_are_well_formed() -> void:
	var names: Array = []
	for d: Dictionary in SphereToolList.DEFINITIONS:
		assert_true(d.has("name") and d.has("description") and d.has("input_schema"))
		assert_eq(d["input_schema"]["type"], "object")
		names.append(d["name"])
	assert_eq(names.size(), 6)
