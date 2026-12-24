extends TestCase
## Le due modalità (sim/combat/survival_rules.gd): in Survival braccia, gambe, testa, busto,
## sangue e bisogni contano davvero; in Highlander tutto resta permissivo.


func _player(harsh := true) -> AgentState:
	var a := AgentState.create(AgentState.PLAYER_ID)
	a.condition.harsh = harsh
	return a


func _give(a: AgentState, id: StringName, uid: int) -> ItemInstance:
	var item := ItemInstance.new()
	item.definition = ItemDefinition.find(id)
	item.uid = uid
	assert_true(Inventory.transfer(item, null, a.inventory, a.id, 0.0), "entra in tasca: %s" % id)
	return item


func test_one_arm_holds_one_light_thing() -> void:
	var a := _player()
	var gun := _give(a, &"pistola", 1)
	var rifle := _give(a, &"ak47", 2)
	assert_true(a.equip(rifle, AgentState.SLOT_MAIN), "sano: il fucile si tiene")
	a.equip(null, AgentState.SLOT_MAIN)
	a.condition.wounds.hit(Wounds.ARM_L, 10.0, &"sparo")
	assert_eq(a.condition.wounds.working_arms(), 1)
	assert_false(a.equip(rifle, AgentState.SLOT_MAIN), "con un braccio solo niente armi a due mani")
	assert_true(a.why_not_hold(rifle, AgentState.SLOT_MAIN).contains("due mani"))
	assert_true(a.equip(gun, AgentState.SLOT_MAIN), "la pistola sì")
	assert_false(a.equip(gun, AgentState.SLOT_OFF), "ma la seconda mano non c'è più")
	assert_false(a.swap_hands(), "e non si scambiano")


func test_no_arms_only_bandages() -> void:
	var a := _player()
	var gun := _give(a, &"pistola", 1)
	var bandage := _give(a, &"bende", 2)
	a.condition.wounds.hit(Wounds.ARM_L, 10.0, &"sparo")
	a.condition.wounds.hit(Wounds.ARM_R, 10.0, &"sparo")
	assert_false(a.equip(gun, AgentState.SLOT_MAIN), "senza braccia niente pistola")
	assert_true(a.equip(bandage, AgentState.SLOT_MAIN), "una benda coi denti sì")
	assert_true(a.condition.needs_rescue(), "e chi vede viene ad aiutare")
	assert_true(a.condition.rescue(1.0, 1.0), "il soccorso ferma il sangue")
	assert_false(a.condition.wounds.is_bleeding())
	assert_false(a.condition.needs_rescue(), "poi non serve più")


func test_highlander_arms_still_work() -> void:
	var a := _player(false)
	var rifle := _give(a, &"ak47", 1)
	a.condition.wounds.hit(Wounds.ARM_L, 60.0, &"sparo")
	assert_true(a.equip(rifle, AgentState.SLOT_MAIN), "in Highlander il braccio ferito si usa")


func test_legs() -> void:
	var w := _player().condition.wounds
	w.hit(Wounds.LEG_R, 60.0, &"sparo")
	assert_true(w.can_stand() and w.speed_factor() < Wounds.LIMP_SEVERE_SPEED, "una gamba: in piedi ma lentissimo")
	assert_false(w.may_run() or w.may_jump(), "né corsa né salti")
	w.hit(Wounds.LEG_L, 5.0, &"sparo")
	assert_false(w.can_stand(), "tutte e due: a terra")
	assert_true(w.crawl_speed() < Wounds.CRAWL_SPEED, "e quasi fermo")


func test_shots_depend_on_weapon_and_place() -> void:
	var pistol := WeaponData.for_item(&"pistola")
	var sniper := WeaponData.for_item(&"fucile_cecchino")
	var ak := WeaponData.for_item(&"ak47")
	assert_true(SurvivalRules.damage_for(ak, Wounds.HEAD, 1.0, false) > 100.0, "in testa si muore sempre")
	assert_true(SurvivalRules.damage_for(pistol, Wounds.TORSO, pistol.damage, false) < 100.0, "la pistola al busto no")
	assert_true(SurvivalRules.damage_for(pistol, Wounds.TORSO, pistol.damage, true) >= 100.0, "ma al cuore sì")
	assert_true(SurvivalRules.damage_for(sniper, Wounds.TORSO, sniper.damage, false) >= 100.0, "il cecchino ovunque nel busto")
	assert_true(SurvivalRules.is_vital(0.7, -0.03) and not SurvivalRules.is_vital(0.7, 0.1) and not SurvivalRules.is_vital(0.5, -0.03))
	assert_almost(SurvivalRules.damage_for(null, Wounds.TORSO, 9.0, true), 9.0, 0.01, "i pugni restano pugni")


func test_bleeding_kills_in_minutes_unless_bandaged() -> void:
	var a := _player()
	a.condition.update(10.0)
	a.condition.wounds.hit(Wounds.ARM_L, 20.0, &"sparo")
	var c := a.condition
	var hour := 10.0
	while not c.is_dying() and hour < 20.0:
		hour += 0.05
		c.update(hour)
	var minutes := (hour - 10.0) * GameTime.REAL_SECONDS_PER_GAME_HOUR / 60.0
	assert_true(minutes > 2.0 and minutes < 6.0, "un braccio che sanguina uccide in pochi minuti (%.1f)" % minutes)
	var b := _player().condition
	b.update(10.0)
	b.wounds.hit(Wounds.ARM_L, 20.0, &"sparo")
	assert_true(bool(FirstAid.apply(b, FirstAid.BANDAGES)[0]))
	b.update(12.0)
	assert_true(b.health > 90.0, "fasciato in tempo, no")


## Ore di gioco da sano alla morte con questi bisogni a zero.
func _hours_to_die(ids: Array[StringName]) -> float:
	var a := _player()
	a.needs = NeedRules.player_needs()
	a.condition.update(0.0)
	var hours := 0.0
	while not a.condition.is_dead() and hours < 400.0:
		hours += 0.5
		for n: Need in a.needs.values():
			n.value = 0.0 if ids.has(n.id) else 100.0
		a.decay_needs(0.5)
		a.condition.update(hours)
	return hours


func test_thirst_and_hunger_kill_in_days() -> void:
	assert_almost(_hours_to_die([&"sete"]) / 24.0, SurvivalRules.THIRST_DAYS, 0.15, "sete a zero: due giorni")
	assert_almost(_hours_to_die([&"fame"]) / 24.0, SurvivalRules.HUNGER_DAYS, 0.15, "fame a zero: quattro")
	assert_true(_hours_to_die([&"sete", &"fame"]) < 48.0, "insieme, prima")


func test_low_needs_slow_down() -> void:
	var needs := NeedRules.player_needs()
	assert_almost(SurvivalRules.needs_speed(needs), 1.0, 0.001, "sazi si va normali")
	(needs[&"sete"] as Need).value = 10.0
	var low := SurvivalRules.needs_speed(needs)
	(needs[&"sete"] as Need).value = 0.0
	assert_true(low < 1.0 and SurvivalRules.needs_speed(needs) < low, "più la sete è bassa più si rallenta")


func test_mode_survives_revive() -> void:
	var c := _player().condition
	c.revive()
	assert_true(c.wounds.harsh, "le ferite nuove seguono la stessa modalità")
