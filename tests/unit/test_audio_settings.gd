extends TestCase
## Volumi del pannello audio (sim/audio/audio_settings.gd).


func test_defaults_bells_quieter_than_the_rest() -> void:
	var s := AudioSettings.new()
	assert_almost(s.get_volume(&"Generale"), 1.0)
	assert_almost(s.get_volume(&"Effetti"), 1.0)
	assert_true(s.get_volume(&"Campane") < s.get_volume(&"Effetti"), "le campane devono partire più basse")
	assert_true(s.get_volume(&"Animali") < s.get_volume(&"Campane"), "i versi degli animali partono bassi")


func test_volume_is_clamped_and_mute_is_silent() -> void:
	var s := AudioSettings.new()
	s.set_volume(&"Ambiente", 3.0)
	assert_almost(s.get_volume(&"Ambiente"), 1.0)
	s.set_volume(&"Ambiente", 0.0)
	assert_almost(s.db(&"Ambiente"), -80.0)
	s.set_volume(&"Sconosciuto", 0.3)
	assert_almost(s.get_volume(&"Sconosciuto"), 1.0, 0.001, "un bus sconosciuto non si crea")


func test_save_and_load_roundtrip_ignores_garbage() -> void:
	var s := AudioSettings.new()
	s.set_volume(&"Campane", 0.2)
	s.set_volume(&"Effetti", 0.6)
	var t := AudioSettings.new()
	t.from_dict(s.to_dict())
	t.from_dict({"Ambiente": "ciao", "Altro": 0.1})
	assert_almost(t.get_volume(&"Campane"), 0.2)
	assert_almost(t.get_volume(&"Effetti"), 0.6)
	assert_almost(t.get_volume(&"Ambiente"), 1.0)
