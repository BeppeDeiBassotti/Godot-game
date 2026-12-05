extends TestCase
## Abitanti che rubano per dispetto (Intention.SPITE in sim/social/, il gesto in
## sim/perception/npc_theft.gd): la tentazione viene dal rancore, dagli scrupoli e dal
## caso; in casa d'altri si prende solo se il padrone non c'è; e la cosa presa è "roba
## d'altri" per la sfida (Challenge).

var rosa: NpcMind
var ernesto: NpcMind
var ctx: WorldContext
var rng: RandomNumberGenerator
var items: ItemRegistry
var cupboard: Inventory


func _init() -> void:
	rng = seeded_rng()
	ctx = WorldContext.new()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	items = ItemRegistry.new()
	ctx.items = items
	rosa = _mind("rosa")
	ernesto = _mind("ernesto")
	cupboard = Inventory.new()
	cupboard.owner_id = &"credenza_ernesto"
	_stock(&"foto_nonno")


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazza"
	return m


func _stock(item_id: StringName, owner: StringName = &"ernesto") -> ItemInstance:
	var item := items.create(ItemDefinition.find(item_id), owner)
	Inventory.transfer(item, null, cupboard, owner, 0.0)
	return item


func _wrong(by: StringName, to: NpcMind, weight: float = -70.0) -> void:
	var m := Memory.new()
	m.id = StringName("torto_%d" % to.memory.memories.size())
	m.subject = by
	m.verb = &"insulted" if weight > -75.0 else &"lied_about"
	m.object = to.npc_id
	m.emotional_weight = weight
	m.game_time = ctx.total_hours()
	to.memory.add(m)


func _stock_list() -> Array[Inventory]:
	return [cupboard] as Array[Inventory]


# --- La tentazione -----------------------------------------------------------------

func test_no_spite_without_a_grudge_or_with_scruples() -> void:
	assert_eq(SocialIntentions.spite_chance(rosa.personality, 10.0), 0.0, "senza rancore niente")
	assert_eq(SocialIntentions.spite_chance(ernesto.personality, 60.0), 0.0, "Ernesto è retto")
	assert_true(SocialIntentions.spite_chance(rosa.personality, 40.0) > 0.0, "Rosa ha meno scrupoli")
	assert_true(SocialIntentions.spite_chance(rosa.personality, 100.0) <= SocialIntentions.SPITE_MAX_CHANCE)


func test_temptation_is_rolled_once_a_day_and_comes_sooner_or_later() -> void:
	_wrong(&"ernesto", rosa)
	_wrong(&"ernesto", rosa, -80.0)
	SocialIntentions.update(rosa, ctx)
	assert_false(rosa.intentions.tempt_rolled.has(&"ernesto"), "il primo giorno ci rimugina soltanto")
	assert_true(rosa.intentions.toward(&"ernesto") != null, "ma il rancore c'è")
	var came := -1
	for d in 60:
		ctx.day += 1
		for m in rosa.memory.memories:
			m.salience = 1.0  # il torto resta fresco per tutta la prova
		SocialIntentions.update(rosa, ctx)
		var held := rosa.intentions.toward(&"ernesto")
		if held != null and held.kind == Intention.SPITE:
			came = d
			break
	assert_true(came >= 0, "in due mesi di rancore la tentazione arriva")
	assert_true(rosa.intentions.is_tempted(&"ernesto", ctx.day))


func test_the_upright_are_never_tempted() -> void:
	_wrong(&"rosa", ernesto)
	for d in 60:
		ctx.day += 1
		for m in ernesto.memory.memories:
			m.salience = 1.0
		SocialIntentions.update(ernesto, ctx)
		var held := ernesto.intentions.toward(&"rosa")
		assert_true(held == null or held.kind != Intention.SPITE)


func test_everyone_knows_the_spite_goal() -> void:
	for m: NpcMind in [rosa, ernesto]:
		var def: GoalDefinition = m.goals.definitions.get(&"dispetto")
		assert_not_null(def)
		assert_eq(def.intention, Intention.SPITE)
		assert_true(def.steps[0].at_about_home)


# --- Il gesto ------------------------------------------------------------------------

func test_takes_something_when_nobody_is_home() -> void:
	_wrong(&"ernesto", rosa)
	var got := NpcTheft.carry_out(rosa, ernesto, _stock_list(), [] as Array[StringName], ctx.total_hours(), rng)
	assert_false(got.is_empty())
	var item: ItemInstance = got["item"]
	assert_true(rosa.agent.inventory.items.has(item))
	assert_false(cupboard.items.has(item))
	assert_eq(item.history[-1]["by"], &"rosa")
	assert_eq(HomeTheft.victim_of(item, &"rosa", {&"ernesto": true, &"rosa": true}), &"ernesto", "per il paese è un furto")
	assert_true(Challenge.is_foreign(item, &"rosa"), "e addosso a lei è roba d'altri")


func test_loses_her_nerve_if_the_owner_is_home() -> void:
	var got := NpcTheft.carry_out(rosa, ernesto, _stock_list(), [&"ernesto"] as Array[StringName], ctx.total_hours(), rng)
	assert_true(got.is_empty())
	assert_eq(cupboard.items.size(), 1)
	assert_true(rosa.intentions.is_resting(Intention.SPITE, &"ernesto", ctx.day + 1), "per un po' non ci riprova")


func test_someone_else_at_home_sees_it() -> void:
	var got := NpcTheft.carry_out(rosa, ernesto, _stock_list(), [&"giulia"] as Array[StringName], ctx.total_hours(), rng)
	assert_eq(got["seen_by"], [&"giulia"] as Array[StringName])


func test_never_takes_keys_or_other_people_s_things() -> void:
	cupboard.items.clear()
	_stock(&"chiave_casa_ernesto")
	_stock(&"foto_ginevra", &"ottavio")
	assert_true(NpcTheft.pick(rosa, &"ernesto", _stock_list(), rng).is_empty())


func test_prefers_money_and_keepsakes() -> void:
	_stock(&"mela")
	_stock(&"barattolo_monete")
	var money := 0
	for i in 200:
		var got := NpcTheft.pick(rosa, &"ernesto", _stock_list(), rng)
		if (got[0] as ItemInstance).item_id == &"barattolo_monete":
			money += 1
	assert_true(money > 80, "i soldi più spesso della mela: %d su 200" % money)


func test_owner_challenges_the_thief_when_they_meet() -> void:
	_wrong(&"ernesto", rosa)
	NpcTheft.carry_out(rosa, ernesto, _stock_list(), [] as Array[StringName], ctx.total_hours(), rng)
	var res := Challenge.between(ernesto, rosa, ctx.total_hours(), ctx.day, rng, {&"ernesto": "Ernesto"})
	assert_false(res.is_empty(), "Ernesto le vede addosso la sua foto e gliene chiede conto")
	assert_eq(res["lines"][0]["situation"], &"sfida_chiede_mio")


func test_intention_book_round_trip_keeps_temptations() -> void:
	rosa.intentions.tempted[&"ernesto"] = 7
	rosa.intentions.tempt_rolled[&"ernesto"] = 5
	var copy := IntentionBook.new()
	copy.load_dict(rosa.intentions.to_dict())
	assert_true(copy.is_tempted(&"ernesto", 6))
	assert_eq(int(copy.tempt_rolled[&"ernesto"]), 5)


## Revisione 0.7: a chi abita sotto lo stesso tetto non viene la tentazione del dispetto.
func test_no_spite_under_the_same_roof() -> void:
	var home := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassapanca")
	home.add_member(&"ernesto")
	ctx.households[&"casa_rosa"] = home
	_wrong(&"ernesto", rosa)
	_wrong(&"ernesto", rosa, -80.0)
	for d in 60:
		ctx.day += 1
		for m in rosa.memory.memories:
			m.salience = 1.0
		SocialIntentions.update(rosa, ctx)
		var held := rosa.intentions.toward(&"ernesto")
		assert_true(held == null or held.kind != Intention.SPITE, "niente dispetti in casa (giorno %d)" % d)
	assert_false(rosa.intentions.tempted.has(&"ernesto"))


func test_owner_downstairs_counts_as_home() -> void:
	assert_true(NpcTheft.owner_in_building(&"caserma", &"caserma"), "di sotto in caserma è in casa sua")
	assert_false(NpcTheft.owner_in_building(&"caserma", &""), "fuori all'aperto non c'è")
	assert_false(NpcTheft.owner_in_building(&"", &""), "una casa senza edificio non conta")
