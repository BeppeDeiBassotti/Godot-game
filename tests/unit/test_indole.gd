extends TestCase
## L'indole degli abitanti (bibbia dei personaggi): paure personali (Fears), modo di
## andare nel panico (Panic), regali amati e odiati (GiftTalk), desideri (WishTalk).

const NPCS: Array[StringName] = [&"ernesto", &"ines", &"michele", &"rosa", &"gigi", &"pina", &"nino", &"don_livio",
	&"giulia", &"ottavio", &"aldo", &"chiara", &"ettore", &"toni", &"cuccurullo", &"bill"]


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func _session(mind: NpcMind, affection: float) -> DialogueSession:
	mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(affection, affection)
	var knowledge := PlayerKnowledge.new()
	knowledge.meet(mind.npc_id, 1.0)
	var s := DialogueSession.new()
	s.mind = mind
	s.books = [VoiceProfile.for_npc(mind.npc_id).book] as Array[PhraseBook]
	s.menu = DialogueMenu.new()
	s.topics = TopicBook.new()
	s.knowledge = knowledge
	return s


func _ctx(hour := 10.0) -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = hour
	return ctx


func _item(id: StringName) -> ItemInstance:
	return ItemInstance.create(load("res://data/items/%s.tres" % id), 900)


func test_every_sheet_is_complete_and_uses_known_ids() -> void:
	for id in NPCS:
		var p := (load("res://data/npcs/%s.tres" % id) as NpcDefinition).personality
		assert_false(p.fears.is_empty(), "%s ha una paura" % id)
		for f in p.fears:
			assert_true(Fears.CATALOG.has(f), "%s: paura sconosciuta %s" % [id, f])
		assert_true(Panic.STYLES.has(p.panic_style), "%s: panico sconosciuto %s" % [id, p.panic_style])
		assert_true(p.wish_small != "" and p.wish_medium != "", "%s ha i suoi desideri" % id)
		assert_false(p.gifts_loved.is_empty(), "%s ha un regalo che ama" % id)
		for item: StringName in p.gifts_loved + p.gifts_hated + p.wish_items:
			assert_true(ResourceLoader.exists("res://data/items/%s.tres" % item), "%s: oggetto sconosciuto %s" % [id, item])
			assert_false(SubstanceRules.is_substance(item), "%s: %s si offre, non si regala" % [id, item])
		for item: StringName in p.gifts_loved + p.wish_items:
			assert_false(p.gifts_hated.has(item), "%s ama e odia %s" % [id, item])


func test_old_saves_keep_the_sheet_fears() -> void:
	var old := MindSave.to_dict(_mind(&"rosa"))
	var rosa := _mind(&"rosa")
	MindSave.load_dict(rosa, JSON.parse_string(JSON.stringify(SaveCodec.plain(old))))
	assert_true(rosa.personality.fears.has(&"zombie"), "le paure vengono dalla scheda, non dal salvataggio")
	assert_eq(rosa.personality.panic_style, Panic.GATHER)


func test_fear_of_guns_makes_the_first_shot_enough_and_terror_longer() -> void:
	var gigi := _mind(&"gigi")
	assert_eq(Terror.shots_to_panic(gigi), 1, "Gigi teme le armi: basta un colpo")
	var calm := _mind(&"gigi")
	calm.personality.fears.clear()
	Terror.terrify(gigi, 3.0, Terror.CAUSE_SHOTS, 10.0)
	Terror.terrify(calm, 3.0, Terror.CAUSE_SHOTS, 10.0)
	assert_true(MoodRules.until_of(gigi, MoodRules.TERRIFIED) > MoodRules.until_of(calm, MoodRules.TERRIFIED), "e gli dura di più")


func test_a_personal_fear_shakes_only_who_has_it_and_not_every_minute() -> void:
	var livio := _mind(&"don_livio")
	assert_eq(Fears.on_noise(livio, &"campana", 20.0), &"campana")
	assert_true(MoodRules.is_shaken(livio, 20.5), "resta scosso")
	assert_eq(Fears.on_noise(livio, &"campana", 21.0), &"", "non due volte nella stessa sera")
	assert_eq(Fears.on_noise(livio, &"campana", 40.0), &"campana", "il giorno dopo sì")
	assert_eq(Fears.on_noise(_mind(&"rosa"), &"campana", 20.0), &"", "a Rosa la campana non fa niente")


func test_a_bicycle_or_a_lit_torch_frightens_who_fears_them() -> void:
	var player := AgentState.create(AgentState.PLAYER_ID)
	var bike: ItemDefinition = load("res://data/items/bicicletta.tres")
	assert_eq(Fears.on_sight(_mind(&"giulia"), player, bike, 10.0), &"biciclette")
	assert_eq(Fears.on_sight(_mind(&"nino"), player, bike, 10.0), &"", "a Nino le biciclette piacciono")
	assert_eq(Fears.on_sight(_mind(&"giulia"), player, null, 10.0), &"")
	var torch := _item(&"fiaccola")
	Inventory.transfer(torch, null, player.inventory, AgentState.PLAYER_ID, 0.0)
	assert_true(player.equip(torch, AgentState.SLOT_MAIN))
	assert_eq(Fears.on_sight(_mind(&"ottavio"), player, null, 10.0), &"", "spenta non fa paura")
	FireRules.set_lit(torch, 10.0)
	assert_eq(Fears.on_sight(_mind(&"ottavio"), player, null, 10.0), &"fuoco", "accesa sì")


func test_crowd_and_night_woods_lower_the_wish_but_not_at_home() -> void:
	var ctx := _ctx(23.0)
	ctx.places[&"bosco"] = PlaceInfo.create(&"bosco", Vector3.ZERO)
	ctx.places[&"casa_rosa"] = PlaceInfo.create(&"casa_rosa", Vector3.ZERO, [], 0.0, 24.0, &"rosa")
	var walk := NpcAction.new()
	walk.id = &"passeggiata"
	walk.target_place = &"bosco"
	assert_almost(Fears.action_factor(_mind(&"rosa"), walk, ctx), Fears.NIGHT_WOODS, 0.001, "di notte nel bosco no")
	assert_almost(Fears.action_factor(_mind(&"giulia"), walk, ctx), 1.0, 0.001, "Giulia ci va")
	ctx.hour = 11.0
	assert_almost(Fears.action_factor(_mind(&"rosa"), walk, ctx), 1.0, 0.001, "di giorno sì")
	for who: StringName in [&"aldo", &"ines", &"nino", &"pina"]:
		ctx.npc_places[who] = &"bosco"
	assert_almost(Fears.action_factor(_mind(&"michele"), walk, ctx), Fears.CROWDED, 0.001, "Michele evita la folla")
	walk.target_place = &"casa_rosa"
	assert_almost(Fears.action_factor(_mind(&"rosa"), walk, ctx), 1.0, 0.001, "a casa sua niente paure")


func test_each_one_takes_shelter_in_his_own_way() -> void:
	var now := 34.0  # le dieci del secondo giorno
	var where := {&"rosa": &"osteria", &"don_livio": &"chiesa", &"michele": &"bosco", &"pina": &"casa_pina"}
	for id: StringName in where:
		var m := _mind(id)
		Terror.terrify(m, 5.0, Terror.CAUSE_SHOTS, now)
		assert_eq(Panic.refuge(m, now + 0.1), where[id], "%s si rifugia nel posto suo" % id)
	var michele := _mind(&"michele")
	Terror.terrify(michele, 3.0, Terror.CAUSE_ZOMBIE, now)
	assert_eq(Panic.refuge(michele, now), &"casa_ernesto", "con gli zombie nel bosco no")
	var rosa := _mind(&"rosa")
	Terror.terrify(rosa, 3.0, Terror.CAUSE_SHOTS, 26.0)
	assert_eq(Panic.refuge(rosa, 26.0), &"casa_rosa", "alle due di notte è già a casa")
	var livio := _mind(&"don_livio")
	Terror.terrify(livio, 10.0, Terror.CAUSE_CORPSE, now)
	assert_eq(Panic.refuge(livio, now + Panic.REFUGE_HOURS + 0.1), &"casa_don_livio", "dopo qualche ora torna a casa")


func test_the_terrified_mind_walks_to_its_refuge() -> void:
	var livio := _mind(&"don_livio")
	var ctx := _ctx(10.0)
	ctx.day = 2
	for id: StringName in [&"chiesa", &"casa_don_livio", &"piazzetta"]:
		ctx.places[id] = PlaceInfo.create(id, Vector3.ZERO, [], 0.0, 24.0, &"don_livio" if id == &"casa_don_livio" else &"")
	livio.tick(0.05, ctx)
	Terror.terrify(livio, 5.0, Terror.CAUSE_SHOTS, ctx.total_hours())
	ctx.hour = 10.1
	livio.tick(0.05, ctx)
	assert_eq(livio.current.id, MoodRules.HIDE_ID)
	assert_eq(livio.current_target, &"chiesa", "corre in chiesa a pregare")
	assert_eq(livio.current.animation, &"pregare")
	ctx.locked_places[&"chiesa"] = &"aldo"
	livio.tick(0.05, ctx)
	assert_eq(livio.current_target, &"casa_don_livio", "trova chiuso: ripiega su casa sua")


func test_who_gathers_and_who_protects_is_followed() -> void:
	var now := 34.0
	var rosa := _mind(&"rosa")
	var ines := _mind(&"ines")
	var ernesto := _mind(&"ernesto")
	for m: NpcMind in [rosa, ines, ernesto]:
		Terror.terrify(m, 4.0, Terror.CAUSE_SHOTS, now)
	assert_true(Panic.take_new(rosa), "il grido, una volta")
	assert_false(Panic.take_new(rosa), "e una sola")
	assert_true(Panic.follow(ines, rosa, now), "Ines va dietro a Rosa")
	assert_eq(Panic.refuge(ines, now), &"osteria")
	assert_false(Panic.follow(ernesto, rosa, now), "Ernesto resta a guardare casa sua")
	var chiara := _mind(&"chiara")
	var nino := _mind(&"nino")
	Terror.terrify(chiara, 4.0, Terror.CAUSE_SHOTS, now)
	Terror.terrify(nino, 4.0, Terror.CAUSE_SHOTS, now)
	assert_false(Panic.follow(nino, chiara, now, true), "con la mamma accanto resta con lei")
	assert_true(Panic.follow(nino, chiara, now), "da solo va con la maestra")
	assert_eq(Panic.refuge(nino, now), &"casa_maestra")
	assert_false(Panic.follow(ines, chiara, now), "i grandi no")


func test_the_doctor_recovers_soon() -> void:
	var ettore := _mind(&"ettore")
	Terror.terrify(ettore, 3.0, Terror.CAUSE_RETURN, 10.0)
	var pina := _mind(&"pina")
	Terror.terrify(pina, 3.0, Terror.CAUSE_RETURN, 10.0)
	assert_true(MoodRules.until_of(ettore, MoodRules.TERRIFIED) < MoodRules.until_of(pina, MoodRules.TERRIFIED))


func test_loved_and_hated_gifts() -> void:
	var toni := _mind(&"toni")
	var bell: ItemDefinition = load("res://data/items/campanaccio.tres")
	var plain := _mind(&"toni")
	plain.personality.gifts_loved.clear()
	plain.personality.wish_items.clear()
	assert_true(GiftTalk.liking(toni, bell) > GiftTalk.liking(plain, bell) + GiftTalk.LIKED_POINTS - 0.1, "il campanaccio è il suo sogno")
	var s := _session(toni, 10.0)
	s.player_inventory = Inventory.new()
	var wished := _item(&"campanaccio")
	Inventory.transfer(wished, null, s.player_inventory, AgentState.PLAYER_ID, 0.0)
	var before := toni.affection_for(AgentState.PLAYER_ID)
	GiftTalk.give(s, wished, _ctx(), seeded_rng())
	assert_eq(s.last_situation, &"regalo_sogno")
	assert_true(toni.affection_for(AgentState.PLAYER_ID) > before)
	var flower := _item(&"genziana")
	Inventory.transfer(flower, null, s.player_inventory, AgentState.PLAYER_ID, 0.0)
	before = toni.affection_for(AgentState.PLAYER_ID)
	GiftTalk.give(s, flower, _ctx(), seeded_rng())
	assert_eq(s.last_situation, &"regalo_odia", "i fiori di monte li coglieva sua moglie")
	assert_true(toni.affection_for(AgentState.PLAYER_ID) < before, "e gli fa male")
	assert_true(s.player_inventory.items.has(flower), "non lo prende")


func test_wishes_open_up_with_confidence() -> void:
	var ctx := _ctx()
	var cold := _session(_mind(&"gigi"), 0.0)
	var row := WishTalk.options(cold)[0]
	WishTalk.choose(cold, row, ctx, ctx.rng)
	assert_eq(cold.last_situation, &"desiderio_no", "al primo che passa non lo dice")
	assert_eq(cold.knowledge.facts.size(), 0)
	var gigi := _mind(&"gigi")
	var s := _session(gigi, 40.0)
	WishTalk.choose(s, WishTalk.options(s)[0], ctx, ctx.rng)
	assert_eq(s.last_situation, &"desiderio_piccolo")
	assert_true(s.knowledge.knows(&"desiderio_piccolo_gigi"))
	assert_true(WishTalk.options(s).all(func(o: DialogueOption) -> bool: return o.kind != DialogueOption.Kind.WISH), "una domanda per volta")
	s.asked_wish = false
	WishTalk.choose(s, WishTalk.options(s)[0], ctx, ctx.rng)
	assert_eq(s.last_situation, &"desiderio_medio", "la volta dopo quello più grande")
	WishTalk.choose(s, WishTalk.options(s)[0], ctx, ctx.rng)
	assert_eq(s.last_situation, &"confida_paura")
	var names := {&"gigi": "Gigi"}
	assert_true(Notebook.title(&"confida_paura_gigi", names).contains("le armi"), "e resta nel taccuino")
	assert_true(Notebook.title(&"desiderio_piccolo_gigi", names).contains("giovedì"))


func test_new_traits_do_something() -> void:
	var p := Personality.new()
	p.traits = [&"ingenuo"]
	assert_true(CharacterTraits.doubt(p) < 0.0, "l'ingenuo ci casca")
	p.traits = [&"vanitoso"]
	assert_true(CharacterTraits.weight_factor(p, &"complimented") > 1.0)
	p.traits = [&"testardo"]
	assert_true(CharacterTraits.forgiveness_factor(p) < 1.0 and CharacterTraits.grit(p) > 0.0)
	p.traits = [&"codardo"]
	assert_true(CharacterTraits.threat_weakness(p) > 0.0 and CharacterTraits.dread_factor(p, Terror.CAUSE_SHOTS) > 1.0)
	p.traits = [&"superstizioso"]
	assert_true(CharacterTraits.dread_factor(p, Terror.CAUSE_CORPSE) > 1.0)
	assert_almost(CharacterTraits.dread_factor(p, Terror.CAUSE_SHOTS), 1.0, 0.001)
	p.traits = [&"ipocondriaco"]
	var wash := NpcAction.new()
	wash.satisfies = {&"igiene": 10.0}
	assert_true(CharacterTraits.action_factor(p, wash) > 1.0)
