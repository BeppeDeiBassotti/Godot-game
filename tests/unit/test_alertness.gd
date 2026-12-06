extends TestCase
## L'allerta generale di un abitante (sim/perception/alertness.gd): scheda 20.

const S := Alertness.State
const R := Alertness.Response
const DOOR := Vector3(12.0, 0.0, -4.0)


func _neutral() -> Personality:
	return Personality.new()


func test_starts_calm() -> void:
	var a := Alertness.new()
	assert_eq(a.state(), S.CALM)
	assert_false(a.has_lead())
	assert_almost(a.attention_factor(), 1.0)
	assert_almost(a.patience_factor(), 1.0)
	assert_almost(a.check_pull(), 0.0)
	assert_eq(a.respond(_neutral(), 50.0, false, true), R.NONE)


func test_stimuli_have_different_weights() -> void:
	var noise := Alertness.new()
	assert_false(noise.raise(&"noise", DOOR, 10.0, _neutral()), "un rumore solo non basta a metterlo in guardia")
	assert_eq(noise.state(), S.CALM)
	var lock := Alertness.new()
	assert_true(lock.raise(&"lock_noise", DOOR, 10.0, _neutral()))
	assert_eq(lock.state(), S.WARY)
	var forced := Alertness.new()
	forced.raise(&"forced_lock", DOOR, 10.0, _neutral())
	assert_eq(forced.state(), S.SEARCHING)
	var shot := Alertness.new()
	shot.raise(&"gunshot", DOOR, 10.0, _neutral())
	assert_eq(shot.state(), S.ALARMED)
	assert_false(Alertness.new().raise(&"non_esiste", DOOR, 10.0), "uno stimolo sconosciuto non fa niente")


func test_every_stimulus_has_a_name() -> void:
	for id: StringName in Alertness.STIMULI:
		assert_true(Alertness.CAUSE_NAMES.has(id), "manca il nome a schermo di %s" % id)
	for id: StringName in Alertness.DANGERS + Alertness.CALL_FOR:
		assert_true(Alertness.STIMULI.has(id), "%s non è uno stimolo" % id)


func test_repeated_noises_add_up_but_not_linearly() -> void:
	var a := Alertness.new()
	a.raise(&"noise", DOOR, 10.0, _neutral())
	var one := a.level
	a.raise(&"noise", DOOR, 10.01, _neutral())
	assert_true(a.level > one and a.level < one * 2.0)
	assert_eq(a.state(), S.WARY, "due rumori di fila: adesso sì")
	for i in 20:
		a.raise(&"noise", DOOR, 10.02, _neutral())
	assert_true(a.level <= 1.0)


func test_distance_scales_the_stimulus() -> void:
	var near := Alertness.new()
	var far := Alertness.new()
	near.raise(&"gunshot", DOOR, 10.0, _neutral(), 1.0)
	far.raise(&"gunshot", DOOR, 10.0, _neutral(), 0.3)
	assert_true(far.level < near.level)
	assert_eq(far.state(), S.WARY)
	assert_false(Alertness.new().raise(&"gunshot", DOOR, 10.0, _neutral(), 0.0), "troppo lontano: niente")


func test_character_changes_sensitivity() -> void:
	var wary := Personality.new()
	wary.trust = 10.0
	var trusting := Personality.new()
	trusting.trust = 90.0
	var a := Alertness.new()
	var b := Alertness.new()
	a.raise(&"lock_noise", DOOR, 10.0, wary)
	b.raise(&"lock_noise", DOOR, 10.0, trusting)
	assert_true(a.level > b.level, "il diffidente si mette in guardia prima")
	assert_almost(Alertness.sensitivity(null), 1.0)
	assert_true(Alertness.sensitivity(wary) <= 1.25 and Alertness.sensitivity(trusting) >= 0.75)


func test_holds_then_calms_down_in_game_hours() -> void:
	var a := Alertness.new()
	a.raise(&"forced_lock", DOOR, 10.0, _neutral())
	var start := a.level
	a.tick(Alertness.HOLD_HOURS * 0.5)
	assert_almost(a.level, start, 0.0001, "per un po' tiene")
	a.tick(Alertness.HOLD_HOURS * 0.5 + 0.5)
	assert_almost(a.level, start - Alertness.DECAY_PER_HOUR * 0.5, 0.001)
	a.tick(5.0)
	assert_almost(a.level, 0.0)
	assert_eq(a.cause, &"", "passato l'allarme non c'è più niente da controllare")
	assert_false(a.has_lead())


func test_unease_lingers_for_days_and_changes_habits() -> void:
	var a := Alertness.new()
	a.raise(&"missing_item", DOOR, 10.0, _neutral())
	a.tick(6.0)
	assert_almost(a.level, 0.0)
	assert_true(a.unease > Alertness.LOCK_AT, "l'allarme è passato, l'inquietudine no")
	assert_true(a.locks_door())
	assert_true(a.sleeps_lightly())
	assert_eq(a.state(), S.CALM, "da sola l'inquietudine non lo tiene in guardia se è poca")
	a.tick(72.0)
	assert_almost(a.unease, 0.0)
	assert_false(a.locks_door())
	assert_false(a.sleeps_lightly())


func test_serious_things_leave_him_wary_for_a_long_time() -> void:
	var a := Alertness.new()
	a.raise(&"body", DOOR, 10.0, _neutral())
	a.tick(8.0)
	assert_eq(a.state(), S.WARY, "dopo un morto resta in guardia anche a mente fredda")
	assert_true(a.hides_spare_key())
	assert_true(a.attention_factor() > 1.0 and a.attention_factor() <= Alertness.MAX_ATTENTION)
	assert_true(a.patience_factor() < 1.0 and a.patience_factor() >= Alertness.MIN_PATIENCE)


func test_rumor_of_a_thief_worries_without_alarming() -> void:
	var a := Alertness.new()
	assert_false(a.raise(&"rumor_thief", Vector3.ZERO, 10.0, _neutral()))
	assert_eq(a.state(), S.CALM)
	assert_true(a.locks_door(), "ma da stasera chiude a chiave")


func test_a_weaker_stimulus_does_not_move_the_lead() -> void:
	var a := Alertness.new()
	a.raise(&"forced_lock", DOOR, 10.0, _neutral(), 1.0, &"casa_ernesto", &"player")
	a.raise(&"noise", Vector3(99, 0, 99), 10.1, _neutral(), 1.0, &"piazza")
	assert_eq(a.cause, &"forced_lock")
	assert_eq(a.stimulus_pos, DOOR)
	assert_eq(a.stimulus_place, &"casa_ernesto")
	assert_eq(a.suspect, &"player")
	# uno più forte sì, e senza un colpevole in vista il sospetto non si eredita
	a.raise(&"gunshot", Vector3(5, 0, 5), 10.2, _neutral(), 1.0, &"piazza")
	assert_eq(a.cause, &"gunshot")
	assert_eq(a.stimulus_place, &"piazza")
	assert_eq(a.suspect, &"")
	# passato del tempo, anche uno debole diventa la cosa da guardare
	a.raise(&"noise", Vector3(1, 0, 1), 10.2 + Alertness.STIMULUS_FRESH_HOURS + 0.1, _neutral())
	assert_eq(a.cause, &"noise")


func test_checking_and_finding_nothing_calms_faster() -> void:
	var a := Alertness.new()
	var b := Alertness.new()
	a.raise(&"forced_lock", DOOR, 10.0, _neutral())
	b.raise(&"forced_lock", DOOR, 10.0, _neutral())
	assert_true(a.has_lead())
	assert_true(a.check_pull() > 0.0)
	a.mark_checked()
	assert_false(a.has_lead(), "c'è già stato")
	assert_almost(a.check_pull(), 0.0)
	a.tick(0.3)
	b.tick(0.3)
	assert_true(a.level < b.level)
	# se invece trova qualcosa resta da guardare
	b.mark_checked(true)
	assert_true(b.has_lead())


func test_check_pull_grows_with_alarm() -> void:
	var wary := Alertness.new()
	wary.raise(&"lock_noise", DOOR, 10.0, _neutral())
	assert_almost(wary.check_pull(), 0.0, 0.0001, "in guardia non si muove ancora")
	var searching := Alertness.new()
	searching.raise(&"forced_lock", DOOR, 10.0, _neutral())
	var alarmed := Alertness.new()
	alarmed.raise(&"explosion", DOOR, 10.0, _neutral())
	assert_true(searching.check_pull() >= 0.4)
	assert_true(alarmed.check_pull() > searching.check_pull())
	assert_true(alarmed.check_pull() <= 1.0)


func test_response_depends_on_courage_and_character() -> void:
	var a := Alertness.new()
	a.raise(&"forced_lock", DOOR, 10.0, _neutral())
	assert_eq(a.state(), S.SEARCHING)
	assert_eq(a.respond(_neutral(), 40.0, false, true), R.CHECK, "chi ha fegato va a vedere")
	assert_eq(a.respond(_neutral(), 10.0, false, true), R.LOCK_UP, "chi non ne ha si chiude in casa")
	assert_eq(a.respond(_neutral(), 10.0, false, false), R.LISTEN, "o resta dov'è, a orecchie tese")
	var curious := Personality.new()
	curious.curiosity = 90.0
	assert_eq(a.respond(curious, 10.0, false, true), R.CHECK, "un curioso ci va lo stesso")
	assert_eq(a.respond(_neutral(), 80.0, true, false), R.FETCH_HELP, "un bambino corre da un grande")
	assert_eq(a.respond(_neutral(), 80.0, true, true), R.LOCK_UP)


func test_danger_is_not_for_the_curious() -> void:
	var a := Alertness.new()
	a.raise(&"gunshot", DOOR, 10.0, _neutral())
	var curious := Personality.new()
	curious.curiosity = 90.0
	assert_eq(a.respond(curious, 10.0, false, false), R.FLEE, "a uno sparo la curiosità non basta")
	assert_eq(a.respond(curious, 10.0, false, true), R.LOCK_UP)
	assert_eq(a.respond(_neutral(), Assault.FIGHT_AT, false, false), R.CHECK)


func test_a_body_sends_people_for_help() -> void:
	var a := Alertness.new()
	a.raise(&"body", DOOR, 10.0, _neutral())
	assert_eq(a.respond(_neutral(), 80.0, false, false), R.FETCH_HELP, "anche il più coraggioso corre ad avvertire")
	var cry := Alertness.new()
	cry.raise(&"cry_for_help", DOOR, 10.0, _neutral(), 1.0)
	cry.raise(&"cry_for_help", DOOR, 10.0, _neutral(), 1.0)
	assert_eq(cry.state(), S.ALARMED)
	assert_eq(cry.respond(_neutral(), 80.0, false, false), R.CHECK, "a un grido chi ha fegato accorre")
	assert_eq(cry.respond(_neutral(), 10.0, false, false), R.FETCH_HELP)


func test_alarm_is_contagious_by_trust() -> void:
	var scared := Alertness.new()
	scared.raise(&"zombie", DOOR, 10.0, _neutral(), 1.0, &"piazza")
	var friend := Alertness.new()
	var stranger := Alertness.new()
	assert_true(friend.catch_from(scared, 1.0, 10.1))
	stranger.catch_from(scared, 0.2, 10.1)
	assert_true(friend.level > stranger.level, "a un amico si crede di più")
	assert_true(friend.level < scared.level, "ma mai quanto chi ha visto")
	assert_eq(friend.cause, &"zombie")
	assert_eq(friend.stimulus_place, &"piazza")
	var calm := Alertness.new()
	assert_false(Alertness.new().catch_from(calm, 1.0, 10.0), "da uno tranquillo non si prende niente")
	assert_false(friend.catch_from(null, 1.0, 10.0))


func test_reassure() -> void:
	var a := Alertness.new()
	a.raise(&"intruder", DOOR, 10.0, _neutral())
	var before := a.level
	a.reassure(0.3)
	assert_almost(a.level, before - 0.3, 0.001)
	a.reassure(5.0)
	assert_almost(a.level, 0.0)
	assert_almost(a.unease, 0.0)


func test_round_trip_through_json() -> void:
	var a := Alertness.new()
	a.raise(&"forced_lock", DOOR, 31.5, _neutral(), 1.0, &"casa_ernesto", &"player")
	a.tick(0.05)
	var b := Alertness.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_almost(b.level, a.level)
	assert_almost(b.unease, a.unease)
	assert_eq(b.cause, &"forced_lock")
	assert_eq(b.stimulus_pos, DOOR)
	assert_eq(b.stimulus_place, &"casa_ernesto")
	assert_almost(b.stimulus_hour, 31.5)
	assert_eq(b.suspect, &"player")
	assert_eq(b.state(), a.state())
	# il tempo di tenuta continua da dov'era
	a.tick(0.1)
	b.tick(0.1)
	assert_almost(b.level, a.level)
	assert_eq(Alertness.from_dict({}).state(), S.CALM, "un salvataggio vecchio: tranquillo")


func test_describe_for_debug() -> void:
	var a := Alertness.new()
	assert_eq(a.describe(10.0), "tranquillo")
	a.raise(&"lock_noise", DOOR, 10.0, _neutral())
	assert_true(a.describe(10.5).contains("rumore di serratura"), a.describe(10.5))
