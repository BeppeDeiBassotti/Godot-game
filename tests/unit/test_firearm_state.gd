extends TestCase


func _pistol() -> WeaponData:
	var w := WeaponData.new()
	w.kind = WeaponData.KIND_FIREARM
	w.magazine_size = 8
	w.start_reserve = 10
	w.fire_interval = 0.2
	w.reload_time = 1.5
	w.pellets = 1
	w.spread_deg = 2.0
	return w


func test_fire_uses_a_round_and_respects_cadence() -> void:
	var s := FirearmState.create(_pistol())
	var rng := seeded_rng()
	assert_eq(s.fire(rng).size(), 1, "un colpo")
	assert_eq(s.magazine, 7)
	assert_eq(s.fire(rng).size(), 0, "troppo presto per il secondo colpo")
	s.tick(0.25)
	assert_eq(s.fire(rng).size(), 1, "dopo la cadenza si spara")
	assert_eq(s.magazine, 6)


func test_empty_magazine_cannot_fire() -> void:
	var s := FirearmState.create(_pistol())
	s.magazine = 0
	assert_false(s.can_fire())
	assert_eq(s.fire(seeded_rng()).size(), 0)


func test_reload_takes_time_and_uses_reserve() -> void:
	var s := FirearmState.create(_pistol())
	s.magazine = 3
	assert_true(s.start_reload())
	assert_false(s.can_fire(), "durante la ricarica non si spara")
	s.tick(1.0)
	assert_eq(s.magazine, 3, "ricarica non ancora finita")
	s.tick(0.6)
	assert_eq(s.magazine, 8)
	assert_eq(s.reserve, 5)


func test_reload_with_little_reserve() -> void:
	var s := FirearmState.create(_pistol())
	s.magazine = 0
	s.reserve = 2
	s.start_reload()
	s.tick(2.0)
	assert_eq(s.magazine, 2)
	assert_eq(s.reserve, 0)
	assert_false(s.start_reload(), "senza scorta non si ricarica")


func test_full_magazine_does_not_reload() -> void:
	var s := FirearmState.create(_pistol())
	assert_false(s.start_reload())


func test_shotgun_pellets_stay_in_cone() -> void:
	var w := _pistol()
	w.pellets = 9
	w.spread_deg = 5.0
	var s := FirearmState.create(w)
	var dirs := s.fire(seeded_rng(7))
	assert_eq(dirs.size(), 9, "nove pallini")
	for d in dirs:
		assert_true(d.angle_to(Vector3.FORWARD) <= deg_to_rad(5.0) + 0.0001, "pallino dentro il cono")
		assert_almost(d.length(), 1.0)


func test_same_seed_same_spread() -> void:
	var a := FirearmState.create(_pistol()).fire(seeded_rng(3))
	var b := FirearmState.create(_pistol()).fire(seeded_rng(3))
	assert_eq(a, b, "deterministico")


func test_generated_weapon_files_load() -> void:
	var pistola := WeaponData.for_item(&"pistola")
	assert_not_null(pistola, "data/armi/pistola.tres")
	assert_true(pistola.is_firearm())
	var fucile := WeaponData.for_item(&"fucile")
	assert_eq(fucile.pellets, 9)
	assert_eq(WeaponData.for_item(&"mela"), null, "il cibo non è un'arma")
