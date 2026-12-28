extends TestCase
## Le armi tenute in casa (sim/combat/home_guns.gd): chi ne ha una, quando la va a
## prendere, quando spara, e cosa ne pensa il paese.


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


## Un'emergenza con il giocatore colpevole, e quello che ne sa `id`.
func _alarm(id: StringName, kind: StringName, victim: StringName, pos: Vector3, threat: int, knows := true) -> Alarm:
	var a := Alarm.new()
	a.kind = kind
	a.culprit = AgentState.PLAYER_ID
	a.victim = victim
	a.threat = threat
	a.pos = pos
	a.hour = 10.0
	var note := AlarmNote.new()
	note.culprit = AgentState.PLAYER_ID if knows else &""
	note.victim = victim
	a.notes[id] = note
	return a


func _motive(id: StringName, sit: Dictionary, now := 10.1) -> HomeGuns.Motive:
	return HomeGuns.motive(_mind(id), sit, now)


func test_only_three_villagers_keep_a_gun() -> void:
	for id: StringName in [&"ernesto", &"toni", &"don_livio"]:
		assert_true(HomeGuns.owns(id), id)
		assert_true(ItemDefinition.find(HomeGuns.info(id)["item"]) != null, id)
	assert_eq(_motive(&"rosa", {"zombie": true}), HomeGuns.Motive.NONE)


func test_zombies_move_ernesto_and_toni_but_not_the_priest() -> void:
	assert_eq(_motive(&"ernesto", {"zombie": true}), HomeGuns.Motive.ZOMBIE)
	assert_eq(_motive(&"toni", {"zombie": true}), HomeGuns.Motive.ZOMBIE)
	assert_eq(_motive(&"don_livio", {"zombie": true}), HomeGuns.Motive.NONE)


func test_violence_counts_for_family_or_near_home() -> void:
	var far := Vector3(200, 0, 0)
	var gun := ArmedRules.Threat.GUN
	var ines := _alarm(&"ernesto", Alarm.KIND_WOUND, &"ines", far, ArmedRules.Threat.NONE)
	assert_eq(_motive(&"ernesto", {"home": Vector3.ZERO, "alarm": ines}), HomeGuns.Motive.VIOLENCE, "chi tocca l'Ines, anche a mani nude")
	var other := _alarm(&"ernesto", Alarm.KIND_WOUND, &"aldo", far, gun)
	assert_eq(_motive(&"ernesto", {"home": Vector3.ZERO, "alarm": other}), HomeGuns.Motive.NONE, "un altro, lontano: non è affar suo")
	var near := _alarm(&"ernesto", Alarm.KIND_SHOT, &"", Vector3(20, 0, 0), gun)
	assert_eq(_motive(&"ernesto", {"home": Vector3.ZERO, "alarm": near}), HomeGuns.Motive.VIOLENCE, "spari vicino a casa")
	assert_eq(_motive(&"ernesto", {"home": Vector3.ZERO, "alarm": near}, 12.0), HomeGuns.Motive.NONE, "due ore dopo è passata")
	var unknown := _alarm(&"ernesto", Alarm.KIND_SHOT, &"", Vector3(20, 0, 0), gun, false)
	assert_eq(_motive(&"ernesto", {"home": Vector3.ZERO, "alarm": unknown}), HomeGuns.Motive.NONE, "non sa chi è stato")


func test_an_intruder_only_at_night() -> void:
	assert_eq(_motive(&"ernesto", {"player_home": true, "hour": 23.5}), HomeGuns.Motive.INTRUDER)
	assert_eq(_motive(&"ernesto", {"player_home": true, "hour": 15.0}), HomeGuns.Motive.NONE)


func test_toni_defends_his_animals() -> void:
	var goat := _alarm(&"toni", Alarm.KIND_ANIMAL, &"toni", Vector3(200, 0, 0), ArmedRules.Threat.TOOL)
	assert_eq(_motive(&"toni", {"home": Vector3.ZERO, "alarm": goat}), HomeGuns.Motive.BEAST)


func test_a_secret_is_not_a_defence() -> void:
	assert_eq(_motive(&"don_livio", {"secret": true}), HomeGuns.Motive.SECRET)
	assert_false(HomeGuns.is_defence(HomeGuns.Motive.SECRET), "per la miniera è una colpa")
	assert_true(HomeGuns.is_defence(HomeGuns.Motive.INTRUDER))


func test_it_warns_before_shooting_and_never_at_who_leaves() -> void:
	var why := HomeGuns.Motive.VIOLENCE
	assert_false(HomeGuns.may_fire(why, 1.0, 8.0, false), "ha appena avvertito")
	assert_true(HomeGuns.may_fire(why, HomeGuns.WARN_SECONDS, 8.0, false), "è rimasto lì")
	assert_false(HomeGuns.may_fire(why, 30.0, 8.0, true), "se ne sta andando")
	assert_true(HomeGuns.may_fire(why, HomeGuns.RUSH_SECONDS, 2.0, false), "gli viene addosso")
	assert_false(HomeGuns.may_fire(why, 30.0, 40.0, false), "troppo lontano")
	assert_true(HomeGuns.may_fire(HomeGuns.Motive.ZOMBIE, -1.0, 15.0, false), "a uno zombie subito")


func test_each_one_in_his_own_way() -> void:
	assert_true(HomeGuns.first_in_air(&"toni", HomeGuns.Motive.BEAST))
	assert_false(HomeGuns.first_in_air(&"toni", HomeGuns.Motive.SECRET), "vicino al larice no")
	assert_false(HomeGuns.first_in_air(&"ernesto", HomeGuns.Motive.VIOLENCE))
	assert_true(HomeGuns.spread(&"don_livio", 8.0) > HomeGuns.spread(&"ernesto", 8.0) * 2.0, "trema e mira male")


func test_the_alert_ends_and_a_missing_gun_is_not_searched_again() -> void:
	var m := _mind(&"ernesto")
	assert_true(HomeGuns.raise(m, HomeGuns.Motive.ZOMBIE, 10.0), "comincia")
	assert_false(HomeGuns.raise(m, HomeGuns.Motive.ZOMBIE, 10.1), "è già sul chi vive")
	assert_eq(HomeGuns.active(m, 10.2), HomeGuns.Motive.ZOMBIE)
	assert_eq(HomeGuns.active(m, 10.1 + HomeGuns.HOLD_HOURS), HomeGuns.Motive.NONE)
	HomeGuns.not_found(m, 11.0)
	assert_false(HomeGuns.raise(m, HomeGuns.Motive.ZOMBIE, 12.0), "non c'è: non ci torna")
	assert_true(HomeGuns.raise(m, HomeGuns.Motive.ZOMBIE, 11.0 + HomeGuns.MISSING_HOURS))


func test_firing_in_defence_is_not_a_fault() -> void:
	assert_false(MindMemory.JUDGED.has(HomeGuns.VERB_FIRED), "non pesa sulla stima")
	assert_false(Offense.GRADES.has(HomeGuns.VERB_FIRED), "non è un fatto da giudicare")
	var m := Memory.new()
	m.subject = &"ernesto"
	m.verb = HomeGuns.VERB_FIRED
	assert_true(MemoryText.describe(m, {&"ernesto": "Ernesto"}).contains("difendersi"))


func test_only_a_shot_at_the_player_is_a_defence() -> void:
	var why := HomeGuns.Motive.VIOLENCE
	assert_true(HomeGuns.is_defence(why, AgentState.PLAYER_ID))
	assert_false(HomeGuns.is_defence(why, &"pina"), "se prende la Pina è un colpo come gli altri")
	assert_false(HomeGuns.is_defence(HomeGuns.Motive.SECRET, AgentState.PLAYER_ID))


func test_back_in_the_chest_it_is_loaded_again() -> void:
	var gun := ItemInstance.new()
	gun.definition = ItemDefinition.find(&"fucile")
	var weapon := WeaponData.for_item(&"fucile")
	var fs := gun.firearm_for(weapon)
	fs.reserve = 0
	HomeGuns.refill(gun)
	assert_eq(fs.reserve, weapon.start_reserve)
	fs.reserve = weapon.start_reserve + 5
	HomeGuns.refill(gun)
	assert_eq(fs.reserve, weapon.start_reserve + 5, "non ne toglie")
