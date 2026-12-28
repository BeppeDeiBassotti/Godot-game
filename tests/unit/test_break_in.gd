extends TestCase
## La porta chiusa a chiave e una cosa urgente di là (BreakIn): chi può sfondarla, il
## soccorritore che non riesce a entrare e corre dall'autorità, il ferito che grida
## cadendo, il soccorso di chi lo ha saputo senza vederlo.

const PLAYER := AgentState.PLAYER_ID


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func _give(mind: NpcMind, item_id: String) -> void:
	var reg := ItemRegistry.new()
	var item := reg.create(load("res://data/items/%s.tres" % item_id) as ItemDefinition, mind.npc_id)
	Inventory.transfer(item, null, mind.agent.inventory, mind.npc_id, 0.0)


func test_only_who_has_a_tool_breaks_the_door() -> void:
	var rosa := _mind(&"rosa")
	assert_false(BreakIn.can_force(rosa, false), "a mani nude non la sfonda")
	assert_true(BreakIn.can_force(rosa, true), "l'autorità sì, a spallate")
	_give(rosa, "accetta")
	assert_true(BreakIn.tool_of(rosa.agent) != null and BreakIn.can_force(rosa, false), "con l'accetta sì")
	assert_false(BreakIn.can_force(_mind(&"michele"), true), "un bambino mai")


func test_a_rescuer_locked_out_runs_to_the_officer() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ettore := _mind(&"ettore")
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"don_livio", ArmedRules.Threat.BLADE, Vector3.ZERO, &"casa_don_livio", 10.0)
	assert_true(book.run_for_help(&"don_livio", ettore, 10.1, rng), "non entra: va a chiamare l'appuntato")
	assert_eq(book.role_of(&"ettore"), AlarmRules.Role.WARN)
	assert_true(book.errand_of(&"ettore") == alarm)
	assert_true(book.informed_of(&"don_livio").has(&"ettore"))
	assert_false(book.run_for_help(&"rosa", ettore, 10.1, rng), "per uno di cui non c'è un'emergenza no")


func test_who_falls_shouts_and_stops_running() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var livio := _mind(&"don_livio")
	var rosa := _mind(&"rosa")
	var minds := {&"don_livio": livio, &"rosa": rosa, &"cuccurullo": _mind(&"cuccurullo")}
	var positions := {&"don_livio": Vector3.ZERO, &"rosa": Vector3(6, 0, 0), &"cuccurullo": Vector3(300, 0, 0)}
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"don_livio", ArmedRules.Threat.BLADE, Vector3.ZERO, &"casa_don_livio", 10.0)
	book.sense(alarm, livio, true, 0.0, 10.0, rng)
	var note := alarm.note_of(&"don_livio")
	# ha deciso, non ha ancora gridato, e finisce a terra
	var now := 10.0
	while note.role == AlarmRules.Role.NONE and now < 10.2:
		now += AlarmRules.hours(0.1)
		book.step(now, minds, positions, rng)
	assert_true(note.role != AlarmRules.Role.NONE and note.shouts == 0, "ha deciso e non ha ancora gridato")
	livio.agent.condition.knock_out(now, 2.0, PLAYER)
	livio._now = now
	book.step(now + AlarmRules.hours(0.1), minds, positions, rng)
	assert_eq(note.role, AlarmRules.Role.NONE, "a terra non scappa e non corre da nessuno")
	assert_true(alarm.note_of(&"rosa") != null, "ma cadendo ha gridato, e Rosa lì vicino lo sa")


func test_who_was_told_goes_to_help_unseen() -> void:
	var rosa := _mind(&"rosa")
	rosa.relationship_with(&"don_livio").adjust_lasting(40.0, 20.0)
	var minds := {&"rosa": rosa}
	var pos := {&"rosa": Vector3(200, 0, 0)}
	assert_eq(Mortality.rescuer_for(minds, &"don_livio", PLAYER, pos, Vector3.ZERO, Vector3(500, 0, 0)), &"", "da lì non lo vede")
	var told: Array[StringName] = [&"rosa"]
	assert_eq(Mortality.rescuer_for(minds, &"don_livio", PLAYER, pos, Vector3.ZERO, Vector3(500, 0, 0), told), &"rosa", "gliel'hanno gridato: ci va")
