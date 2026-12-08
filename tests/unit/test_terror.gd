extends TestCase
## Lo stato "terrorizzato" (Terror, MoodRules): suo, non verso il giocatore, con una
## causa. Spari sentiti (dal secondo colpo), morti visti, zombie.


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_one_shot_is_not_enough_two_are() -> void:
	var rosa := _mind(&"rosa")
	assert_false(Terror.on_shot(rosa, false, 10.0), "un colpo solo: si gira e basta")
	assert_false(Terror.is_terrified(rosa, 10.0))
	assert_true(Terror.on_shot(rosa, false, 10.05), "al secondo: terrore")
	assert_true(Terror.is_terrified(rosa, 11.0))
	assert_eq(Terror.cause_of(rosa), Terror.CAUSE_SHOTS)
	assert_true(rosa.household.is_cautious(), "si chiude in casa a chiave")
	assert_false(Terror.is_terrified(rosa, 20.0), "poi passa")


func test_shots_far_apart_are_forgotten_and_seeing_counts_double() -> void:
	var a := _mind(&"giulia")
	Terror.on_shot(a, false, 10.0)
	assert_false(Terror.on_shot(a, false, 12.0), "due colpi a ore di distanza non spaventano")
	var b := _mind(&"giulia")
	assert_true(Terror.on_shot(b, true, 10.0), "chi vede sparare si spaventa subito")


func test_more_corpses_more_terror() -> void:
	var a := _mind(&"ernesto")
	var b := _mind(&"ernesto")
	Terror.on_corpse(a, 1, 5.0)
	Terror.on_corpse(b, 3, 5.0)
	assert_true(Terror.is_terrified(a, 6.0))
	assert_eq(Terror.cause_of(a), Terror.CAUSE_CORPSE)
	assert_true(MoodRules.until_of(b, MoodRules.TERRIFIED) > MoodRules.until_of(a, MoodRules.TERRIFIED), "tre morti fanno più paura di uno")


func test_status_survives_save_and_shows_in_debug() -> void:
	var a := _mind(&"rosa")
	Terror.on_corpse(a, 1, 5.0)
	var b := _mind(&"rosa")
	MindSave.load_dict(b, JSON.parse_string(JSON.stringify(SaveCodec.plain(MindSave.to_dict(a)))))
	assert_true(Terror.is_terrified(b, 6.0), "salvato con la mente")
	assert_true(MoodRules.describe(b, 6.0, Terror.CAUSE_NAMES).contains("terrorizzato"))
	assert_eq(MoodRules.describe(b, 50.0), "", "tranquillo: niente riga")


func test_terror_is_a_mood_above_the_scale() -> void:
	var a := _mind(&"rosa")
	var calm := MoodRules.word(a, 5.0)
	assert_true(calm != "terrorizzato")
	Terror.on_corpse(a, 1, 5.0)
	assert_eq(MoodRules.word(a, 6.0), "terrorizzato", "finché dura scavalca contento/scontento")
	assert_eq(MoodRules.word(a, 50.0), MoodRules.scale_word(a.satisfaction), "poi torna la scala")
