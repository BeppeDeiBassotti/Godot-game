extends TestCase
## Le ordinanze del sindaco (scheda 17, sim/law/ordinances.gd): valgono nell'abitato o
## ovunque, il patentino si fa dal sindaco in municipio per 30 € e conta il registro,
## chi viola un'ordinanza si prende la multa dall'appuntato (mai la cella, se paga), il
## coltello in tasca non conta, il registro si salva.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const P := AgentState.PLAYER_ID
const AGES := {&"rosa": 52, &"cuccurullo": 31}

var ctx: WorldContext
var player: AgentState


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(P)
	ctx.player = player
	ctx.ordinances = _book()


func _book() -> OrdinanceBook:
	var book := OrdinanceBook.new()
	for id: StringName in [Ordinances.PERMIT, Ordinances.NO_PEEING, Ordinances.NO_ARMS]:
		book.post(load("res://data/ordinanze/%s.tres" % id))
	return book


func _cop() -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/cuccurullo.tres"))
	m.voice = null
	return m


func _knows(mind: NpcMind, verb: StringName, at: float) -> void:
	var m := Memory.new()
	m.subject = P
	m.verb = verb
	m.emotional_weight = -4.0
	m.game_time = at
	mind.memory.add(m)


func test_the_three_ordinances_are_data() -> void:
	var book := _book()
	assert_eq(book.in_force(1).size(), 3)
	var fines := book.fines(1)
	assert_eq(fines[Ordinances.VERB_FORAGED], 40)
	assert_eq(fines[Ordinances.VERB_PEED], 20)
	assert_eq(fines[Ordinances.VERB_ARMED], 50)
	var permit: OrdinanceDefinition = book.posted[Ordinances.PERMIT]
	assert_true(permit.text.contains("30"), "il manifesto dice quanto costa il patentino")
	assert_eq(permit.area, Ordinances.AREA_ANYWHERE, "i funghi si cercano nel bosco: vale ovunque")


func test_an_ordinance_from_a_future_day_is_not_yet_in_force() -> void:
	var book := OrdinanceBook.new()
	var d := OrdinanceDefinition.new()
	d.id = &"festa"
	d.verb = &"qualcosa"
	d.fine = 5
	d.since_day = 10
	book.post(d)
	assert_false(book.is_in_force(&"festa", 9))
	assert_true(book.is_in_force(&"festa", 10))
	assert_true(book.fines(9).is_empty())


func test_the_village_is_around_the_fountain() -> void:
	assert_true(Ordinances.in_village(Vector3(10, 0, 10)), "in piazza")
	assert_true(Ordinances.in_village(Vector3(15, 0, 46)), "la fermata della corriera è in paese")
	assert_false(Ordinances.in_village(Vector3(-47, 0, -22)), "la baita del margaro è fuori")
	assert_false(Ordinances.in_village(Vector3(200, 0, 200)), "il bosco è fuori")


func test_peeing_breaks_the_rule_only_outdoors_in_the_village() -> void:
	var book := _book()
	assert_not_null(Ordinances.pee_breach(book, Vector3(5, 0, 5), false, 1), "per strada in paese")
	assert_true(null == Ordinances.pee_breach(book, Vector3(5, 0, 5), true, 1), "al chiuso non è la pubblica via")
	assert_true(null == Ordinances.pee_breach(book, Vector3(150, 0, 0), false, 1), "nel bosco nessuno dice niente")


func test_mushrooms_need_a_permit_anywhere() -> void:
	var book := _book()
	var porcino := ItemDefinition.find(&"porcino")
	var apple := ItemDefinition.find(&"mela")
	assert_true(Ordinances.is_mushroom(porcino))
	var far := Vector3(150, 0, 150)
	assert_not_null(Ordinances.forage_breach(book, P, porcino, far, 1, 10.0), "senza patentino, anche nel bosco")
	if apple != null:
		assert_true(null == Ordinances.forage_breach(book, P, apple, far, 1, 10.0), "una mela non è un fungo")
	book.grant_permit(P, 10.0, Ordinances.PERMIT_DAYS)
	assert_true(null == Ordinances.forage_breach(book, P, porcino, far, 1, 11.0), "col patentino si raccoglie")
	assert_not_null(Ordinances.forage_breach(book, P, porcino, far, 1, 10.0 + Ordinances.PERMIT_DAYS * 24.0 + 1.0), "scaduto dopo un anno")


func test_only_weapons_in_sight_count() -> void:
	var book := _book()
	var here := Vector3(3, 0, 3)
	var agent := AgentState.create(P)
	var knife := ctx.items.create(ItemDefinition.find(&"coltello"), P)
	Inventory.transfer(knife, null, agent.inventory, P, 0.0)
	assert_true(null == Ordinances.arms_breach(book, agent, here, 1), "il coltello in tasca o alla cintura non conta")
	agent.equip(knife, AgentState.SLOT_MAIN)
	assert_not_null(Ordinances.arms_breach(book, agent, here, 1), "il coltello in mano sì")
	assert_true(null == Ordinances.arms_breach(book, agent, Vector3(150, 0, 150), 1), "fuori dal paese no")


func test_the_appuntato_fines_ordinances_but_no_cell() -> void:
	var cop := _cop()
	_knows(cop, Ordinances.VERB_PEED, 10.0)
	var none := Justice.case_for(cop, P, -INF, AGES)
	assert_eq(none["sanction"], Justice.Sanction.NONE, "senza ordinanza in vigore è solo una stramberia")
	var c := Justice.case_for(cop, P, -INF, AGES, _book().fines(1))
	assert_eq(c["sanction"], Justice.Sanction.FINE)
	assert_eq(c["fine"], 20)
	_knows(cop, Ordinances.VERB_ARMED, 11.0)
	c = Justice.case_for(cop, P, -INF, AGES, _book().fines(1))
	assert_eq(c["fine"], 70, "pipì 20 + armi 50")
	assert_eq(c["worst"].verb, Ordinances.VERB_ARMED)
	assert_eq(Justice.next_culprit(cop, LawBook.new(), {P: true}, AGES, 12.0, _book().fines(1)), P)


func test_peeing_is_only_odd_for_the_village() -> void:
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	var m := Memory.new()
	m.subject = P
	m.verb = Ordinances.VERB_PEED
	m.emotional_weight = -6.0
	rosa.memory.add(m)
	assert_eq(Offense.grade(rosa, P), Offense.Grade.ODD)
	assert_false(Offense.shuns(rosa, P), "nessuno toglie la parola per una pipì")
	assert_eq(Offense.label(rosa, P), "uno che la fa per strada")
	assert_true(MemoryText.describe(m, {}).contains("pipì"))


func test_the_moral_mind_the_peeing_more() -> void:
	var giulia := NpcMind.from_definition(load("res://data/npcs/giulia.tres"))  # moralità 75
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))      # moralità 45
	assert_true(Ordinances.witness_weight(Ordinances.VERB_PEED, giulia) < Ordinances.witness_weight(Ordinances.VERB_PEED, rosa))


func _mayor_at(place: StringName) -> DialogueSession:
	var aldo := NpcMind.from_definition(load("res://data/npcs/aldo.tres"))
	aldo.voice = null
	ctx.player_place = place
	ctx.npc_places[&"aldo"] = place
	return DialogueSession.start(aldo, ctx, [aldo.phrase_book, BASE], MENU, ctx.rng, {})


func _permit_row(s: DialogueSession) -> DialogueOption:
	for o in s.options():
		if o.kind == DialogueOption.Kind.PERMIT:
			return o
	return null


func test_the_permit_is_made_only_at_the_town_hall() -> void:
	assert_true(null == _permit_row(_mayor_at(&"osteria")), "all'osteria il sindaco non fa patentini")
	assert_not_null(_permit_row(_mayor_at(Ordinances.MAYOR_PLACE)), "in municipio sì")


func test_buying_the_permit() -> void:
	player.money = 45
	var s := _mayor_at(Ordinances.MAYOR_PLACE)
	var mayor_money := s.mind.agent.money
	s.choose_option(_permit_row(s), ctx, ctx.rng)
	assert_eq(player.money, 15, "trenta euro")
	assert_eq(s.mind.agent.money, mayor_money + 30, "li incassa il sindaco")
	assert_true(ctx.ordinances.has_permit(P, ctx.total_hours()), "il nome è nel registro")
	if ItemDefinition.find(Ordinances.PERMIT_ITEM) != null:
		assert_eq(player.inventory.count(Ordinances.PERMIT_ITEM), 1, "e il pezzo di carta in tasca")
	var again := _mayor_at(Ordinances.MAYOR_PLACE)
	again.choose_option(_permit_row(again), ctx, ctx.rng)
	assert_eq(player.money, 15, "non si paga due volte")


func test_no_money_no_permit() -> void:
	player.money = 10
	var s := _mayor_at(Ordinances.MAYOR_PLACE)
	s.choose_option(_permit_row(s), ctx, ctx.rng)
	assert_eq(player.money, 10)
	assert_false(ctx.ordinances.has_permit(P, ctx.total_hours()))


func test_the_register_is_saved() -> void:
	var book := _book()
	book.grant_permit(P, 20.0, Ordinances.PERMIT_DAYS)
	var json: Variant = JSON.parse_string(JSON.stringify(book.to_dict()))
	var back := _book()
	back.load_dict(json)
	assert_true(back.has_permit(P, 30.0))
	assert_false(back.has_permit(&"rosa", 30.0))
	assert_true(back.describe(1, 30.0).contains("patentini"))
