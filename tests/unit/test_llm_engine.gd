extends TestCase
## Il motore del modello dentro il gioco (world/prova_llm/llm_engine.gd): versioni
## fisse dalle fonti ufficiali e impronte SHA-256 controllate.


func test_sources_are_pinned_and_official() -> void:
	assert_true(LlmEngine.ENGINE_URL.begins_with("https://github.com/ggml-org/llama.cpp/releases/download/" + LlmEngine.ENGINE_TAG + "/"))
	assert_true(LlmEngine.MODEL_URL.begins_with("https://huggingface.co/unsloth/gemma-4-E2B-it-GGUF/resolve/"))
	assert_false(LlmEngine.MODEL_URL.contains("/resolve/main/"), "il modello a una revisione fissa, non all'ultima")
	assert_true(LlmEngine.MODEL_URL.ends_with("/" + LlmEngine.MODEL_FILE))
	assert_eq(LlmEngine.ENGINE_SHA256.length(), 64)
	assert_eq(LlmEngine.MODEL_SHA256.length(), 64)


func test_sha_matches() -> void:
	var h := "0611e4e4c9d5fccd1a4a58efde59062dc3859458b15e851b577589cb02e20dc8"
	assert_true(LlmEngine.sha_matches(h, h))
	assert_true(LlmEngine.sha_matches(h.to_upper(), "sha256:" + h))
	assert_false(LlmEngine.sha_matches("", h))
	assert_false(LlmEngine.sha_matches("deadbeef", h))
