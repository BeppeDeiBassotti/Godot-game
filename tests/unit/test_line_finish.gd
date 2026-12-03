extends "res://tests/test_case.gd"
## L'ultimo passo di ogni battuta (LineGrammar.finish): segnaposto, genere della cosa
## nominata, maiuscole; e le parole per l'azione in corso (PlayerTalk.doing_clause).


func test_capital_after_full_stop_and_at_start() -> void:
	assert_eq(LineGrammar.finish("Madonna santa! {arma}! Via.", {"arma": "quella pistola"}), "Madonna santa! Quella pistola! Via.")
	assert_eq(LineGrammar.finish("{arma}. No. giù.", {"arma": "quel coltello"}), "Quel coltello. No. Giù.")


func test_no_capital_after_dots() -> void:
	assert_eq(LineGrammar.tidy("In nomine Patris... metta giù."), "In nomine Patris... metta giù.")
	assert_eq(LineGrammar.tidy("...Davvero? dimmi."), "...Davvero? Dimmi.")


func test_greeting_after_comma_is_lowercase() -> void:
	assert_eq(LineGrammar.tidy("Oh, Buongiorno! Entra."), "Oh, buongiorno! Entra.")
	assert_eq(LineGrammar.tidy("Buongiorno!  Entra."), "Buongiorno! Entra.")


func test_gender_follows_the_thing() -> void:
	var line := "{oggetto} è ((mio|mia))! Dove l'hai trovat((o|a))?"
	assert_eq(LineGrammar.finish(line, {"oggetto": MemoryText.that("Fotografia di Ginevra")}), "Quella fotografia di Ginevra è mia! Dove l'hai trovata?")
	assert_eq(LineGrammar.finish(line, {"oggetto": MemoryText.that("Coltello")}), "Quel coltello è mio! Dove l'hai trovato?")
	assert_eq(LineGrammar.finish("((Lo|La)) metta via.", {"arma": "quell'accetta"}), "La metta via.")
	assert_eq(LineGrammar.finish("((Lo|La)) metta via.", {}), "Lo metta via.")


func test_that_uses_the_common_name_and_keeps_proper_nouns() -> void:
	assert_eq(MemoryText.that("Boletus edulis - porcino"), "quel porcino")
	assert_eq(MemoryText.that("Fotografia di Ginevra"), "quella fotografia di Ginevra")
	assert_eq(MemoryText.that("AK-47"), "quell'AK-47")
	assert_eq(MemoryText.that("Lettere degli altri"), "quelle lettere degli altri")
	assert_eq(MemoryText.that("Zaino"), "quello zaino")
	assert_eq(MemoryText.that("Chiave inglese"), "quella chiave inglese")
	assert_eq(MemoryText.my("Accetta"), "la mia accetta")
	assert_eq(MemoryText.my("Diario del parroco"), "il mio diario del parroco")


func test_every_item_gets_a_sensible_demonstrative() -> void:
	var dir := DirAccess.open("res://data/items")
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var def := load("res://data/items/" + file) as ItemDefinition
		var said := MemoryText.that(def.display_name)
		assert_false(said.contains(" - "), "%s: resta il nome latino in \"%s\"" % [file, said])
		assert_true(said.begins_with("que"), "%s: \"%s\"" % [file, said])


func test_doing_clause() -> void:
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Bere")), "sto bevendo")
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Mangiare all'osteria")), "sto mangiando all'osteria")
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Lavarsi")), "mi sto lavando")
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Fare la spesa")), "sto facendo la spesa")
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Parlare con Ginevra")), "sto parlando con Ginevra")
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Lavorare col portatile (c'è segnale)")), "sto lavorando col portatile")
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Messa del mattino")), "ho da fare: messa del mattino")
	assert_eq(PlayerTalk.doing_clause(PlayerTalk.action_name("Un bicchiere in compagnia")), "ho da fare: un bicchiere in compagnia")
	assert_eq(PlayerTalk.doing_clause(""), "non sto facendo niente")


## Nessuna azione di nessun abitante dà una frase storta: o un gerundio, o "ho da fare".
func test_every_action_of_every_villager_has_a_clause() -> void:
	for id: String in ["ernesto", "rosa", "don_livio", "giulia", "ottavio"]:
		var def := load("res://data/npcs/%s.tres" % id) as NpcDefinition
		for a: NpcAction in def.actions:
			var clause := PlayerTalk.doing_clause(PlayerTalk.action_name(a.display_name))
			assert_true(clause.begins_with("sto ") or clause.begins_with("mi sto ") or clause.begins_with("sono ") or clause.begins_with("ho da fare: "), "%s: %s" % [a.id, clause])
			assert_false(clause.contains("("), "%s: %s" % [a.id, clause])


func test_values_take_the_register_of_the_speaker() -> void:
	var mind := NpcMind.new()
	mind.npc_id = &"rosa"
	mind.voice = VoiceProfile.new()
	mind.voice.address = VoiceProfile.Address.TU
	var values := LineGrammar.registered({"motivo": "mi <<ha|hai>> insultato"}, mind)
	assert_eq(values["motivo"], "mi hai insultato")
	mind.voice.address = VoiceProfile.Address.LEI
	assert_eq(LineGrammar.registered({"motivo": "mi <<ha|hai>> insultato"}, mind)["motivo"], "mi ha insultato")


func test_spoken_clock_rounds_to_five_minutes() -> void:
	assert_eq(Agenda.clock(19.02), "19:00")
	assert_eq(Agenda.clock(15.07), "15:05")
	assert_eq(Agenda.clock(23.99), "00:00")
	assert_eq(Agenda.clock(7.5), "07:30")
