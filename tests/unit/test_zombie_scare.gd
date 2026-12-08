extends TestCase
## Il paese e gli zombie (ZombieScare, evento zombie_in_paese): chi ne vede uno ha
## paura, grida, corre a casa e chiude la porta; chi sente gridare fa lo stesso un po'
## meno; il fatto gira come una notizia di paese.


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_seeing_depends_on_light_walls_and_sleep() -> void:
	assert_true(ZombieScare.sees(25.0, 12.0, false, false), "di giorno da lontano")
	assert_false(ZombieScare.sees(25.0, 23.0, false, false), "di notte bisogna essere più vicini")
	assert_true(ZombieScare.sees(10.0, 23.0, false, false))
	assert_false(ZombieScare.sees(10.0, 23.0, true, false), "da dentro casa solo se è sotto la finestra")
	assert_true(ZombieScare.sees(3.0, 23.0, true, false))
	assert_false(ZombieScare.sees(1.0, 12.0, false, true), "chi dorme non vede")


func test_who_sees_one_is_scared_locks_up_and_remembers() -> void:
	var rosa := _mind(&"rosa")
	var now := 50.0
	var mood := rosa.agent.mood_bonus
	assert_true(ZombieScare.on_alarm(rosa, true, &"piazzetta", now), "spavento nuovo: lo grida")
	assert_true(ZombieScare.is_panicking(rosa, now + 1.0), "corre a casa")
	assert_false(ZombieScare.is_panicking(rosa, now + 5.0), "poi le passa")
	assert_true(rosa.household.is_cautious(), "porta chiusa a chiave")
	assert_true(rosa.agent.mood_bonus < mood - 5.0, "le resta addosso")
	var m := rosa.memory.memories.filter(func(x: Memory) -> bool: return x.verb == ZombieScare.VERB)
	assert_eq(m.size(), 1, "un ricordo")
	assert_true((m[0] as Memory).emotional_weight < -15.0, "brutto")
	assert_false(ZombieScare.on_alarm(rosa, true, &"piazzetta", now + 0.1), "finché ha paura non lo grida di nuovo")
	assert_eq(rosa.memory.memories.filter(func(x: Memory) -> bool: return x.verb == ZombieScare.VERB).size(), 1, "né lo ricorda due volte")


func test_hearing_the_shout_scares_less_and_does_not_shout() -> void:
	var a := _mind(&"giulia")
	var b := _mind(&"giulia")
	ZombieScare.on_alarm(a, true, &"piazzetta", 10.0)
	assert_false(ZombieScare.on_alarm(b, false, &"piazzetta", 10.0), "chi ha solo sentito non grida")
	assert_true(ZombieScare.is_panicking(b, 10.5))
	var wa: float = MoodRules.until_of(a, MoodRules.TERRIFIED)
	var wb: float = MoodRules.until_of(b, MoodRules.TERRIFIED)
	assert_true(wb < wa, "ha meno paura di chi l'ha visto")


func test_only_awake_people_in_earshot_hear_the_shout() -> void:
	var minds := {&"rosa": _mind(&"rosa"), &"ernesto": _mind(&"ernesto"), &"giulia": _mind(&"giulia")}
	var pos := {&"rosa": Vector3.ZERO, &"ernesto": Vector3(10, 0, 0), &"giulia": Vector3(200, 0, 0)}
	var heard := ZombieScare.hearers(minds, pos, Vector3.ZERO, &"rosa")
	assert_eq(heard, [&"ernesto"] as Array[StringName])


func test_the_sighting_is_village_news() -> void:
	assert_true(WorldTalk.PUBLIC.has(ZombieScare.VERB), "lo raccontano anche a te")
	var rosa := _mind(&"rosa")
	ZombieScare.on_alarm(rosa, true, &"piazzetta", 1.0)
	var m: Memory = rosa.memory.memories.filter(func(x: Memory) -> bool: return x.verb == ZombieScare.VERB)[0]
	assert_true(MemoryText.describe(m, {}).contains("sceso in paese"))


func test_the_director_sends_one_down_at_night_only() -> void:
	var s: Storylet = load("res://data/storylets/zombie_in_paese.tres")
	assert_not_null(s)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 23.0
	assert_true(s.can_trigger({}, ctx, DirectorLogic.State.FLAT), "di notte, paese piatto")
	ctx.hour = 14.0
	assert_false(s.can_trigger({}, ctx, DirectorLogic.State.FLAT), "di giorno no")
	ctx.hour = 23.0
	assert_false(s.can_trigger({}, ctx, DirectorLogic.State.TENSE), "non con il paese teso")
	var events := s.apply({}, ctx)
	assert_eq(events.size(), 1)
	assert_eq(StringName(events[0]["kind"]), StoryEffect.ZOMBIE, "lo manda il mondo, non la mente")
	assert_eq(StringName(events[0]["place"]), &"piazzetta")
