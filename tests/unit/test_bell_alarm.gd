extends TestCase
## La campana suonata a martello dal giocatore (BellAlarm): tutti si allarmano, gli
## adulti vanno in piazza a vedere, i bambini no, e suonarla di nuovo subito non fa un
## altro allarme. È una bravata, e se ne parla.


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_an_adult_is_alarmed_and_goes_to_the_square() -> void:
	var rosa := _mind(&"rosa")
	var mood := rosa.agent.mood_bonus
	assert_true(BellAlarm.alarm(rosa, AgentState.PLAYER_ID, false, 30.0), "va a vedere")
	assert_true(rosa.agent.mood_bonus < mood, "si spaventa")
	assert_eq(rosa.agenda.place_for(BellAlarm.GO_SEE_ACTION, 30.0), BellAlarm.GO_SEE_PLACE, "in piazza")
	assert_false(BellAlarm.alarm(rosa, AgentState.PLAYER_ID, false, 30.1), "una voce sola in agenda")


func test_children_are_alarmed_but_stay_put() -> void:
	var michele := _mind(&"michele")
	assert_false(BellAlarm.alarm(michele, AgentState.PLAYER_ID, true, 30.0))
	assert_eq(michele.agenda.place_for(BellAlarm.GO_SEE_ACTION, 30.0), &"")


func test_ringing_again_right_away_is_the_same_alarm() -> void:
	var bell := BellAlarm.new()
	assert_true(bell.should_alarm(10.0))
	assert_false(bell.should_alarm(11.0), "ancora la stessa scampanata")
	assert_true(bell.should_alarm(10.0 + BellAlarm.REPEAT_HOURS + 0.1))
	var back := BellAlarm.from_dict(JSON.parse_string(JSON.stringify(bell.to_dict())))
	assert_eq(back.last_alarm, bell.last_alarm, "si salva")


func test_it_is_a_prank_and_village_news() -> void:
	assert_eq(Offense.GRADES[BellAlarm.VERB], Offense.Grade.NUISANCE)
	assert_true(WorldTalk.PUBLIC.has(BellAlarm.VERB))
