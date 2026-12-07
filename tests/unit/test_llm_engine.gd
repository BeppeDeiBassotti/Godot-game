extends TestCase
## Il motore del modello dentro il gioco (world/prova_llm/llm_engine.gd): quale zip di
## llama.cpp e quale file del modello prende dagli elenchi scaricati.


func test_picks_vulkan_zip_for_windows() -> void:
	assert_true(LlmEngine.engine_asset_matches("llama-b7000-bin-win-vulkan-x64.zip", "Windows"))
	assert_false(LlmEngine.engine_asset_matches("cudart-llama-bin-win-cuda-12.4-x64.zip", "Windows"))
	assert_false(LlmEngine.engine_asset_matches("llama-b7000-bin-win-cuda-12.4-x64.zip", "Windows"))
	assert_false(LlmEngine.engine_asset_matches("llama-b7000-bin-win-vulkan-arm64.zip", "Windows"))
	assert_false(LlmEngine.engine_asset_matches("llama-b7000-bin-ubuntu-vulkan-x64.zip", "Windows"))


func test_picks_ubuntu_zip_elsewhere() -> void:
	assert_true(LlmEngine.engine_asset_matches("llama-b7000-bin-ubuntu-vulkan-x64.zip", "Linux"))
	assert_false(LlmEngine.engine_asset_matches("llama-b7000-bin-ubuntu-vulkan-x64.tar.gz", "Linux"))


func test_picks_plain_q4_k_m_model() -> void:
	var names: Array[String] = ["README.md", "mmproj-F16.gguf", "gemma-4-E2B-it-UD-Q4_K_XL.gguf", "gemma-4-E2B-it-MTP-Q4_K_M.gguf", "gemma-4-E2B-it-Q4_K_M.gguf"]
	assert_eq(LlmEngine.pick_model_file(names, "Q4_K_M"), "gemma-4-E2B-it-Q4_K_M.gguf")
	var none: Array[String] = ["README.md"]
	assert_eq(LlmEngine.pick_model_file(none, "Q4_K_M"), "")
