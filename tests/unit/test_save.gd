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
