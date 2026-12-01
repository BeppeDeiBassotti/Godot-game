extends TestCase
## Gli zombie della zona lontana (release 0.3): numeri in data/zombie/, molto duri
## contro le armi da fuoco, il loro morso uccide. Niente mente: non sono abitanti.


func _hits_to_kill(item_id: StringName, zone: CombatRules.Zone, z: ZombieData) -> int:
	var w := WeaponData.for_item(item_id)
	var per_hit := CombatRules.damage_for(item_id, zone, w.damage, w.head_factor) * CombatRules.resist_factor(w, z) * w.pellets
	return ceili(z.health / per_hit)


func test_zombie_data_loads() -> void:
	var z := ZombieData.load_default()
	assert_not_null(z, "data/zombie/zombie.tres")
	assert_true(z.health > 100.0, "più duro di un abitante")
	assert_not_null(z.attack(), "il morso ha i suoi numeri in data/armi")
	assert_true(CombatRules.is_lethal(z.attack()), "e può uccidere")
	assert_true(z.run_speed > z.walk_speed)


func test_much_tougher_against_firearms() -> void:
	var z := ZombieData.load_default()
	var gun := WeaponData.for_item(&"pistola")
	var blade := WeaponData.for_item(&"katana")
	assert_true(CombatRules.resist_factor(gun, z) < CombatRules.resist_factor(blade, z), "le pallottole fanno poco, le lame tutto")
	assert_true(CombatRules.resist_factor(WeaponData.for_item(&"granata"), z) > CombatRules.resist_factor(gun, z), "un'esplosione fa più di una pallottola")
	assert_almost(CombatRules.resist_factor(gun, null), 1.0, 0.001, "la gente incassa tutto")
	assert_true(_hits_to_kill(&"pistola", CombatRules.Zone.TORSO, z) >= 12, "a pistolettate ci vuole un caricatore e mezzo")
	assert_true(_hits_to_kill(&"ak47", CombatRules.Zone.TORSO, z) >= 20, "con l'AK quasi un caricatore")
	assert_true(_hits_to_kill(&"katana", CombatRules.Zone.TORSO, z) <= 5, "con la katana pochi colpi")
	assert_true(_hits_to_kill(&"fucile_cecchino", CombatRules.Zone.HEAD, z) <= 2, "il cecchino alla testa resta il re")
	var person := 100.0 / CombatRules.damage_for(&"pistola", CombatRules.Zone.TORSO, gun.damage)
	assert_true(_hits_to_kill(&"pistola", CombatRules.Zone.TORSO, z) > person * 4.0, "molto più dura di una persona")


func test_zombie_ids_are_recognised() -> void:
	var d := ZombieData.load_default()
	assert_true(ZombieData.is_zombie_id(d.body_id(3)), "zombie_3 è uno zombie")
	assert_false(ZombieData.is_zombie_id(&"ernesto"), "Ernesto no")
