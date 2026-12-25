extends TestCase
## Le lampade stanza per stanza (sim/world/room_lights.gd).

const KITCHEN := &"casa_rosa_davanti"
const BEDROOM := &"casa_rosa_camera"


func test_awake_resident_lights_only_his_room() -> void:
	var l := RoomLights.new()
	l.update(21.0, 21.0, {KITCHEN: true}, {})
	assert_true(l.is_lit(KITCHEN), "è sveglio in cucina: luce accesa")
	assert_false(l.is_lit(BEDROOM), "in camera non c'è nessuno")
	l.update(12.0, 36.0, {KITCHEN: true}, {})
	assert_false(l.is_lit(KITCHEN), "di giorno non serve")


func test_light_goes_off_after_leaving_or_falling_asleep() -> void:
	var l := RoomLights.new()
	l.update(22.0, 22.0, {BEDROOM: true}, {})
	l.update(22.0, 22.0 + RoomLights.LEAVE_HOURS * 0.5, {}, {})
	assert_true(l.is_lit(BEDROOM), "appena uscito: ancora accesa")
	l.update(22.1, 22.0 + RoomLights.LEAVE_HOURS * 2.0, {}, {})
	assert_false(l.is_lit(BEDROOM), "dorme o è uscito: spenta")


func test_player_switch() -> void:
	var l := RoomLights.new()
	l.update(23.0, 23.0, {}, {})
	assert_true(l.toggle(KITCHEN, 23.0))
	l.update(1.0, 25.0, {}, {})
	assert_true(l.is_lit(KITCHEN), "accesa a mano: resta accesa anche vuota")
	assert_false(l.toggle(KITCHEN, 25.0))
	l.update(1.0, 25.0, {}, {})
	assert_false(l.is_lit(KITCHEN))
	l.toggle(KITCHEN, 25.0)
	l.update(8.0, 32.0, {}, {})
	assert_false(l.is_lit(KITCHEN), "fa giorno: si spegne")
	assert_true(l.toggle(KITCHEN, 33.0))
	l.update(9.0, 33.0, {}, {})
	assert_true(l.is_lit(KITCHEN), "di giorno si può accendere a mano")


func test_resident_relights_and_player_choice_sticks() -> void:
	var l := RoomLights.new()
	l.update(21.0, 21.0, {KITCHEN: true}, {BEDROOM: true})
	l.toggle(KITCHEN, 21.0)
	l.toggle(BEDROOM, 21.0)
	l.update(21.0, 21.0, {KITCHEN: true}, {BEDROOM: true})
	assert_false(l.is_lit(KITCHEN), "gliel'hai appena spenta")
	l.update(21.1, 21.0 + RoomLights.RELIGHT_HOURS * 2.0, {KITCHEN: true}, {BEDROOM: true})
	assert_true(l.is_lit(KITCHEN), "chi è sveglio la riaccende")
	assert_false(l.is_lit(BEDROOM), "in camera tua resta spenta finché ci stai")
	l.update(21.2, 21.2, {}, {})
	l.update(21.3, 21.3, {}, {BEDROOM: true})
	assert_true(l.is_lit(BEDROOM), "rientrando si riaccende")


func test_who_lights_by_entering() -> void:
	var mine := RoomInfo.new()
	mine.owner_id = AgentState.PLAYER_ID
	var bath := RoomInfo.new()
	bath.owner_id = &"rosa"
	bath.kind = &"bagno"
	var kitchen := RoomInfo.new()
	kitchen.owner_id = &"rosa"
	kitchen.kind = &"cucina"
	assert_true(RoomLights.lights_for_player(mine))
	assert_true(RoomLights.lights_for_player(bath))
	assert_false(RoomLights.lights_for_player(kitchen), "in casa d'altri non accende da solo")
	assert_false(RoomLights.lights_for_player(null))


func test_save_round_trip() -> void:
	var l := RoomLights.new()
	l.update(21.0, 21.0, {KITCHEN: true}, {})
	l.toggle(BEDROOM, 21.0)
	var back := RoomLights.new()
	back.load_dict(JSON.parse_string(JSON.stringify(l.to_dict())))
	assert_true(back.is_lit(KITCHEN))
	assert_true(back.by_hand.has(BEDROOM))
