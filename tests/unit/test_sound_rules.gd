extends TestCase


func test_bell_counts_the_hours_during_the_day() -> void:
	assert_eq(SoundRules.bell_strokes(7), 7)
	assert_eq(SoundRules.bell_strokes(12), 12)
	assert_eq(SoundRules.bell_strokes(15), 3)
	assert_eq(SoundRules.bell_strokes(21), 9)


func test_bell_is_silent_at_night() -> void:
	assert_eq(SoundRules.bell_strokes(22), 0)
	assert_eq(SoundRules.bell_strokes(0), 0)
	assert_eq(SoundRules.bell_strokes(6), 0)


func test_birds_by_day_crickets_by_night() -> void:
	var noon := SoundRules.ambience_mix(12.0)
	assert_almost(noon[&"amb_uccelli"], 1.0)
	assert_almost(noon[&"amb_grilli"], 0.0)
	var night := SoundRules.ambience_mix(23.5)
	assert_almost(night[&"amb_uccelli"], 0.0)
	assert_almost(night[&"amb_grilli"], 1.0)
	var dawn := SoundRules.ambience_mix(6.0)
	assert_almost(dawn[&"amb_uccelli"], 0.5)
	assert_false(noon.has(&"amb_vento"), "niente vento di fondo: sembrava il mare")
	assert_false(night.has(&"amb_vento"))


func test_surface_from_metadata_wins() -> void:
	var names := PackedStringArray(["Terreno"])
	assert_eq(SoundRules.surface_from_names(names, "legno"), &"legno")
	assert_eq(SoundRules.surface_from_names(names, "sbagliata"), &"erba")


func test_surface_from_names() -> void:
	assert_eq(SoundRules.surface_from_names(PackedStringArray(["StaticBody3D", "casa_ernesto"])), &"legno")
	assert_eq(SoundRules.surface_from_names(PackedStringArray(["Fontana"])), &"pietra")
	assert_eq(SoundRules.surface_from_names(PackedStringArray(["Pavimento", "chiesa"])), &"legno")
	assert_eq(SoundRules.surface_from_names(PackedStringArray(["Qualcosa"])), SoundRules.DEFAULT_SURFACE)


func test_quiet_steps_when_crouching() -> void:
	assert_true(SoundRules.step_volume_db(0.2) < SoundRules.step_volume_db(1.0))
	assert_true(SoundRules.step_length(1.0) > SoundRules.step_length(0.5))


func test_variant_never_repeats_the_last_one() -> void:
	var rng := seeded_rng()
	var last := 0
	for i in 50:
		var v := SoundRules.pick_variant(3, rng, last)
		assert_true(v != last, "variante ripetuta")
		assert_true(v >= 0 and v < 3)
		last = v
	assert_eq(SoundRules.pick_variant(1, rng, 0), 0)


func test_sound_files_ogg_and_wav() -> void:
	assert_eq(SoundRules.sound_file("passo_erba_1.ogg"), "passo_erba_1.ogg")
	assert_eq(SoundRules.sound_file("campana.wav.import"), "campana.wav")
	assert_eq(SoundRules.sound_file("passo_erba_1.ogg.import"), "passo_erba_1.ogg")
	assert_eq(SoundRules.sound_file("LEGGIMI.md"), "")
	assert_eq(SoundRules.sound_id("passo_erba_2.ogg"), &"passo_erba")
	assert_eq(SoundRules.sound_id("fendente_katana.ogg"), &"fendente_katana")
	assert_eq(SoundRules.sound_id("campana.wav"), &"campana")


## Ogni suono che il codice chiama per nome deve esistere in assets/audio/,
## registrato (.ogg) o generato (.wav): così un import CC0 non ne perde nessuno.
func test_every_used_sound_exists() -> void:
	var ids: Dictionary = {}
	for file in DirAccess.get_files_at("res://assets/audio/"):
		var f := SoundRules.sound_file(file)
		if f != "":
			ids[SoundRules.sound_id(f)] = true
	for id: StringName in [&"salto", &"atterraggio", &"raccogli", &"posa", &"porta_apri",
			&"porta_chiudi", &"porta_bloccata", &"chiave", &"colpo", &"fendente", &"a_vuoto",
			&"parata", &"parata_perfetta", &"granata_rimbalzo", &"mangia", &"campana",
			&"ricarica", &"esplosione", &"sparo_pistola"]:
		assert_true(ids.has(id), "manca il suono %s" % id)
	for surface: StringName in SoundRules.SURFACES:
		assert_true(ids.has(StringName("passo_" + String(surface))), "mancano i passi su %s" % surface)


func test_noisy_activities_have_a_sound_that_exists() -> void:
	for anim: StringName in SoundRules.ACTIVITY_SOUNDS:
		var cfg := SoundRules.activity_sound(anim)
		assert_eq(cfg.size(), 4, "%s: [suono, periodo, dB, metri]" % anim)
		assert_true(_has_file(cfg[0]), "manca il suono %s (tools/audio/genera_suoni.py)" % cfg[0])
		assert_true(float(cfg[1]) > 0.5, "%s: non una mitragliatrice" % anim)
	assert_true(SoundRules.activity_sound(&"pregare").is_empty(), "pregare è silenzioso")


func test_fixture_and_use_sounds() -> void:
	assert_eq(SoundRules.fixture_sound(&"bere"), &"bevi")
	assert_eq(SoundRules.fixture_sound(&"dormire"), &"")
	assert_eq(SoundRules.fixture_end_sound(&"gabinetto", "Gabinetto"), &"sciacquone")
	assert_eq(SoundRules.fixture_end_sound(&"gabinetto", "Latrina"), &"", "nella latrina non c'è l'acqua")
	assert_eq(SoundRules.fixture_end_sound(&"bere", "Gabinetto"), &"")
	assert_eq(SoundRules.use_sound([&"cibo", &"bevanda"]), &"bevi")
	assert_eq(SoundRules.use_sound([&"cibo"]), &"mangia")
	for id: StringName in [&"bevi", &"acqua", &"sciacquone", &"monete", &"bussa", &"ui_apri", &"ui_chiudi", &"ui_clic", &"pagina", &"fuoco"]:
		assert_true(_has_file(id), "manca il suono %s" % id)


func _has_file(id: StringName) -> bool:
	for file in DirAccess.get_files_at("res://assets/audio/"):
		var f := SoundRules.sound_file(file)
		if f != "" and SoundRules.sound_id(f) == id:
			return true
	return false
