extends TestCase
## Famiglie e bambini (scheda 14, N2): una casa con più abitanti (dispensa, luci e
## porta in comune), marito e moglie che partono in coppia, i bambini che non si
## possono ferire e corrono da un genitore, e la bestia che segue sempre il padrone.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const MODEL: PhraseModel = preload("res://data/dialogue/modello_frasi.tres")


func _def(id: StringName, age: int, home: StringName, family := {}) -> NpcDefinition:
	var d := NpcDefinition.new()
	d.id = id
	d.display_name = String(id).capitalize()
	d.age = age
	d.home_place = home
	d.personality = Personality.new()
	d.family = family
	return d


func _family() -> Dictionary:
	var ernesto := NpcMind.from_definition(_def(&"ernesto", 74, &"casa_ernesto", {&"ines": &"moglie", &"michele": &"figlio"}))
	var ines := NpcMind.from_definition(_def(&"ines", 33, &"casa_ernesto", {&"ernesto": &"marito", &"michele": &"figlio"}))
	var michele := NpcMind.from_definition(_def(&"michele", 11, &"casa_ernesto", {&"ernesto": &"padre", &"ines": &"madre"}))
	var homes := {}
	for m: NpcMind in [ernesto, ines, michele]:
		Household.join(m, homes)
	return {"ernesto": ernesto, "ines": ines, "michele": michele, "homes": homes}


# --- case con più abitanti ----------------------------------------------------------------

func test_family_shares_one_household() -> void:
	var f := _family()
	var homes: Dictionary = f["homes"]
	assert_eq(homes.size(), 1, "una casa sola")
	var h: Household = homes[&"casa_ernesto"]
	assert_eq(h.members, [&"ernesto", &"ines", &"michele"] as Array[StringName])
	assert_true((f["ines"] as NpcMind).household == h and (f["michele"] as NpcMind).household == h, "stessa dispensa")
	h.take_portion()
	assert_eq((f["ernesto"] as NpcMind).household.pantry, h.pantry, "la dispensa è comune")
	assert_true(Household.same_home(&"michele", &"ernesto", homes))
	assert_false(Household.same_home(&"michele", &"rosa", homes))
	assert_eq(Household.of(&"ines", homes), h)
	h.door_locked = true
	assert_true(h.can_open(&"ines") and h.can_open(&"michele"), "chi ci abita ha la chiave")
	assert_false(h.can_open(&"rosa"))


func test_lights_and_door_follow_everyone_at_home() -> void:
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassapanca")
	h.add_member(&"gigi")
	h.update_family(22.0, {&"rosa": true, &"gigi": true}, {&"rosa": true, &"gigi": false})
	assert_true(h.lights_on, "Gigi è ancora sveglio: la luce resta accesa")
	h.update_family(14.0, {&"rosa": false, &"gigi": true}, {&"rosa": false, &"gigi": true})
	assert_true(h.door_locked, "di giorno: chiusa solo perché chi è in casa dorme")
	h.update_family(14.0, {&"rosa": false, &"gigi": false}, {})
	assert_false(h.door_locked, "di giorno, fuori tutti: aperta come sempre")
	h.update_family(23.0, {&"rosa": true, &"gigi": true}, {&"rosa": true, &"gigi": true})
	assert_false(h.lights_on, "dormono tutti: buio")


func test_housemates_count_as_home() -> void:
	var f := _family()
	var ctx := WorldContext.new()
	ctx.households = f["homes"]
	ctx.places[&"letto_ernesto"] = PlaceInfo.create(&"letto_ernesto", Vector3.ZERO, [] as Array[StringName], 0.0, 24.0, &"ernesto")
	ctx.places[&"piazza"] = PlaceInfo.create(&"piazza", Vector3(30, 0, 0))
	assert_true(ctx.lives_at(&"ines", ctx.places[&"letto_ernesto"]), "il letto di casa è anche suo")
	assert_false(ctx.lives_at(&"rosa", ctx.places[&"letto_ernesto"]))
	ctx.locked_places[&"letto_ernesto"] = &"ernesto"
	assert_false(ctx.is_shut_out(&"michele", &"letto_ernesto"), "il figlio entra in casa sua")
	assert_true(ctx.is_shut_out(&"rosa", &"letto_ernesto"))
	ctx.npc_places[&"ernesto"] = &"piazza"
	ctx.npc_places[&"ines"] = &"letto_ernesto"
	assert_true(ctx.owner_at_home(&"ernesto"), "Ernesto è fuori, ma Ines è in casa: si può bussare")
	assert_eq(MindPlanning._homes(ctx)[&"michele"], &"casa_ernesto")


# --- famiglia e legami ----------------------------------------------------------------------

func test_spouses_start_as_a_couple_and_kids_are_family() -> void:
	var f := _family()
	var ernesto: NpcMind = f["ernesto"]
	var michele: NpcMind = f["michele"]
	assert_eq(Bonds.kind(ernesto, &"ines"), Bonds.Kind.COUPLE)
	assert_eq(Bonds.partner_of(f["ines"]), &"ernesto")
	assert_eq(Bonds.kind(ernesto, &"michele"), Bonds.Kind.FAMILY)
	assert_eq(Bonds.kind(michele, &"ines"), Bonds.Kind.FAMILY)
	assert_true(Bonds.lines(ernesto, {&"michele": "Michele"}).has("Michele (figlio)"))


func test_no_spark_with_children_or_within_family() -> void:
	var f := _family()
	var rng := seeded_rng()
	var maestra := NpcMind.from_definition(_def(&"chiara", 33, &"casa_maestra"))
	assert_eq(Bonds.chemistry(maestra, &"michele", 11, rng), 0.0, "un bambino non piace a nessuno in quel senso")
	assert_eq(Bonds.chemistry(f["michele"], &"chiara", 33, rng), 0.0, "e un bambino non si innamora")
	assert_eq(Bonds.chemistry(f["ines"], &"michele", 11, rng), 0.0)
	for i in 20:
		Bonds.after_chat(maestra, f["michele"], rng)
	assert_eq(Bonds.attraction(maestra, &"michele"), 0.0)


# --- bambini ------------------------------------------------------------------------------------

func test_child_body_is_smaller() -> void:
	assert_true(Childhood.is_child_age(9) and Childhood.is_child_age(13))
	assert_false(Childhood.is_child_age(14) or Childhood.is_child_age(0), "0 = età non scritta")
	assert_eq(Childhood.body_scale(40), 1.0)
	assert_true(Childhood.body_scale(9) < Childhood.body_scale(11) and Childhood.body_scale(11) < 1.0)
	assert_true(Childhood.body_scale(9) >= Childhood.SCALE_YOUNG)


func test_hit_child_always_runs_away() -> void:
	var f := _family()
	var michele: NpcMind = f["michele"]
	michele.personality.impulsivity = 100.0
	assert_eq(Childhood.on_hit(michele, AgentState.PLAYER_ID), Hostility.Level.FLEEING)
	assert_true(michele.affection_for(AgentState.PLAYER_ID) < -40.0)
	assert_eq(Childhood.parents_of(michele), [&"ernesto", &"ines"] as Array[StringName])


func test_witnesses_take_it_badly() -> void:
	var f := _family()
	var ines: NpcMind = f["ines"]
	ines.personality.impulsivity = 0.0
	assert_eq(Childhood.on_witness(ines, AgentState.PLAYER_ID, &"michele", false), Hostility.Level.ATTACKING, "una madre lo affronta sempre")
	var other := NpcMind.from_definition(_def(&"nino", 9, &"negozio"))
	assert_eq(Childhood.on_witness(other, AgentState.PLAYER_ID, &"michele", false), Hostility.Level.FLEEING, "un altro bambino scappa")
	var stranger := NpcMind.from_definition(_def(&"pina", 44, &"negozio"))
	Childhood.on_witness(stranger, AgentState.PLAYER_ID, &"michele", false)
	var adult := NpcMind.from_definition(_def(&"gigi", 63, &"casa_rosa"))
	Assault.on_witness(adult, AgentState.PLAYER_ID, &"rosa", false)
	assert_true(stranger.affection_for(AgentState.PLAYER_ID) < adult.affection_for(AgentState.PLAYER_ID), "peggio che per un grande")
	assert_true(Childhood.HIT_WEIGHT < Assault.HIT_WEIGHT)


func test_child_runs_to_the_nearest_parent() -> void:
	var near := Childhood.flee_target(Vector3.ZERO, {&"ernesto": Vector3(30, 0, 0), &"ines": Vector3(0, 0, 10)})
	assert_eq(near, Vector3(0, 0, 10))
	assert_eq(Childhood.flee_target(Vector3.ZERO, {&"ernesto": Vector3(500, 0, 0)}), Vector3.INF, "troppo lontano: scappa e basta")
	assert_eq(Childhood.mine(&"moglie"), "mia moglie")


func test_flirting_with_a_child_goes_nowhere() -> void:
	var ctx := WorldContext.new()
	var rng := seeded_rng()
	ctx.rng = rng
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(AgentState.PLAYER_ID)
	ctx.places[&"piazzetta"] = PlaceInfo.new()
	ctx.player_place = &"piazzetta"
	var nino := NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
	nino.age = 9
	ctx.npc_places[nino.npc_id] = &"piazzetta"
	var s := DialogueSession.start(nino, ctx, [nino.phrase_book, BASE], MENU, rng, {})
	s.player_inventory = ctx.player.inventory
	s.reader = ModelReader.new(MODEL)
	s.say_text("sei bellissima", ctx, rng)
	assert_eq(s.last_situation, &"flirt_bambino")
	assert_true(s.over)
	assert_eq(Bonds.attraction(nino, AgentState.PLAYER_ID), 0.0)


# --- la bestia che segue sempre -------------------------------------------------------------

func _goat() -> AnimalBrain:
	var d := AnimalDefinition.new()
	d.follows_owner = true
	d.follow_distance = 2.5
	d.owner_id = &"toni"
	return AnimalBrain.create(d, Vector3(-47, 0, -22))


func test_follower_stays_close_and_catches_up() -> void:
	var b := _goat()
	var rng := seeded_rng()
	assert_eq(b.think(Vector3.ZERO, null, Vector3(5, 0, 0), 23.0, 0.0, 0.4, rng), AnimalBrain.Mode.FOLLOW, "anche di sera: segue lui, non l'orario")
	assert_eq(b.target, Vector3(5, 0, 0))
	assert_almost(b.speed(), b.definition.walk_speed * 2.0)
	b.think(Vector3.ZERO, null, Vector3(40, 0, 0), 12.0, 0.0, 0.4, rng)
	assert_almost(b.speed(), b.definition.run_speed, 0.001, "lontano: corre")
	for i in 30:
		var m := b.think(Vector3(1, 0, 0), null, Vector3.ZERO, 12.0, 0.0, 0.4, rng)
		assert_true(m in [AnimalBrain.Mode.IDLE, AnimalBrain.Mode.WANDER], "vicino: bruca lì intorno")
		if m == AnimalBrain.Mode.WANDER:
			assert_true(b.target.distance_to(Vector3.ZERO) <= 2.5)


func test_follower_waits_outside_and_sleeps_at_home() -> void:
	var b := _goat()
	var rng := seeded_rng()
	b.owner_wait = Vector3(10, 0, 0)
	assert_eq(b.think(Vector3.ZERO, null, Vector3(14, 0, 3), 12.0, 0.0, 0.4, rng), AnimalBrain.Mode.FOLLOW)
	assert_eq(b.target, Vector3(10, 0, 0), "il padrone è in una casa privata: lo aspetta sulla soglia")
	b.owner_wait = null
	b.owner_asleep = true
	assert_eq(b.think(Vector3.ZERO, null, Vector3(-46, 0, -22), 13.0, 0.0, 0.4, rng), AnimalBrain.Mode.FOLLOW, "prima torna a casa")
	assert_eq(b.target, Vector3(-47, 0, -22))
	assert_eq(b.think(Vector3(-47, 0, -21), null, Vector3(-46, 0, -22), 13.0, 0.0, 0.4, rng), AnimalBrain.Mode.SLEEP, "dorme quando dorme lui, davanti a casa")


func test_a_new_scene_does_not_reuse_the_old_house() -> void:
	var f := _family()
	var homes: Dictionary = f["homes"]
	var old: Household = homes[&"casa_ernesto"]
	old.pantry = 0
	# la scena rinasce (Ricomincia): le menti nuove non devono finire nella casa vecchia
	var ines := NpcMind.from_definition(_def(&"ines", 33, &"casa_ernesto"))
	var ernesto := NpcMind.from_definition(_def(&"ernesto", 74, &"casa_ernesto"))
	Household.join(ines, homes)
	Household.join(ernesto, homes)
	assert_true(ines.household != old and ines.household == ernesto.household)
	assert_eq(ines.household.members, [&"ines", &"ernesto"] as Array[StringName])
