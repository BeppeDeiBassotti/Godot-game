extends TestCase
## Le armi dell'armeria (scheda 2, release 0.3): ognuna con i suoi numeri, mira e
## dispersione, esplosioni, spari sentiti dal paese e bestie con un padrone.

const NEW_WEAPONS := [&"coltello", &"machete", &"katana", &"spada", &"pistola", &"fucile",
	&"fucile_cecchino", &"ak47", &"lanciamissili", &"granata"]


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_every_weapon_has_data_and_is_seen_as_a_weapon() -> void:
	for id: StringName in NEW_WEAPONS:
		var w := WeaponData.for_item(id)
		var def := ItemDefinition.find(id)
		assert_not_null(w, "%s ha i numeri in data/armi" % id)
		assert_not_null(def, "%s ha il tipo in data/items" % id)
		assert_true(ArmedRules.threat_of(def) != ArmedRules.Threat.NONE, "%s fa paura a chi la vede" % id)
		assert_true(ArmedRules.threat_of(def) != ArmedRules.Threat.TOOL, "%s è un'arma vera, non un attrezzo" % id)
	for id: StringName in [&"pistola", &"fucile_cecchino", &"ak47", &"lanciamissili", &"granata"]:
		assert_eq(ArmedRules.threat_of(ItemDefinition.find(id)), ArmedRules.Threat.GUN, "%s fa paura come un'arma da fuoco" % id)


func test_every_weapon_has_its_own_numbers() -> void:
	var seen := {}
	for id: StringName in NEW_WEAPONS:
		var w := WeaponData.for_item(id)
		var key := "%s/%s/%s" % [w.damage + w.blast_damage, w.fire_interval, w.reach if not w.is_firearm() else w.range_m]
		assert_false(seen.has(key), "%s non è uguale a %s" % [id, seen.get(key, "")])
		seen[key] = id
	var ak := WeaponData.for_item(&"ak47")
	var sniper := WeaponData.for_item(&"fucile_cecchino")
	var pistol := WeaponData.for_item(&"pistola")
	assert_true(ak.automatic, "l'AK spara a raffica")
	assert_false(pistol.automatic, "la pistola un colpo alla volta")
	assert_true(sniper.scope and sniper.aim_fov < pistol.aim_fov, "il cecchino ha il cannocchiale")
	assert_true(sniper.range_m > ak.range_m and ak.range_m > pistol.range_m, "gittate diverse")
	assert_true(WeaponData.for_item(&"lanciamissili").explodes(), "il razzo scoppia")
	assert_true(WeaponData.for_item(&"granata").is_thrown() and WeaponData.for_item(&"granata").explodes(), "la granata si lancia e scoppia")
	assert_true(WeaponData.for_item(&"spada").sweep_deg > 0.0 and WeaponData.for_item(&"coltello").sweep_deg == 0.0, "le lame lunghe prendono largo")
	assert_true(WeaponData.for_item(&"spada").windup > WeaponData.for_item(&"katana").windup, "la spada si carica di più")


func test_every_firearm_has_ammo_somewhere() -> void:
	for id: StringName in NEW_WEAPONS:
		var w := WeaponData.for_item(id)
		if not w.is_firearm():
			continue
		var box := ItemDefinition.find(w.ammo_id)
		assert_not_null(box, "le munizioni di %s esistono (%s)" % [id, w.ammo_id])
		# letta come testo: la scena usa Pickup, che nei test (senza autoload) non si carica
		var text := FileAccess.get_file_as_string(box.scene_path)
		assert_true(text.contains("metadata/munizioni = "), "una scatola di %s ha dei colpi dentro" % w.ammo_id)
		assert_true(w.noise_radius > 0.0, "%s si sente" % id)


func test_armory_holds_every_weapon_and_its_ammo() -> void:
	var held := {}
	for slot: Array in Armory.BANCHI:
		held[slot[0]] = true
		assert_not_null(ItemDefinition.find(slot[0]), "l'armeria mette solo oggetti che esistono (%s)" % slot[0])
	for id: StringName in NEW_WEAPONS:
		assert_true(held.has(id), "nell'armeria c'è %s" % id)
		var w := WeaponData.for_item(id)
		if w.is_firearm():
			assert_true(held.has(w.ammo_id), "e le munizioni di %s" % id)


func test_aiming_tightens_and_running_widens_the_spread() -> void:
	var ak := WeaponData.for_item(&"ak47")
	var hip := ak.spread_now(false, 0.0)
	assert_true(ak.spread_now(true, 0.0) < hip, "mirando si stringe")
	assert_true(ak.spread_now(false, 1.0) > hip, "correndo si allarga")
	assert_almost(WeaponData.for_item(&"fucile_cecchino").spread_now(true, 0.0), 0.0, 0.001, "il cecchino nel cannocchiale è preciso")
	assert_true(WeaponData.for_item(&"fucile_cecchino").spread_now(false, 0.0) > 5.0, "e a vista no")


func test_firearm_fires_with_the_given_spread_and_saves() -> void:
	var s := FirearmState.create(WeaponData.for_item(&"ak47"))
	var dirs := s.fire(seeded_rng(), 0.0)
	assert_eq(dirs.size(), 1)
	assert_almost(dirs[0].z, -1.0, 0.0001, "senza dispersione va dritto")
	assert_eq(s.magazine, 29)
	var back := FirearmState.from_dict(s.data, s.to_dict())
	assert_eq(back.magazine, 29, "il caricatore si salva")
	assert_eq(back.reserve, s.reserve, "anche la scorta")


func test_head_factor_belongs_to_the_weapon() -> void:
	var sniper := WeaponData.for_item(&"fucile_cecchino")
	var head := CombatRules.damage_for(&"fucile_cecchino", CombatRules.Zone.HEAD, sniper.damage, sniper.head_factor)
	assert_almost(head, sniper.damage * 4.0, 0.001, "il cecchino alla testa")
	assert_almost(CombatRules.damage_for(&"randello", CombatRules.Zone.HEAD, 10.0), 20.0, 0.001, "senza fattore vale il doppio come prima")
	assert_almost(CombatRules.blast_damage(50.0), 50.0, 0.001, "l'esplosione non guarda la zona")


func test_blast_falls_off_with_distance() -> void:
	assert_almost(BlastRules.falloff(0.5, 6.0), 1.0, 0.001, "vicino: pieno")
	assert_true(BlastRules.falloff(4.0, 6.0) < BlastRules.falloff(2.0, 6.0), "più lontano, meno")
	assert_almost(BlastRules.falloff(6.0, 6.0), 0.0, 0.001, "fuori dal raggio niente")
	assert_true(BlastRules.damage_at(5.9, 6.0, 100.0) >= 100.0 * BlastRules.EDGE - 1.0, "al bordo un po'")
	assert_true(BlastRules.shake_at(10.0, 6.0) > 0.0 and BlastRules.shake_at(40.0, 6.0) == 0.0, "la vista trema anche da fuori, non da lontanissimo")


func test_gunfire_is_told_once_per_burst() -> void:
	var g := Gunfire.new()
	assert_true(g.should_report(&"player", 10.0), "il primo sparo è un fatto")
	assert_false(g.should_report(&"player", 10.01), "la raffica no")
	assert_true(g.should_report(&"ernesto", 10.01), "un altro tiratore sì")
	assert_true(g.should_report(&"player", 10.0 + Gunfire.REPORT_EVERY_HOURS + 0.001), "dopo un po' di nuovo")
	var back := Gunfire.from_dict(g.to_dict())
	assert_false(back.should_report(&"ernesto", 10.02), "si salva")


func test_who_saw_the_shooter_and_who_only_heard() -> void:
	var rosa := _mind(&"rosa")
	var giulia := _mind(&"giulia")
	var aw := Awareness.create(AgentState.PLAYER_ID)
	aw.detected = true
	rosa.awareness[AgentState.PLAYER_ID] = aw
	var minds := {&"rosa": rosa, &"giulia": giulia}
	var hearers := Gunfire.hearers({&"rosa": Vector3(5, 0, 0), &"giulia": Vector3(30, 0, 0), &"ottavio": Vector3(500, 0, 0)}, Vector3.ZERO, 70.0)
	assert_eq(hearers.size(), 2, "Ottavio è troppo lontano")
	var who := Gunfire.split(minds, AgentState.PLAYER_ID, hearers)
	assert_true((who["saw"] as Array).has(&"rosa"), "Rosa ha visto chi sparava")
	assert_true((who["heard"] as Array).has(&"giulia"), "Giulia ha solo sentito")
	assert_true(MindMemory.JUDGED.has(Gunfire.VERB_SHOTS) and MindMemory.JUDGED.has(Gunfire.VERB_BLAST), "sparare in paese pesa sulla stima")
	assert_true(MemoryText.VERBS.has(Gunfire.VERB_SHOTS), "e si racconta")


func test_hurting_an_animal_angers_its_owner() -> void:
	var ottavio := _mind(&"ottavio")
	var mood := ottavio.agent.mood_bonus
	AnimalHarm.on_owner(ottavio, AgentState.PLAYER_ID, true)
	assert_true(Hostility.rank(ottavio.hostility_toward(AgentState.PLAYER_ID)) >= Hostility.rank(Hostility.Level.HOSTILE), "chi gli ammazza la bestia se lo trova ostile")
	assert_true(ottavio.trust_for(AgentState.PLAYER_ID) < 0.0, "e non si fida più")
	assert_true(ottavio.agent.mood_bonus < mood, "e ci sta male")
	for verb: StringName in [AnimalHarm.VERB_HURT, AnimalHarm.VERB_KILLED]:
		assert_true(MindMemory.JUDGED.has(verb), "%s pesa sulla stima" % verb)
		assert_true(MemoryText.VERBS.has(verb), "%s si racconta" % verb)


func test_a_dead_animal_does_not_come_back() -> void:
	var reg := AnimalRegistry.new()
	reg.register(&"ginevra", &"ottavio", &"casa_ottavio")
	reg.kill(&"ginevra", AgentState.PLAYER_ID)
	assert_true(reg.is_dead(&"ginevra"))
	reg.go_missing(&"ginevra", 10.0, 24.0)
	assert_false(reg.is_missing(&"ginevra", 11.0), "una bestia morta non sparisce per un evento")
	reg.come_back(&"ginevra")
	assert_true(reg.is_dead(&"ginevra"), "e il regista non la fa tornare")
	var back := AnimalRegistry.new()
	back.load_dict(reg.to_dict())
	assert_true(back.is_dead(&"ginevra"), "la morte si salva")
