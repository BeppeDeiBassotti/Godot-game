extends TestCase
## Moribondi, soccorso e morte per sempre (scheda 2, C4), armi tirate fuori nelle
## risse e bestie trovate morte dal padrone.

const P := AgentState.PLAYER_ID


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_blades_and_guns_kill_sticks_and_fists_do_not() -> void:
	assert_true(CombatRules.is_lethal(WeaponData.for_item(&"katana")), "la katana uccide")
	assert_true(CombatRules.is_lethal(WeaponData.for_item(&"pistola")), "la pistola uccide")
	assert_true(CombatRules.is_lethal(WeaponData.for_item(&"granata")), "la granata uccide")
	assert_false(CombatRules.is_lethal(WeaponData.for_item(&"randello")), "il randello lascia a terra")
	assert_false(CombatRules.is_lethal(null), "i pugni lasciano a terra")
	assert_true(CombatRules.kills_outright(WeaponData.for_item(&"pistola"), CombatRules.Zone.HEAD), "pistola alla testa: subito")
	assert_false(CombatRules.kills_outright(WeaponData.for_item(&"pistola"), CombatRules.Zone.TORSO), "al busto si resta moribondi")
	assert_false(CombatRules.kills_outright(WeaponData.for_item(&"katana"), CombatRules.Zone.HEAD), "una lama lascia moribondi")


func test_dying_without_help_means_dead_for_good() -> void:
	var c := AgentCondition.new()
	assert_eq(c.take_damage(60.0, 10.0, P, 1.0, true), CombatRules.Outcome.HURT)
	assert_eq(c.take_damage(60.0, 10.1, P, 1.0, true), CombatRules.Outcome.DYING, "a zero con una lama: moribondo")
	assert_true(c.is_dying() and c.is_knocked_out(10.2), "a terra")
	c.update(10.1 + CombatRules.DYING_HOURS * 0.5)
	assert_false(c.is_dead(), "per un po' resiste")
	c.update(10.1 + CombatRules.DYING_HOURS + 0.01)
	assert_true(c.is_dead(), "poi muore")
	assert_eq(c.cause_of_death, CombatRules.CAUSE_WOUNDS)
	assert_eq(c.killed_by, P, "e si sa chi è stato")


func test_head_shot_and_finishing_kill_at_once() -> void:
	var c := AgentCondition.new()
	assert_eq(c.take_damage(150.0, 1.0, P, 1.0, true, true), CombatRules.Outcome.DEAD, "alla testa con la pistola")
	assert_eq(c.take_damage(10.0, 1.1, P, 1.0, true), CombatRules.Outcome.NONE, "un morto non si colpisce più")
	var d := AgentCondition.new()
	d.take_damage(200.0, 1.0, &"ernesto", 1.0, true)
	assert_eq(d.take_damage(1.0, 1.2, P, 1.0), CombatRules.Outcome.DEAD, "chi è moribondo si può finire, anche con un pugno")
	assert_eq(d.killed_by, P)


func test_knocked_out_and_then_stabbed() -> void:
	var c := AgentCondition.new()
	c.take_damage(200.0, 1.0, P, 1.0)
	assert_eq(c.take_damage(10.0, 1.1, P, 1.0), CombatRules.Outcome.NONE, "uno svenuto non si prende altri pugni")
	assert_eq(c.take_damage(10.0, 1.1, P, 1.0, true), CombatRules.Outcome.DYING, "ma una lama lo lascia moribondo")


func test_rescue_saves_the_dying() -> void:
	var c := AgentCondition.new()
	c.take_damage(200.0, 5.0, P, 1.0, true)
	assert_true(c.rescue(6.0, CombatRules.RESCUED_REST_HOURS), "soccorso in tempo")
	assert_false(c.is_dying(), "non muore più")
	assert_true(c.is_knocked_out(6.5), "ma resta a terra un po'")
	c.update(6.0 + CombatRules.DYING_HOURS + 1.0)
	assert_false(c.is_dead(), "passate le ore non muore")
	assert_false(c.is_knocked_out(6.0 + CombatRules.RESCUED_REST_HOURS + 0.1), "e si rialza")
	assert_true(c.health >= CombatRules.WAKE_HEALTH)
	assert_false(c.rescue(9.0, 1.0), "chi sta bene non si soccorre")


func test_condition_saves() -> void:
	var c := AgentCondition.new()
	c.take_damage(200.0, 5.0, &"rosa", 1.0, true)
	var back := AgentCondition.from_dict(c.to_dict())
	assert_true(back.is_dying(), "moribondo anche dopo il salvataggio")
	assert_eq(back.dying_by, &"rosa")
	back.update(5.0)
	back.update(5.0 + CombatRules.DYING_HOURS + 0.1)
	assert_true(back.is_dead())


func test_a_friend_nearby_runs_to_help() -> void:
	var rosa := _mind(&"rosa")
	var giulia := _mind(&"giulia")
	var ottavio := _mind(&"ottavio")
	rosa.relationship_with(&"ernesto").adjust_lasting(40.0, 20.0)
	giulia.relationship_with(&"ernesto").adjust_lasting(40.0, 20.0)
	var minds := {&"rosa": rosa, &"giulia": giulia, &"ottavio": ottavio}
	var pos := {&"rosa": Vector3(5, 0, 0), &"giulia": Vector3(60, 0, 0), &"ottavio": Vector3(400, 0, 0)}
	assert_eq(Mortality.rescuer_for(minds, &"ernesto", P, pos, Vector3.ZERO), &"rosa", "Rosa è lì vicino e gli vuole bene")
	pos[&"rosa"] = Vector3(200, 0, 0)
	assert_eq(Mortality.rescuer_for(minds, &"ernesto", P, pos, Vector3.ZERO), &"", "troppo lontani per vederlo")
	pos[&"rosa"] = Vector3(5, 0, 0)
	rosa.relationship_with(P).hostility = Hostility.Level.FLEEING
	assert_eq(Mortality.rescuer_for(minds, &"ernesto", P, pos, Vector3.ZERO, Vector3(3, 0, 0)), &"", "ha paura di chi è ancora lì")
	assert_eq(Mortality.rescuer_for(minds, &"ernesto", P, pos, Vector3.ZERO, Vector3(80, 0, 0)), &"rosa", "se se n'è andato, accorre")
	assert_eq(Mortality.will_to_rescue(rosa, &"ernesto", &"rosa", 1.0, INF), -INF, "chi ha colpito non soccorre")


func test_rescued_is_grateful() -> void:
	var ernesto := _mind(&"ernesto")
	var rosa := _mind(&"rosa")
	rosa.rescuing = &"ernesto"
	var before := ernesto.trust_for(&"rosa")
	Mortality.on_rescued(ernesto, rosa, &"rosa")
	assert_true(ernesto.trust_for(&"rosa") > before, "si fida di più di chi l'ha salvato")
	assert_eq(rosa.rescuing, &"", "Rosa ha finito")
	assert_true(MindMemory.JUDGED.has(Mortality.VERB_SAVED) and MindMemory.JUDGED.has(Mortality.VERB_KILLED) and MindMemory.JUDGED.has(Mortality.VERB_NEARLY_KILLED), "pesano sulla stima")
	for verb: StringName in Mortality.WEIGHT:
		assert_true(MemoryText.VERBS.has(verb), "%s si racconta" % verb)
	assert_eq(Mortality.fact_verb(CombatRules.Outcome.DEAD), Mortality.VERB_KILLED)
	assert_true(Mortality.fact_weight(CombatRules.Outcome.DEAD) < Mortality.fact_weight(CombatRules.Outcome.DYING))


func test_death_brings_grief_and_ends_plans() -> void:
	var rosa := _mind(&"rosa")
	var giulia := _mind(&"giulia")
	rosa.relationship_with(&"ernesto").adjust_lasting(60.0, 30.0)
	var i := Intention.new()
	i.kind = Intention.THANK
	i.toward = &"ernesto"
	rosa.intentions.held.append(i)
	rosa.agenda.add(&"bicchiere", "Un bicchiere", [&"bicchiere"], 20.0, 1.0)
	rosa.agenda.entries[-1]["with"] = "ernesto"
	rosa.rescuing = &"ernesto"
	var mood_rosa := rosa.agent.mood_bonus
	var mood_giulia := giulia.agent.mood_bonus
	Mortality.on_death({&"rosa": rosa, &"giulia": giulia}, &"ernesto")
	var drop_rosa := mood_rosa - rosa.agent.mood_bonus
	var drop_giulia := mood_giulia - giulia.agent.mood_bonus
	assert_true(drop_giulia > 0.0, "ci stanno male tutti")
	assert_true(drop_rosa > drop_giulia, "a chi gli voleva bene pesa di più (%.1f contro %.1f)" % [drop_rosa, drop_giulia])
	assert_eq(rosa.intentions.toward(&"ernesto"), null, "niente più grazie da dire")
	assert_eq(rosa.agenda.entries.filter(func(e: Dictionary) -> bool: return e.get("with", "") == "ernesto").size(), 0, "la serata salta")
	assert_eq(rosa.rescuing, &"")


func test_deaths_are_saved() -> void:
	var reg := DeathRegistry.new()
	assert_true(reg.record(&"ernesto", CombatRules.CAUSE_KILLED, P, 30.0, &"piazza"))
	assert_false(reg.record(&"ernesto", CombatRules.CAUSE_WOUNDS, &"", 31.0, &""), "si muore una volta sola")
	var back := DeathRegistry.new()
	back.load_dict(reg.to_dict())
	assert_true(back.is_dead(&"ernesto"))
	assert_eq(back.killer_of(&"ernesto"), P)


func test_armed_villagers_draw_their_weapon() -> void:
	var ernesto := _mind(&"ernesto")
	var registry := ItemRegistry.new()
	for def: ItemDefinition in (load("res://data/npcs/ernesto.tres") as NpcDefinition).starting_items:
		Inventory.transfer(registry.create(def, &"ernesto"), null, ernesto.agent.inventory, &"ernesto", 0.0)
	var w := CombatRules.fighting_weapon(ernesto.agent.inventory)
	assert_not_null(w, "Ernesto ha l'accetta in tasca")
	assert_eq(w.item_id, &"accetta")
	assert_true(Assault.is_armed(ernesto))
	var p := ernesto.personality
	assert_true(Assault.courage(p, 0.0, 100.0, false, true) > Assault.courage(p, 0.0, 100.0, false), "armato ha più fegato")
	var unarmed := AgentState.create(&"x")
	var calm := Personality.new()
	calm.impulsivity = 30.0
	assert_false(Assault.draws_weapon(calm, unarmed), "contro uno a mani nude si risponde con i pugni")
	var hothead := Personality.new()
	hothead.impulsivity = 85.0
	assert_true(Assault.draws_weapon(hothead, unarmed), "una testa calda tira fuori il coltello lo stesso")
	var armed := AgentState.create(&"x")
	var knife := registry.create(ItemDefinition.find(&"coltello"), P)
	Inventory.transfer(knife, null, armed.inventory, P, 0.0)
	armed.equip(knife, AgentState.SLOT_MAIN)
	assert_true(Assault.draws_weapon(calm, armed), "contro uno col coltello in mano sì")
	var bucket := AgentState.create(&"x")
	Inventory.transfer(registry.create(ItemDefinition.find(&"secchio"), &"x"), null, bucket.inventory, &"x", 0.0)
	assert_eq(CombatRules.fighting_weapon(bucket.inventory), null, "un secchio non si tira fuori in una rissa")


func test_owner_finds_his_animal_dead_at_home() -> void:
	var ottavio := _mind(&"ottavio")
	var reg := AnimalRegistry.new()
	reg.register(&"ginevra", &"ottavio", &"casa_ottavio")
	reg.kill(&"ginevra", P)
	assert_eq(AnimalHarm.notice_dead(ottavio, reg, &"piazza").size(), 0, "in piazza non lo sa ancora")
	var mood := ottavio.agent.mood_bonus
	var facts := AnimalHarm.notice_dead(ottavio, reg, &"casa_ottavio")
	assert_eq(facts.size(), 1, "a casa se ne accorge")
	assert_eq(facts[0].subject, LockRules.SOMEONE, "senza sapere chi è stato")
	assert_true(ottavio.agent.mood_bonus < mood)
	assert_eq(AnimalHarm.notice_dead(ottavio, reg, &"casa_ottavio").size(), 0, "una volta sola")
	var back := AnimalRegistry.new()
	back.load_dict(reg.to_dict())
	assert_eq(back.dead_unknown_to(&"ottavio").size(), 0, "e se lo ricorda anche dopo il salvataggio")


func _fact(verb: StringName, object: StringName, at: float) -> Memory:
	var m := Memory.new()
	m.id = StringName("%s_%d" % [verb, int(at * 100.0)])
	m.subject = P
	m.verb = verb
	m.object = object
	m.game_time = at
	return m


func test_owner_of_a_hurt_animal_does_not_say_give_it_back() -> void:
	# Ernesto, colpita la Contessa, diceva "Ridammelo subito": la battuta dei furti.
	var ernesto := _mind(&"ernesto")
	var W := Hostility.Level.WARNING
	assert_eq(AnimalHarm.situation_for(ernesto, P, W), &"", "senza il fatto, niente")
	ernesto.memory.add(_fact(AnimalHarm.VERB_HURT, &"ernesto", 10.0))
	assert_eq(AnimalHarm.situation_for(ernesto, P, W), &"bestia_avvertimento")
	assert_eq(AnimalHarm.situation_for(ernesto, P, Hostility.Level.HOSTILE), &"bestia_ostile")
	assert_eq(AnimalHarm.situation_for(ernesto, P, Hostility.Level.SUSPICIOUS), &"", "il sospetto resta quello di sempre")
	# la bestia di un altro non è affar suo, e un furto più recente torna a contare
	var rosa := _mind(&"rosa")
	rosa.memory.add(_fact(AnimalHarm.VERB_HURT, &"ernesto", 10.0))
	assert_eq(AnimalHarm.situation_for(rosa, P, W), &"")
	ernesto.memory.add(_fact(&"stole_from", &"ernesto", 12.0))
	assert_eq(AnimalHarm.situation_for(ernesto, P, W), &"", "dopo un furto: ridammelo")
	for s: StringName in AnimalHarm.SITUATIONS.values():
		assert_true(AnimalHarm.LINES.has(s))


func test_a_named_animal_is_named_in_the_fact() -> void:
	# "ha ammazzato una bestia di Ottavio" non diceva quale: ora il fatto porta la bestia.
	var names := {&"ottavio": "Ottavio"}
	var m := _fact(AnimalHarm.VERB_KILLED, &"ottavio", 5.0)
	assert_true(MemoryText.describe(m, names).contains("una bestia di Ottavio"), "senza nome resta una bestia")
	m.about = &"cane_ottavio"
	assert_true(MemoryText.describe(m, names).contains("ha ammazzato Otto, il cane di Ottavio"), MemoryText.describe(m, names))
	# il nome passa di bocca in bocca e nel salvataggio
	assert_eq(m.retold(&"gigi", 0.0, seeded_rng()).about, &"cane_ottavio")
	assert_eq(Memory.from_dict(JSON.parse_string(JSON.stringify(m.to_dict()))).about, &"cane_ottavio")
	# il padrone che la trova morta sa quale bestia era
	var reg := AnimalRegistry.new()
	reg.register(&"cane_ottavio", &"ottavio", &"")
	reg.kill(&"cane_ottavio", P)
	var ottavio := _mind(&"ottavio")
	var facts := AnimalHarm.notice_dead(ottavio, reg, ottavio.home_place)
	assert_eq(facts.size(), 1)
	assert_eq(facts[0].about, &"cane_ottavio")
	# il collare è una cosa che si riconosce (Ownership), non un materiale qualunque
	var collar := ItemInstance.create(ItemDefinition.find(&"collare"), 1, &"ottavio")
	assert_eq(Ownership.kind(collar.definition), Ownership.Kind.UNIQUE)


func test_owner_finds_his_animal_hurt_and_dead_animal_ends_its_action() -> void:
	# revisione I8: una bestia ferita senza testimoni non lasciava niente
	var reg := AnimalRegistry.new()
	reg.register(&"cane_ottavio", &"ottavio", &"")
	reg.wound_unseen(&"cane_ottavio")
	var ottavio := _mind(&"ottavio")
	assert_eq(AnimalHarm.notice_hurt(ottavio, reg, &"osteria").size(), 0, "lontano dalla bestia non lo sa")
	var facts := AnimalHarm.notice_hurt(ottavio, reg, ottavio.home_place)
	assert_eq(facts.size(), 1)
	assert_eq(facts[0].verb, AnimalHarm.VERB_HURT)
	assert_eq(facts[0].about, &"cane_ottavio")
	assert_eq(facts[0].subject, LockRules.SOMEONE, "chi è stato non lo sa")
	assert_eq(AnimalHarm.notice_hurt(ottavio, reg, ottavio.home_place).size(), 0, "una volta sola")
	# la ferita da scoprire passa dal salvataggio
	reg.wound_unseen(&"cane_ottavio")
	var back := AnimalRegistry.new()
	back.load_dict(JSON.parse_string(JSON.stringify(reg.to_dict())))
	assert_eq(back.hurt_unknown_to(&"ottavio").size(), 1)
	# revisione C4: morto Otto, Michele non gli corre più dietro
	var a := NpcAction.new()
	a.needs_animal = &"cane_ottavio"
	var ctx := WorldContext.new()
	ctx.animals = reg
	var michele := _mind(&"michele")
	assert_true(a.is_available(michele, ctx))
	reg.kill(&"cane_ottavio", P)
	assert_false(a.is_available(michele, ctx), "la bestia è morta")
	assert_eq(reg.hurt_unknown_to(&"ottavio").size(), 0, "da morta non è più una ferita da scoprire")


func test_owner_nearby_notices_the_kill_and_stops_naming_the_dead_dog() -> void:
	# rapporto di prova 13/12, scena 3b: Otto ucciso a 12 m da Ottavio e lui «Otto ti guarda»
	var reg := AnimalRegistry.new()
	reg.register(&"cane_ottavio", &"ottavio", &"stalla")
	reg.kill(&"cane_ottavio", P, Vector3(10.0, 0.0, 0.0))
	var ottavio := _mind(&"ottavio")
	assert_eq(AnimalHarm.mourned_words(&"ottavio", reg).size(), 0, "finché non lo sa ne parla ancora")
	assert_eq(AnimalHarm.notice_dead(ottavio, reg, &"piazzetta", Vector3(80.0, 0.0, 0.0)).size(), 0, "lontano non se ne accorge")
	var facts := AnimalHarm.notice_dead(ottavio, reg, &"piazzetta", Vector3(22.0, 0.0, 0.0))
	assert_eq(facts.size(), 1, "a 12 m l'ha sentita e la vede per terra")
	assert_eq(facts[0].subject, LockRules.SOMEONE)
	# dove è morta passa dal salvataggio
	var back := AnimalRegistry.new()
	back.load_dict(JSON.parse_string(JSON.stringify(reg.to_dict())))
	assert_eq(back.dead_at(&"cane_ottavio"), Vector3(10.0, 0.0, 0.0))
	# le frasi su Otto non le dice più
	ottavio.mourned_words = AnimalHarm.mourned_words(&"ottavio", reg)
	assert_true(ottavio.mourned_words.has("Otto"))
	assert_true(PhraseBook._mourned("Quel fucile. Mh. Otto ti guarda. Anche io.", ottavio))
	assert_true(PhraseBook._mourned("Ho un bastone e il cane.", ottavio))
	assert_false(PhraseBook._mourned("Ginevra ha detto: stanotte in stalla.", ottavio))
	# e "Lo dice Ginevra" non si attacca a una voce sentita in giro
	var closers := [". Lo dice Ginevra.", ". Mh."]
	assert_eq(LineGrammar._fitting_closers(closers, "L'ho sentito alla fermata: il forestiero gira con un'arma in mano", ottavio).size(), 1)
	assert_eq(LineGrammar._fitting_closers(closers, "Domani piove", ottavio).size(), 2)


func test_the_collar_in_hand_tells_the_owner() -> void:
	var reg := AnimalRegistry.new()
	reg.register(&"cane_ottavio", &"ottavio", &"stalla")
	reg.kill(&"cane_ottavio", P)
	var ottavio := _mind(&"ottavio")
	var collar := ItemInstance.create(ItemDefinition.find(&"collare"), 1, &"ottavio")
	var other := ItemInstance.create(ItemDefinition.find(&"collare"), 1, &"toni")
	assert_eq(AnimalHarm.notice_collar(ottavio, reg, P, other, &"piazzetta").size(), 0, "il collare di un'altra bestia non dice niente")
	var facts := AnimalHarm.notice_collar(ottavio, reg, P, collar, &"piazzetta")
	assert_eq(facts.size(), 1)
	assert_eq(facts[0].subject, P, "chi ha il collare è stato lui")
	assert_eq(facts[0].about, &"cane_ottavio")
	assert_true(ottavio.hostility_toward(P) >= Hostility.Level.HOSTILE)
	assert_eq(AnimalHarm.notice_collar(ottavio, reg, P, collar, &"piazzetta").size(), 0, "una volta sola")


func test_two_animals_of_one_owner_are_two_memories() -> void:
	# prova di gioco 13/12: Ginevra ferita e poi Otto ammazzato diventavano un ricordo solo
	var ottavio := _mind(&"ottavio")
	var a := _fact(AnimalHarm.VERB_KILLED, &"ottavio", 5.0)
	a.about = &"ginevra"
	var b := _fact(AnimalHarm.VERB_KILLED, &"ottavio", 6.0)
	b.about = &"cane_ottavio"
	ottavio.memory.add(a)
	ottavio.memory.add(b)
	var told: PackedStringArray = []
	for m: Memory in ottavio.memory.memories:
		if m.verb == AnimalHarm.VERB_KILLED:
			told.append(MemoryText.describe(m, {&"ottavio": "Ottavio"}))
	assert_eq(told.size(), 2, "una per bestia")
	assert_true(" ".join(told).contains("Otto, il cane"), " ".join(told))
	# il gatto della piazza non è di nessuno: il fatto si dice senza padrone
	var cat := _fact(AnimalHarm.VERB_KILLED, &"", 7.0)
	cat.about = &"gatto"
	assert_true(MemoryText.describe(cat, {}).contains("ha ammazzato il gatto della piazza"), MemoryText.describe(cat, {}))
	# il padrone che sente guaire la sua bestia va a vedere, anche se non è curioso né coraggioso
	assert_eq(Investigate.role(AnimalHarm.YELP_KIND, Reflex.Grade.GLANCE, 5.0, 0.0, 0.0, false, 3, true), Investigate.Role.GO)
	assert_eq(Investigate.role(AnimalHarm.YELP_KIND, Reflex.Grade.GLANCE, 5.0, 0.0, 0.0, false, 3, false), Investigate.Role.NONE)
