extends TestCase
## Furti di roba con padrone (casa, contenitori, da terra): chi vede reagisce,
## altrimenti il padrone se ne accorge tornando a casa (sim/perception/home_theft.gd).

const ERNESTO: NpcDefinition = preload("res://data/npcs/ernesto.tres")
const ROSA: NpcDefinition = preload("res://data/npcs/rosa.tres")
const MELA: ItemDefinition = preload("res://data/items/mela.tres")
## Una cosa unica: il padrone si accorge sempre che manca (Ownership).
const FOTO: ItemDefinition = preload("res://data/items/foto_nonno.tres")
const P := AgentState.PLAYER_ID

var registry := ItemRegistry.new()


## Un oggetto di `owner` preso da `taker`: nasce nel contenitore e passa a lui.
func _taken(owner: StringName, taker: StringName, def: ItemDefinition = MELA) -> ItemInstance:
	var box := Inventory.create(&"comodino_%s" % owner, 50.0, 10)
	var hand := Inventory.create(taker, 50.0, 10)
	var item := registry.create(def, owner)
	assert_true(Inventory.transfer(item, null, box, owner, 0.0))
	assert_true(Inventory.transfer(item, box, hand, taker, 1.0))
	return item


func _npcs(ids: Array) -> Dictionary:
	var out := {}
	for id: Variant in ids:
		out[StringName(id)] = true
	return out


func test_only_owned_items_are_thefts() -> void:
	var npcs := _npcs(["ernesto", "rosa"])
	assert_eq(HomeTheft.victim_of(_taken(&"ernesto", P), P, npcs), &"ernesto", "roba di Ernesto")
	assert_eq(HomeTheft.victim_of(_taken(&"", P), P, npcs), &"", "roba di nessuno")
	assert_eq(HomeTheft.victim_of(_taken(&"ernesto", &"ernesto"), &"ernesto", npcs), &"", "roba sua")
	assert_eq(HomeTheft.victim_of(_taken(P, P), P, npcs), &"", "roba del giocatore")


func test_picking_it_up_again_is_not_a_new_theft() -> void:
	var item := _taken(&"ernesto", P)
	var hand := Inventory.create(P, 50.0, 10)
	hand.items.append(item)
	assert_true(Inventory.transfer(item, hand, null, P, 2.0), "la posa")
	assert_true(Inventory.transfer(item, null, hand, P, 3.0), "la riprende")
	assert_eq(HomeTheft.victim_of(item, P, _npcs(["ernesto"])), &"", "già rubata prima")


func test_owner_who_sees_gets_angrier_than_for_pickpocketing() -> void:
	var p := Personality.new()
	p.impulsivity = 40.0
	p.morality = 60.0
	p.trust = 40.0
	# La roba di casa fa arrabbiare di più: la prima volta resta un avvertimento
	# (c'è ancora modo di spiegarsi), ma a chi l'ha già fatto non la passa più.
	assert_true(Hostility.anger(p, 0.0, 0, HomeTheft.HOME_ANGER) > Hostility.anger(p, 0.0, 0))
	assert_eq(Hostility.reaction_to_theft(p, 0.0, 0, HomeTheft.HOME_ANGER), Hostility.Level.WARNING)
	assert_eq(Hostility.reaction_to_theft(p, 0.0, 1, HomeTheft.HOME_ANGER), Hostility.Level.HOSTILE)
	var ernesto := NpcMind.from_definition(ERNESTO)
	var level := HomeTheft.seen_by_owner(ernesto, P)
	assert_true(level != Hostility.Level.NONE)
	assert_true(ernesto.trust_for(P) < 0.0, "si fida meno")


func test_bystander_friend_of_victim_warns() -> void:
	var rosa := NpcMind.from_definition(ROSA)
	rosa.relationship_with(&"ernesto").affection = 60.0
	assert_eq(HomeTheft.seen_by_bystander(rosa, P, &"ernesto"), Hostility.Level.WARNING, "amica di Ernesto")
	var stranger := NpcMind.from_definition(ROSA)
	stranger.relationship_with(&"ernesto").affection = -20.0
	assert_eq(HomeTheft.seen_by_bystander(stranger, P, &"ernesto"), Hostility.Level.SUSPICIOUS, "non gli importa molto")
	assert_true(stranger.trust_for(P) < 0.0, "ma si fida meno di te")


func test_noticed_at_home_suspects_who_was_seen_inside() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	# Ti ha visto in casa sua alle 9; il furto alle 10.
	var aw := ernesto.awareness_of(P)
	aw.alert(1.0)
	aw.update(1.0, 0.0, 0.01, 9.0, &"ernesto", &"ernesto")
	var item := _taken(&"ernesto", P, FOTO)
	HomeTheft.record(ernesto, item, 10.0)
	assert_true(HomeTheft.newly_noticed(ernesto, 15.0, false, {}).is_empty(), "fuori casa non se ne accorge")
	var noticed := HomeTheft.newly_noticed(ernesto, 15.0, true, {})
	assert_eq(noticed.size(), 1, "tornato a casa sì")
	assert_eq(noticed[0]["suspect"], P, "sospetta di chi era in casa")
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.SUSPICIOUS)
	assert_true(ernesto.trust_for(P) <= HomeTheft.NOTICED_TRUST, "si fida meno")
	assert_true(ernesto.relationships[P].has_tag(&"suspected_thief"))
	assert_true(ernesto.household.is_cautious(), "da ora chiude la porta")


func test_suspects_the_least_trusted_visitor() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	for id: StringName in [P, &"rosa"]:
		var aw := ernesto.awareness_of(id)
		aw.alert(1.0)
		aw.update(1.0, 0.0, 0.01, 9.0, &"ernesto", &"ernesto")
	ernesto.relationship_with(&"rosa").trust = 50.0
	ernesto.relationship_with(P).trust = 10.0
	assert_eq(HomeTheft.suspect_for(ernesto, 10.0, 12.0), P)
	ernesto.relationship_with(P).trust = 80.0
	assert_eq(HomeTheft.suspect_for(ernesto, 10.0, 12.0), &"rosa", "di te si fida di più")
	assert_eq(HomeTheft.suspect_for(ernesto, 30.0, 32.0), &"", "visti troppo tempo prima")


func test_nobody_seen_means_no_suspect_but_still_cautious() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	HomeTheft.record(ernesto, _taken(&"ernesto", P, FOTO), 10.0)
	var noticed := HomeTheft.newly_noticed(ernesto, 12.0, true, {})
	assert_eq(noticed[0]["suspect"], &"")
	assert_eq(ernesto.hostility_toward(P), Hostility.Level.NONE)
	assert_true(ernesto.household.is_cautious())
	assert_true(HomeTheft.rumor_weight(P) < HomeTheft.rumor_weight(&""), "con un sospettato la voce gira di più")


func test_returned_before_noticed_is_forgotten() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	var item := _taken(&"ernesto", P)
	HomeTheft.record(ernesto, item, 10.0)
	assert_true(HomeTheft.newly_noticed(ernesto, 12.0, true, {item.uid: true}).is_empty(), "è tornato al suo posto")
	assert_true(ernesto.stolen_items.is_empty())
	assert_false(ernesto.household.is_cautious())


func test_pocket_rules_ignore_home_thefts() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	HomeTheft.record(ernesto, _taken(&"ernesto", P), 0.0)
	assert_true(TheftRules.newly_noticed(ernesto, 100.0).is_empty(), "li nota solo a casa")
	assert_eq(ernesto.stolen_items.size(), 1)


func test_caution_locks_the_door_and_fades() -> void:
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassapanca")
	h.update(12.0, true, false)
	assert_false(h.door_locked, "di giorno Rosa tiene aperto")
	h.become_cautious(HomeTheft.CAUTION_HOURS)
	h.update(12.0, true, false)
	assert_true(h.door_locked, "dopo il furto chiude")
	h.cool_down(HomeTheft.CAUTION_HOURS + 1.0)
	h.update(12.0, true, false)
	assert_false(h.door_locked, "dopo qualche giorno torna come prima")


func test_mind_tick_cools_caution() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	ernesto.household.become_cautious(2.0)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	for i in 6:
		ernesto.tick(0.5, ctx)
	assert_false(ernesto.household.is_cautious())
