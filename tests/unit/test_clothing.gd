extends TestCase
## I vestiti come oggetti (ClothingRules): guardaroba, cambiarsi dal baule, capi rubati,
## chiunque li può indossare, salvataggio.


func _ernesto() -> NpcDefinition:
	return load("res://data/npcs/ernesto.tres")


func _dressed(def: NpcDefinition) -> Array:
	var agent := AgentState.create(def.id)
	var wardrobe := Inventory.create(&"baule_prova", 40.0, 30)
	var items := ItemRegistry.new()
	var made := ClothingRules.dress_first_time(def, def.id, agent.worn, wardrobe, items, 8.0)
	agent.dressed = true  # come WorldClothes.dress()
	return [agent, wardrobe, made]


func test_everyone_with_a_house_has_a_wardrobe_of_real_items() -> void:
	for id: StringName in [&"ernesto", &"rosa", &"don_livio", &"nino", &"bill"]:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		var everyday := ClothingRules.set_items(def, &"")
		assert_true(everyday.size() >= 3, "%s ha i capi di tutti i giorni" % id)
		for item_id in ClothingRules.all_items(def):
			var type := ItemDefinition.find(item_id)
			assert_true(type != null and type.is_garment(), "%s: %s è un capo vero" % [id, item_id])
		if id != &"bill":
			assert_true(not ClothingRules.set_items(def, &"pigiama").is_empty(), "%s ha il pigiama" % id)


func test_first_dressing_everyday_on_body_rest_in_the_trunk() -> void:
	var def := _ernesto()
	var r := _dressed(def)
	var agent: AgentState = r[0]
	var wardrobe: Inventory = r[1]
	assert_eq(agent.worn.items.size(), ClothingRules.set_items(def, &"").size())
	assert_true(wardrobe.items.size() > 3, "il resto nel baule")
	for item: ItemInstance in agent.worn.items + wardrobe.items:
		assert_eq(item.owner_id, &"ernesto", "i capi sono suoi")
	var look := ClothingRules.compose(def, agent.worn.items)
	assert_eq(look.headwear, &"coppola")
	assert_true(look.outfit.has(&"nasone"), "il naso resta suo")
	assert_true(look.outfit.has(&"gilet_v"), "il gilet viene dalla camicia")
	var torso := ClothingRules.worn_in(agent.worn, ClothingRules.TORSO)
	assert_eq(look.shirt_color, torso.definition.wear_color)


func test_changing_takes_from_the_trunk_and_puts_back() -> void:
	var def := _ernesto()
	var r := _dressed(def)
	var agent: AgentState = r[0]
	var wardrobe: Inventory = r[1]
	var total: int = agent.worn.items.size() + wardrobe.items.size()
	assert_true(ClothingRules.change_to(def, &"pigiama", def.id, agent.worn, wardrobe, 22.0))
	var torso := ClothingRules.worn_in(agent.worn, ClothingRules.TORSO)
	assert_true(torso.definition.wear_parts.has(&"pigiama"), "ha la giacca del pigiama")
	assert_eq(agent.worn.items.size() + wardrobe.items.size(), total, "non si perde niente")
	assert_true(ClothingRules.change_to(def, &"casa", def.id, agent.worn, wardrobe, 19.5))
	assert_eq(ClothingRules.worn_in(agent.worn, ClothingRules.HEAD), null, "in casa senza coppola")
	assert_true(ClothingRules.change_to(def, &"", def.id, agent.worn, wardrobe, 7.0))
	assert_eq(ClothingRules.worn_in(agent.worn, ClothingRules.HEAD).definition.wear_headwear, &"coppola")


func test_stolen_pyjamas_he_sleeps_dressed() -> void:
	var def := _ernesto()
	var r := _dressed(def)
	var agent: AgentState = r[0]
	var wardrobe: Inventory = r[1]
	var thief := Inventory.create(&"player", 20.0, 8)
	for item: ItemInstance in wardrobe.items.duplicate():
		if item.definition.wear_parts.has(&"pigiama"):
			Inventory.transfer(item, wardrobe, thief, &"player", 12.0)
	var before := ClothingRules.worn_in(agent.worn, ClothingRules.TORSO)
	ClothingRules.change_to(def, &"pigiama", def.id, agent.worn, wardrobe, 22.0)
	assert_eq(ClothingRules.worn_in(agent.worn, ClothingRules.TORSO), before, "senza pigiama resta con la camicia")


func test_anyone_can_wear_someone_elses_clothes() -> void:
	var def := _ernesto()
	var r := _dressed(def)
	var wardrobe: Inventory = r[1]
	var player := AgentState.create(AgentState.PLAYER_ID)
	var shirt: ItemInstance = null
	for item in wardrobe.items:
		if item.definition.wear_slot == ClothingRules.TORSO:
			shirt = item
	Inventory.transfer(shirt, wardrobe, player.inventory, AgentState.PLAYER_ID, 9.0)
	assert_true(ClothingRules.put_on(shirt, player.inventory, player.worn, AgentState.PLAYER_ID, 9.0))
	assert_eq(ClothingRules.wearing_of(player.worn, &"ernesto"), shirt, "addosso al giocatore c'è roba di Ernesto")
	assert_eq(Challenge.spotted(player), shirt, "chi lo vede nota la camicia d'altri addosso")
	assert_false(player.inventory.has(shirt), "non occupa una casella")
	assert_true(ClothingRules.take_off(shirt, player.worn, player.inventory, AgentState.PLAYER_ID, 10.0))
	assert_true(player.inventory.has(shirt))
	assert_eq(Challenge.spotted(player), null, "in tasca, da lontano, non si vede")
	assert_false(ClothingRules.put_on(ItemInstance.create(load("res://data/items/mela.tres"), 99), player.inventory, player.worn, AgentState.PLAYER_ID, 10.0), "una mela non si indossa")


func test_worn_clothes_are_saved() -> void:
	var def := _ernesto()
	var r := _dressed(def)
	var agent: AgentState = r[0]
	var copy := AgentState.create(def.id)
	copy.load_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(agent.to_dict()))))
	assert_eq(copy.worn.items.size(), agent.worn.items.size())
	assert_true(copy.dressed, "non si rifà il guardaroba")
	assert_eq(ClothingRules.worn_in(copy.worn, ClothingRules.HEAD).owner_id, &"ernesto")


func test_which_outfit_when() -> void:
	assert_eq(OutfitRules.look_for(&"camminare", 10.0, false, 6), &"festa", "la domenica il vestito buono")
	assert_eq(OutfitRules.look_for(&"seduto", 20.0, true, 2), &"casa", "la sera in casa")
	assert_eq(OutfitRules.look_for(&"seduto", 20.0, false, 2), &"", "fuori casa quello di sempre")
	assert_eq(OutfitRules.look_for(&"dormire", 14.0, true, 6), &"pigiama")
	assert_eq(OutfitRules.look_for(&"mungere", 6.5, false, 2), &"lavoro")
	var bill: NpcDefinition = load("res://data/npcs/bill.tres")
	assert_eq(OutfitRules.look_for_def(bill, &"dormire", 2.0, true, 2), &"", "Bill non ha il pigiama")
