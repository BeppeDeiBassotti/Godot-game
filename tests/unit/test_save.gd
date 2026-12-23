extends TestCase
## Salvataggio (docs/schede/04_salvataggio.md): il registro delle sezioni e l'andata e
## ritorno delle parti della simulazione, passando da testo JSON vero.

const IDS: Array[StringName] = [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]
const STEP := 0.1


## Come fa SaveSystem: testo JSON e ritorno (scopre chiavi numeriche e interi decimali).
func _through_json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(SaveCodec.plain(d)))


## Forma confrontabile: dopo il JSON i numeri sono tutti decimali.
func _same(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(_through_json(a)) == JSON.stringify(_through_json(b))


func _village(days: float) -> Dictionary:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng(7)
	ctx.places = TestPlaces.village()
	ctx.items = ItemRegistry.new()
	ctx.animals = AnimalRegistry.new()
	var minds := {}
	for id in IDS:
		var mind := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		minds[id] = mind
		ctx.households[mind.household.house_id] = mind.household
	var t := GameTime.starting_at(1, 6.0)
	while t.total_hours < 6.0 + days * 24.0:
		ctx.day = t.day()
		ctx.hour = t.hour()
		for id in IDS:
			var mind: NpcMind = minds[id]
			ctx.npc_places[id] = mind.current_target
			ctx.npc_positions[id] = TestPlaces.position_of(ctx.places, mind.current_target)
		for id in IDS:
			(minds[id] as NpcMind).tick(STEP, ctx)
		t.total_hours += STEP
	return {"minds": minds, "ctx": ctx}


func test_registry_loads_in_order_and_tolerates_missing_sections() -> void:
	var reg := SaveRegistry.new()
	var loaded: Array[String] = []
	reg.register(&"b", func() -> Dictionary: return {"x": &"ciao", "v": Vector3(1, 2, 3)},
		func(d: Dictionary) -> void: loaded.append("b:" + String(d.get("x", "?"))), 20)
	reg.register(&"a", func() -> Dictionary: return {"n": 3},
		func(d: Dictionary) -> void: loaded.append("a:" + str(int(d.get("n", -1)))), 10)
	var data := _through_json(reg.collect({"day": 4}))
	assert_eq(int(data["format"]), SaveRegistry.FORMAT)
	assert_eq(data["sections"]["b"]["v"], [1.0, 2.0, 3.0], "Vector3 come array")
	assert_eq(reg.apply(data), "")
	assert_eq(loaded, ["a:3", "b:ciao"], "in ordine, con i valori")
	# Una sezione nuova che il salvataggio vecchio non conosce riceve {}.
	reg.register(&"soldi", func() -> Dictionary: return {}, func(d: Dictionary) -> void: loaded.append("soldi:%d" % d.size()), 30)
	loaded.clear()
	assert_eq(reg.apply(data), "")
	assert_true(loaded.has("soldi:0"))
	data["format"] = SaveRegistry.FORMAT + 1
	assert_true(reg.apply(data) != "", "un salvataggio più nuovo si rifiuta")


## Un salvataggio di prima che il paese fosse ridisposto: via le posizioni, il resto intatto.
func test_format_2_drops_positions_and_keeps_the_rest() -> void:
	var data := SaveRegistry.migrate({"format": 2, "sections": {
		"corpi": {"player": {"pos": [1.0, 0.0, 2.0]}},
		"oggetti_a_terra": {"items": [{"pos": [3.0, 0.0, 4.0]}]},
		"menti": {"ernesto": {"goals": 1}},
		"contenitori": {"dispensa": {"items": []}},
	}})
	var sections: Dictionary = data["sections"]
	assert_eq(int(data["format"]), SaveRegistry.FORMAT)
	assert_false(sections.has("corpi"), "i corpi stanno dove li mette la scena")
	assert_false(sections.has("oggetti_a_terra"), "gli oggetti stanno dove li mette la scena")
	assert_eq(sections["menti"], {"ernesto": {"goals": 1}})
	assert_true(sections.has("contenitori"))
	var today := SaveRegistry.migrate({"format": SaveRegistry.FORMAT, "sections": {"corpi": {"player": {}}}})
	assert_true((today["sections"] as Dictionary).has("corpi"), "un salvataggio di oggi tiene le posizioni")


func test_minds_round_trip_after_three_days() -> void:
	var world := _village(3.0)
	var minds: Dictionary = world["minds"]
	var ernesto: NpcMind = minds[&"ernesto"]
	ernesto.relationship_with(AgentState.PLAYER_ID).hostility = Hostility.Level.WARNING
	ernesto.stolen_items[42] = {"hour": 30.0, "item": &"mela", "suspect": &"player"}
	ernesto.challenged[7] = 2
	ernesto.topic_state(&"miniera")["level"] = 2
	ernesto.agent.money = 87
	ernesto.attachments[&"coltello"] = 0.8
	var amore := ernesto.relationship_with(&"rosa")
	amore.attraction = 42.0
	amore.chemistry = 0.66
	ernesto.recent_tics.assign(["neh", "mah"])
	var saved := {}
	for id in IDS:
		saved[id] = _through_json(MindSave.to_dict(minds[id]))
	for id in IDS:
		var fresh := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		MindSave.load_dict(fresh, saved[id])
		assert_true(_same(MindSave.to_dict(fresh), saved[id]), "%s: stesso stato dopo il ritorno" % id)
		if id == &"ernesto":
			assert_eq(fresh.hostility_toward(AgentState.PLAYER_ID), Hostility.Level.WARNING)
			assert_true(fresh.stolen_items.has(42), "chiavi numeriche tornate intere")
			assert_eq(fresh.stolen_items[42]["suspect"], &"player")
			assert_eq(int(fresh.challenged[7]), 2)
			assert_eq(fresh.memory.memories.size(), ernesto.memory.memories.size())
			assert_eq(fresh.agent.money, 87, "i soldi dell'abitante tornano")
			assert_almost(float(fresh.attachments[&"coltello"]), 0.8)
			assert_almost(fresh.relationship_with(&"rosa").attraction, 42.0)
			assert_almost(fresh.relationship_with(&"rosa").chemistry, 0.66)
			assert_eq(fresh.recent_tics, ["neh", "mah"] as Array[String])


func test_loaded_mind_keeps_living() -> void:
	var world := _village(1.0)
	var ctx: WorldContext = world["ctx"]
	var rosa: NpcMind = world["minds"][&"rosa"]
	var copy := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	MindSave.load_dict(copy, _through_json(MindSave.to_dict(rosa)))
	for i in 40:
		copy.tick(STEP, ctx)
	assert_not_null(copy.current, "dopo il caricamento sceglie di nuovo cosa fare")


func test_agent_round_trip_with_hands_backpack_and_needs() -> void:
	var reg := ItemRegistry.new()
	var a := AgentState.create(AgentState.PLAYER_ID)
	var zaino := reg.create(ItemDefinition.find(&"zaino"))
	var mela := reg.create(ItemDefinition.find(&"mela"), &"rosa")
	Inventory.transfer(zaino, null, a.inventory, a.id, 1.0)
	Inventory.transfer(mela, null, a.inventory, a.id, 1.0)
	assert_true(a.equip(zaino, AgentState.SLOT_BACK))
	assert_true(a.equip(mela, AgentState.SLOT_MAIN))
	var sete := Need.new()
	sete.id = &"sete"
	sete.value = 33.0
	a.needs[&"sete"] = sete
	a.mood_bonus = 5.0
	a.condition.health = 61.0
	var saved := _through_json(a.to_dict())
	var b := AgentState.create(AgentState.PLAYER_ID)
	b.load_dict(saved)
	assert_eq(b.inventory.items.size(), 2)
	assert_eq(b.equipped_in(AgentState.SLOT_BACK).uid, zaino.uid)
	assert_eq(b.equipped_in(AgentState.SLOT_MAIN).uid, mela.uid)
	assert_eq(b.equipped_in(AgentState.SLOT_MAIN).owner_id, &"rosa")
	assert_almost(b.needs[&"sete"].value, 33.0)
	assert_almost(b.condition.health, 61.0)
	assert_true(_same(b.to_dict(), saved))


## Release 0.4: i bisogni del giocatore (fame, sete, sonno, igiene, bagno) e le volte
## che la vescica ha ceduto tornano uguali, anche su un giocatore appena creato.
func test_player_needs_of_04_round_trip() -> void:
	var a := AgentState.create(AgentState.PLAYER_ID)
	a.needs = NeedRules.player_needs()
	var values := {}
	var v := 12.5
	for id: StringName in a.needs:
		a.needs[id].value = v
		values[id] = v
		v += 17.0
	a.accidents = 2
	a.money = 23
	var saved := _through_json(a.to_dict())
	var b := AgentState.create(AgentState.PLAYER_ID)
	b.needs = NeedRules.player_needs()
	b.load_dict(saved)
	assert_eq(b.needs.size(), values.size())
	for id: StringName in values:
		assert_almost(b.needs[id].value, float(values[id]))
	assert_eq(b.accidents, 2)
	assert_eq(b.money, 23, "i soldi in tasca (0.5) tornano")
	assert_true(b.needs.has(&"bagno"), "il bagno c'è")
	assert_true(_same(b.to_dict(), saved))


## Il forestiero: chi ha conosciuto di persona e di chi ha solo sentito parlare.
func test_player_knowledge_people_round_trip() -> void:
	var pk := PlayerKnowledge.new()
	pk.knows_everyone = false
	pk.meet(&"rosa", 8.0)
	pk.hear_of(&"ottavio", &"rosa", 9.5)
	var back := PlayerKnowledge.from_dict(_through_json(pk.to_dict()))
	assert_false(back.knows_everyone)
	assert_true(back.has_met(&"rosa"))
	assert_true(back.knows_person(&"ottavio"))
	assert_false(back.has_met(&"ottavio"))
	assert_false(back.knows_person(&"giulia"))


func test_household_and_relationship_write_enums_by_name() -> void:
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.KEY_UNDER_MAT, &"zerbino")
	h.door_locked = true
	var d := _through_json(h.to_dict())
	assert_eq(d["key_habit"], "KEY_UNDER_MAT")
	var h2 := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassapanca")
	h2.load_dict(d)
	assert_eq(h2.key_habit, Household.KeyHabit.KEY_UNDER_MAT)
	assert_true(h2.door_locked)
	var r := Relationship.create(10.0, 5.0)
	r.hostility = Hostility.Level.FLEEING
	r.tags.append(&"lied_to_me")
	var rd := _through_json(r.to_dict())
	assert_eq(rd["hostility"], "FLEEING")
	var r2 := Relationship.from_dict(rd)
	assert_eq(r2.hostility, Hostility.Level.FLEEING)
	assert_eq(r2.tags, [&"lied_to_me"])


## Revisione 0.7: quello che teneva afferrato non si salva, e l'AgentState del giocatore
## sopravvive alla scena: al caricamento non deve restare "in mano".
func test_loading_drops_what_was_carried() -> void:
	var reg := ItemRegistry.new()
	var a := AgentState.create(AgentState.PLAYER_ID)
	var saved := _through_json(a.to_dict())
	a.carrying = reg.create(ItemDefinition.find(&"mela"), &"rosa")
	a.carrying_away = true
	a.load_dict(saved)
	assert_true(a.carrying == null, "niente in mano dopo il caricamento")
	assert_false(a.carrying_away)


## Un salvataggio della 0.6 non conosce Gigi: caricandolo, Rosa tiene la relazione
## della scheda con lui (e restano sposati), mentre le relazioni salvate vincono.
func test_old_save_keeps_relationships_with_new_villagers() -> void:
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	rosa.relationship_with(&"ernesto").affection = -33.0
	var saved := _through_json(MindSave.to_dict(rosa))
	(saved["relationships"] as Dictionary).erase("gigi")
	(saved["relationships"] as Dictionary).erase("nino")
	var loaded := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	MindSave.load_dict(loaded, saved)
	assert_almost(loaded.affection_for(&"ernesto"), -33.0)
	assert_true(loaded.relationships.has(&"nino"), "la relazione della scheda con chi non c'era")
	assert_eq(Bonds.partner_of(loaded), &"gigi", "marito e moglie restano in coppia")
	# chi si è lasciato nel gioco non torna in coppia per questo
	var broken := _through_json(MindSave.to_dict(rosa))
	(broken["relationships"]["gigi"]["tags"] as Array).erase(String(Bonds.TAG_COUPLE))
	var after := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	MindSave.load_dict(after, broken)
	assert_eq(Bonds.partner_of(after), &"", "una relazione salvata non viene riscritta dalla scheda")


## Gli oggetti di partenza di chi nel salvataggio non c'era prendono un id oltre
## quelli salvati (WorldSave li rinumera dopo aver rimesso il contatore).
func test_kept_fresh_items_get_ids_past_the_saved_ones() -> void:
	var reg := ItemRegistry.new()
	var mela := reg.create(ItemDefinition.find(&"mela"))
	assert_eq(mela.uid, 1)
	reg.from_dict({"next_uid": 40.0})
	assert_eq(reg.next_uid, 40)
	reg.renumber(mela)
	assert_eq(mela.uid, 40)
	assert_eq(reg.next_uid, 41)


func test_household_without_caution_in_the_save_keeps_its_own() -> void:
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassapanca")
	h.become_cautious(12.0)
	var d := _through_json(h.to_dict())
	d.erase("cautious_hours_left")
	h.load_dict(d)
	assert_almost(h.cautious_hours_left, 12.0)


func test_spawner_state_round_trip_keeps_picked_mushrooms_gone() -> void:
	var st := SpawnerState.new()
	st.hours_since_spawn = 7.5
	st.add("res://world/items/fungo.tscn", Vector3(1.2, 0.03, -0.4), 1.5, 100.0, true)
	st.add("res://world/items/fungo.tscn", Vector3(-0.5, 0.03, 0.9), 0.2, 130.0, true)
	var back := SpawnerState.from_dict(_through_json(st.to_dict()), 140.0)
	assert_eq(back.items.size(), 2, "i due pezzi rimasti tornano")
	assert_eq(back.hours_since_spawn, 7.5, "il tempo di ricrescita riparte da dove era")
	assert_eq(float(back.items[1]["born"]), 130.0, "l'età serve al marciume")
	assert_true((back.items[0]["pos"] as Vector3).is_equal_approx(Vector3(1.2, 0.03, -0.4)), "posto")
	assert_true(bool(back.items[0]["frozen"]), "resta appoggiato al terreno")
	# nessun pezzo nato nel futuro, righe senza scena scartate
	var odd := SpawnerState.from_dict({"items": [{"scene": "a", "born": 999.0}, {"scene": ""}, 3]}, 50.0)
	assert_eq(odd.items.size(), 1)
	assert_eq(float(odd.items[0]["born"]), 50.0)
	# fonte svuotata: salvata vuota resta vuota
	assert_eq(SpawnerState.from_dict(_through_json(SpawnerState.new().to_dict()), 0.0).items.size(), 0)


func test_half_turn_is_saved_the_same_way_after_a_reload() -> void:
	# la paglia girata di mezzo giro: 3,142 supera PI e tornava come -3,141
	for a: float in [PI, -PI, 3.1412, -3.1412, 3.14, 1.5708, 0.0]:
		var saved := SaveCodec.angle(a)
		assert_true(absf(saved) < PI, "%f resta dentro il mezzo giro" % a)
		assert_eq(SaveCodec.angle(Basis(Vector3.UP, saved).get_euler().y), saved, "%f torna uguale" % a)
		assert_true(absf(angle_difference(a, saved)) < 0.002, "%f è lo stesso verso" % a)
