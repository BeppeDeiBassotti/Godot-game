extends TestCase
## Casa: dispensa che si svuota e si riempie, luci, porta e abitudini con le chiavi.


func test_pantry_empties_and_refills() -> void:
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassetto", 1)
	assert_true(h.take_portion())
	assert_false(h.take_portion(), "dispensa vuota")
	assert_eq(h.pantry_need(), 1.0)
	h.restock(100)
	assert_eq(h.pantry, h.pantry_capacity, "non oltre la capienza")
	assert_eq(h.pantry_need(), 0.0)


func test_eating_needs_food_and_shopping_restocks() -> void:
	var mind := NpcMind.new()
	mind.npc_id = &"rosa"
	mind.household = Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassetto", 0)
	var ctx := WorldContext.new()
	ctx.households[&"casa_rosa"] = mind.household
	var eat := NpcAction.new()
	eat.uses_pantry = true
	assert_eq(eat.score(mind, ctx), 0.0, "frigo vuoto: niente pranzo a casa")
	var shop := NpcAction.new()
	shop.restocks_pantry = 4
	shop.start(mind, ctx)
	assert_eq(mind.household.pantry, 4)
	eat.start(mind, ctx)
	assert_eq(mind.household.pantry, 3, "mangiare consuma una porzione")


func test_key_habits() -> void:
	var open := Household.create(&"a", &"a", Household.KeyHabit.OPEN_BY_DAY, &"x")
	open.update(12.0, false, false)
	assert_false(open.door_locked, "di giorno aperta anche se esce")
	open.update(23.0, true, false)
	assert_true(open.door_locked, "di notte chiude")
	var locked := Household.create(&"b", &"b", Household.KeyHabit.ALWAYS_LOCKED, &"x")
	locked.update(12.0, true, false)
	assert_true(locked.door_locked)
	var mat := Household.create(&"c", &"c", Household.KeyHabit.KEY_UNDER_MAT, &"sotto_zerbino")
	mat.update(12.0, true, false)
	assert_false(mat.door_locked, "in casa e sveglio: aperta")
	mat.update(12.0, false, false)
	assert_true(mat.door_locked, "esce: chiude e lascia la chiave sotto lo zerbino")


func test_who_can_open() -> void:
	var h := Household.create(&"casa_giulia", &"giulia", Household.KeyHabit.ALWAYS_LOCKED, &"valigia")
	h.update(12.0, false, false)
	assert_true(h.can_open(&"giulia"))
	assert_false(h.can_open(&"player"))
	assert_true(h.can_open(&"player", true), "con la chiave di scorta sì")


func test_lights_only_when_home_awake_and_dark() -> void:
	var h := Household.create(&"a", &"a", Household.KeyHabit.OPEN_BY_DAY, &"x")
	h.update(20.0, true, false)
	assert_true(h.lights_on)
	h.update(20.0, true, true)
	assert_false(h.lights_on, "dorme: luce spenta")
	h.update(20.0, false, false)
	assert_false(h.lights_on, "fuori casa: luce spenta")
	h.update(13.0, true, false)
	assert_false(h.lights_on, "di giorno non serve")


func test_owner_filter() -> void:
	var ctx := WorldContext.new()
	ctx.places = TestPlaces.village()
	var mind := NpcMind.new()
	mind.npc_id = &"rosa"
	mind.home_place = &"casa_rosa"
	ctx.npc_positions[&"rosa"] = Vector3(18.8, 0, 7.7)
	var sleep := NpcAction.new()
	sleep.target_tag = &"letto"
	sleep.owner_filter = NpcAction.OwnerFilter.OWN
	assert_eq(sleep.choose_target(mind, ctx), &"letto_rosa")
	var drink := NpcAction.new()
	drink.target_tag = &"acqua"
	ctx.npc_positions[&"rosa"] = Vector3(33, 0, 1)  # davanti a casa di Ottavio
	assert_true(drink.choose_target(mind, ctx) != &"casa_ottavio", "non beve a casa d'altri")
	var visit := NpcAction.new()
	visit.target_tag = &"casa"
	visit.owner_filter = NpcAction.OwnerFilter.OTHERS
	assert_eq(visit.choose_target(mind, ctx), &"casa_ottavio", "una visita va a casa d'altri, la più vicina")


func test_talk_cooldown() -> void:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.npc_places = {&"rosa": &"osteria", &"ottavio": &"osteria"}
	var mind := NpcMind.new()
	mind.npc_id = &"rosa"
	var talks := [0]
	mind.talked_with.connect(func(_o: StringName) -> void: talks[0] += 1)
	var talk := TalkAction.new()
	for i in 10:
		ctx.hour = 20.0 + i * 0.05
		talk.perform(mind, 0.05, ctx)
	assert_eq(talks[0], 1, "una sola chiacchierata in mezz'ora con la stessa persona")
	ctx.hour = 21.2
	talk.perform(mind, 0.05, ctx)
	assert_eq(talks[0], 2, "dopo un'ora si torna a parlare")
