extends TestCase
## Ferite per zona (sim/combat/wounds.gd): parti colpite, zoppicare, strisciare,
## braccio che molla la presa, busto che fa morire prima, guarigione, medico, salvataggio.

const P := AgentState.PLAYER_ID


func test_part_from_height_and_side() -> void:
	assert_eq(Wounds.part_at(0.9, 0.0), Wounds.HEAD, "in alto è la testa")
	assert_eq(Wounds.part_at(0.65, 0.02), Wounds.TORSO, "al centro è il busto")
	assert_eq(Wounds.part_at(0.65, 0.2), Wounds.ARM_R, "di lato a destra è il braccio destro")
	assert_eq(Wounds.part_at(0.65, -0.2), Wounds.ARM_L, "di lato a sinistra il sinistro")
	assert_eq(Wounds.part_at(0.3, 0.05), Wounds.LEG_R, "in basso a destra la gamba destra")
	assert_eq(Wounds.part_at(0.3, -0.05), Wounds.LEG_L)
	assert_eq(Wounds.zone_of(Wounds.ARM_L), CombatRules.Zone.LIMB, "le braccia contano come arti per il danno")


func test_one_bullet_in_a_leg_limps_two_make_you_crawl() -> void:
	var w := Wounds.new()
	assert_true(w.can_stand() and not w.limps(), "sano")
	w.hit(Wounds.LEG_R, 10.0, Wounds.kind_of(WeaponData.for_item(&"pistola")))
	assert_true(w.limps(), "un proiettile in una gamba: si zoppica")
	assert_true(w.speed_factor() < 1.0 and not w.may_run(), "più piano e niente corsa")
	assert_eq(w.bad_leg(), Wounds.LEG_R)
	w.hit(Wounds.LEG_L, 10.0, &"sparo")
	assert_false(w.can_stand(), "tutte e due le gambe ferite: si striscia")
	var g := Wounds.new()
	g.hit(Wounds.LEG_L, 60.0, &"sparo")
	assert_false(g.can_stand(), "una gamba grave non regge")


func test_fists_and_sticks_do_not_break_bones() -> void:
	var w := Wounds.new()
	for i in 10:
		w.hit(Wounds.LEG_R, 14.0, &"pugno")
	assert_true(w.level(Wounds.LEG_R) <= Wounds.Level.SCRATCH, "a pugni al massimo un graffio")
	for i in 10:
		w.hit(Wounds.LEG_L, 20.0, &"botta")
	assert_eq(w.level(Wounds.LEG_L), Wounds.Level.WOUND, "a bastonate al massimo una ferita")
	assert_true(w.can_stand() or w.level(Wounds.LEG_R) < Wounds.Level.WOUND, "con una sola gamba ferita si sta in piedi")


func test_wounded_arm_drops_what_it_holds() -> void:
	var w := Wounds.new()
	w.hit(Wounds.ARM_R, 5.0, &"pugno")
	assert_eq(w.drops_from(Wounds.ARM_R), &"", "un graffio non fa mollare")
	w.hit(Wounds.ARM_R, 20.0, &"lama")
	assert_eq(w.drops_from(Wounds.ARM_R), AgentState.SLOT_MAIN, "il destro molla la mano principale")
	w.hit(Wounds.ARM_L, 20.0, &"sparo")
	assert_eq(w.drops_from(Wounds.ARM_L), AgentState.SLOT_OFF, "il sinistro la secondaria")
	assert_true(w.aim_factor() > 1.0, "e si mira peggio")


func test_torso_wound_shortens_dying() -> void:
	var c := AgentCondition.new()
	c.wounds.hit(Wounds.TORSO, 50.0, &"sparo")
	assert_eq(c.take_damage(200.0, 10.0, P, 1.0, true), CombatRules.Outcome.DYING)
	assert_true(c.dying_hours() < CombatRules.DYING_HOURS, "ferito al busto resiste meno")
	c.update(10.0 + c.dying_hours() + 0.01)
	assert_true(c.is_dead(), "e muore prima")


func test_charged_head_blow_knocks_out() -> void:
	var c := AgentCondition.new()
	assert_true(c.knock_out(5.0, 0.4, P), "un colpo caricato alla testa fa svenire")
	assert_true(c.is_knocked_out(5.2), "a terra")
	c.update(5.0)
	c.update(5.5)
	assert_false(c.is_knocked_out(5.5), "poi si rialza")


func test_wounds_mend_and_doctor_treats_them() -> void:
	var c := AgentCondition.new()
	c.update(0.0)
	c.wounds.hit(Wounds.LEG_R, 30.0, &"sparo")
	c.update(5.0)
	assert_true(c.wounds.limps(), "in cinque ore non passa")
	assert_eq(Medicine.treat(c, 5.0), Medicine.CURED, "il medico ha qualcosa da curare")
	assert_false(c.wounds.limps(), "medicato non zoppica più")
	c.update(30.0)
	assert_true(c.wounds.is_empty(), "col tempo guarisce del tutto")


func test_someone_who_cannot_stand_needs_help_and_first_aid_lets_him_limp() -> void:
	var c := AgentCondition.new()
	c.wounds.hit(Wounds.LEG_R, 50.0, &"sparo", P)
	c.wounds.hit(Wounds.LEG_L, 20.0, &"sparo", P)
	assert_true(c.needs_rescue(), "a terra con le gambe ferite: serve aiuto")
	assert_eq(c.hurt_by(), P, "si sa chi è stato")
	assert_true(c.rescue(3.0, 2.0), "il primo soccorso fa qualcosa")
	assert_true(c.wounds.can_stand() and c.wounds.limps(), "si rialza zoppicando")
	assert_false(c.needs_rescue())
	assert_false(c.rescue(3.1, 2.0), "una seconda volta non serve")


func test_wounds_are_saved() -> void:
	var c := AgentCondition.new()
	c.wounds.hit(Wounds.LEG_L, 45.0, &"sparo", P)
	c.wounds.hit(Wounds.ARM_R, 20.0, &"lama", P)
	var back := AgentCondition.from_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(c.to_dict()))))
	assert_false(back.wounds.can_stand(), "la gamba grave resta dopo il caricamento")
	assert_eq(back.wounds.level(Wounds.ARM_R), Wounds.Level.WOUND)
	assert_eq(back.wounds.by, P, "e chi è stato")
	assert_true(AgentCondition.from_dict({}).wounds.is_empty(), "un salvataggio vecchio carica senza ferite")


func test_bullets_and_blades_bleed_fists_do_not() -> void:
	var w := Wounds.new()
	w.hit(Wounds.ARM_L, 20.0, &"pugno", P)
	assert_false(w.is_bleeding(), "un pugno non fa sangue")
	w.hit(Wounds.LEG_R, 20.0, &"sparo", P)
	assert_true(w.is_bleeding(), "un proiettile sì")
	var torso := Wounds.new()
	torso.hit(Wounds.TORSO, 20.0, &"sparo", P)
	assert_true(torso.bleed_rate() > w.bleed_rate(), "al busto si perde più sangue che a una gamba")


func test_bleeding_drains_health_until_dying_and_bandages_stop_it() -> void:
	var c := AgentCondition.new()
	c.update(0.0)
	c.wounds.hit(Wounds.TORSO, 45.0, &"sparo", P)
	c.health = 60.0
	c.update(2.0)
	assert_true(c.health < 60.0, "dopo due ore ha perso sangue (%.1f)" % c.health)
	c.update(20.0)
	assert_true(c.is_dying() and not c.is_dead(), "dissanguato: a terra moribondo, si può ancora soccorrere")
	assert_eq(c.hurt_by(), P, "e si sa chi è stato")
	var b := AgentCondition.new()
	b.update(0.0)
	b.wounds.hit(Wounds.LEG_L, 20.0, &"lama", P)
	b.health = 50.0
	var r := FirstAid.apply(b, FirstAid.BANDAGES)
	assert_true(bool(r[0]), "le bende servono")
	assert_false(b.wounds.is_bleeding(), "il sangue si ferma")
	b.update(4.0)
	assert_true(b.health > 55.0, "fasciato si riprende (%.1f)" % b.health)
	assert_false(bool(FirstAid.apply(b, FirstAid.BANDAGES)[0]), "una seconda volta non si spreca")


func test_wound_closes_by_itself_while_mending() -> void:
	var w := Wounds.new()
	w.hit(Wounds.LEG_R, 17.0, &"lama", P)
	assert_true(w.is_bleeding())
	w.mend(2.0)
	assert_false(w.is_bleeding(), "una ferita leggera si richiude guarendo")


func test_splint_puts_you_back_on_your_feet() -> void:
	var c := AgentCondition.new()
	c.wounds.hit(Wounds.LEG_R, 60.0, &"sparo", P)
	assert_false(c.wounds.can_stand())
	assert_true(bool(FirstAid.apply(c, FirstAid.SPLINT)[0]), "la stecca serve")
	assert_true(c.wounds.can_stand() and c.wounds.limps(), "in piedi, zoppicando")
	assert_false(bool(FirstAid.apply(c, FirstAid.SPLINT)[0]), "non c'è altro da steccare")


func test_bleeding_is_saved() -> void:
	var c := AgentCondition.new()
	c.wounds.hit(Wounds.ARM_R, 25.0, &"lama", P)
	var back := AgentCondition.from_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(c.to_dict()))))
	assert_true(back.wounds.is_bleeding(), "il sangue resta dopo il caricamento")
