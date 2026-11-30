extends TestCase
## Borbottio dei dialoghi: timbro per NPC, umore, sillabe valide.


func test_same_npc_same_voice() -> void:
	var a := BabbleVoice.for_speaker(&"ernesto", 1.0, 50.0)
	var b := BabbleVoice.for_speaker(&"ernesto", 1.0, 50.0)
	assert_almost(a.pitch, b.pitch, 0.001, "la voce non cambia tra una partita e l'altra")


func test_npcs_sound_different() -> void:
	var pitches := {}
	for id: StringName in [&"ernesto", &"rosa", &"giulia", &"don_livio", &"ottavio"]:
		pitches[snappedf(BabbleVoice.for_speaker(id, 1.0, 50.0).pitch, 1.0)] = true
	assert_true(pitches.size() >= 4, "almeno quattro timbri diversi su cinque")


func test_taller_is_lower_and_mood_lifts_voice() -> void:
	var short := BabbleVoice.for_speaker(&"rosa", 0.9, 50.0)
	var tall := BabbleVoice.for_speaker(&"rosa", 1.1, 50.0)
	assert_true(tall.pitch < short.pitch, "chi è più alto ha la voce più grave")
	var happy := BabbleVoice.for_speaker(&"rosa", 1.0, 95.0)
	var sad := BabbleVoice.for_speaker(&"rosa", 1.0, 5.0)
	assert_true(happy.pitch > sad.pitch and happy.speed > sad.speed, "contento = più acuto e svelto")


func test_syllable_is_short_and_in_range() -> void:
	var v := BabbleVoice.for_speaker(&"ottavio", 1.0, 50.0)
	var s := v.syllable(seeded_rng())
	assert_true(s.size() > 500 and s.size() < BabbleVoice.MIX_RATE / 4.0, "dura poche decine di millisecondi: %d" % s.size())
	var peak := 0.0
	for x in s:
		peak = maxf(peak, absf(x))
	assert_true(peak > 0.1 and peak <= 1.0, "si sente e non satura: %s" % peak)
	assert_almost(s[s.size() - 1], 0.0, 0.05, "finisce senza schiocco")
	assert_eq(BabbleVoice.to_pcm16(s).size(), s.size() * 2)
