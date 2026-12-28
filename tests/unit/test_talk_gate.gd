extends TestCase
## TalkGate (scheda 24): chi è terrorizzato o cammina di fretta non apre il dialogo,
## tira dritto con una battuta; il terrore che arriva a dialogo aperto lo fa tagliare.


func _mind(id: StringName) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.agenda.entries.clear()
	for need: Need in m.agent.needs.values():
		need.value = 100.0
	return m


func test_calm_and_still_talks() -> void:
	var rosa := _mind(&"rosa")
	assert_true(TalkGate.check(rosa, 10.0, false).is_empty())
	assert_true(TalkGate.check(rosa, 10.0, true).is_empty(), "cammina ma senza fretta: si ferma")
	assert_false(TalkGate.interruption(rosa, 10.0) != &"")


func test_terrified_never_opens_and_says_why() -> void:
	var rosa := _mind(&"rosa")
	Terror.on_corpse(rosa, 1, 10.0)
	var gate := TalkGate.check(rosa, 10.5, false)
	assert_eq(gate.get("situation"), &"tira_dritto_morti", "anche ferma in casa a tremare: niente chiacchiere")
	assert_eq(gate.get("why"), &"terrore")
	assert_true(TalkGate.interruption(rosa, 10.5) != &"", "se stava parlando, taglia")
	assert_eq(TalkGate.door(rosa, 10.5), &"porta_terrore", "alla porta grida da dentro")
	var giulia := _mind(&"giulia")
	Terror.on_shot(giulia, true, 10.0)
	assert_eq(TalkGate.check(giulia, 10.2, true).get("situation"), &"tira_dritto_spari")


func test_terror_passes_and_talk_comes_back() -> void:
	var rosa := _mind(&"rosa")
	Terror.on_corpse(rosa, 1, 10.0)
	var until := MoodRules.until_of(rosa, MoodRules.TERRIFIED)
	assert_true(TalkGate.check(rosa, until + 0.1, false).is_empty())
	assert_eq(TalkGate.door(rosa, until + 0.1), &"")


func test_hurry_only_while_walking() -> void:
	var chiara := _mind(&"chiara")
	chiara.agenda.add(&"scuola", "La scuola", [&"insegnare"] as Array[StringName], 8.1, 3.0, 0.95)
	var walking := TalkGate.check(chiara, 8.0, true)
	assert_eq(walking.get("situation"), &"tira_dritto_fretta", "va a scuola di corsa: non si ferma")
	assert_true(String((walking["values"] as Dictionary)["motivo"]).contains("la scuola"))
	assert_true(TalkGate.check(chiara, 8.0, false).is_empty(), "ferma: due battute le concede (Hurry)")
	assert_false(TalkGate.interruption(chiara, 8.0) != &"", "la fretta non spezza un dialogo già aperto")


func test_every_situation_has_a_fallback() -> void:
	for situation: StringName in TalkGate.TERROR_SITUATIONS.values():
		assert_true(TalkGate.LINES.has(situation))
	for situation: StringName in [&"tira_dritto_terrore", &"tira_dritto_fretta", &"porta_terrore", &"scappa_dal_dialogo", &"tira_dritto_soccorso", &"tira_dritto_denuncia"]:
		assert_true(TalkGate.LINES.has(situation))


## Scheda 24, A4: una cosa più urgente interrompe anche il dialogo.
func test_urgent_things_come_first() -> void:
	var rosa := _mind(&"rosa")
	rosa.rescuing = &"ottavio"
	assert_eq(TalkGate.check(rosa, 10.0, false).get("situation"), &"tira_dritto_soccorso", "corre a soccorrere: non si ferma")
	assert_eq(TalkGate.interruption(rosa, 10.0), &"tira_dritto_soccorso", "e se stava parlando, taglia")
	Terror.on_corpse(rosa, 1, 10.0)
	assert_eq(TalkGate.interruption(rosa, 10.5), &"tira_dritto_soccorso", "una vita da salvare viene prima della paura")
	rosa.rescuing = &""
	rosa.reporting = &"ottavio"
	assert_eq(TalkGate.interruption(rosa, 10.5), &"tira_dritto_denuncia")
	rosa.reporting = &""
	assert_eq(TalkGate.interruption(rosa, 10.5), &"scappa_dal_dialogo")
