extends TestCase
## Le scene scritte a mano accanto al mondo (scheda 19, P4): i valori presi dalla
## simulazione (SceneFacts) e le conseguenze eseguite dalle porte (SceneApply).

const ME := AgentState.PLAYER_ID

var ctx: WorldContext
var player: AgentState
var knowledge: PlayerKnowledge


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 4
	ctx.hour = 21.5
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	knowledge = PlayerKnowledge.new()
	knowledge.catalog = SecretCatalog.new()


func _mind() -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = &"abitante_a"
	m.agent = AgentState.create(&"abitante_a")
	m.satisfaction = 64.0
	return m


func _carry(agent: AgentState, item_id: StringName) -> ItemInstance:
	var item := ctx.items.create(ItemDefinition.find(item_id), agent.id)
	Inventory.transfer(item, null, agent.inventory, agent.id, 0.0)
	return item


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float) -> Memory:
	var m := Memory.new()
	m.id = StringName("%s_%s_%s" % [subject, verb, object])
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	return m


func test_facts_read_the_simulation() -> void:
	var mind := _mind()
	mind.relationship_with(ME).adjust(10.0, 30.0)
	mind.relationship_with(ME).add_suspicion(12.0)
	mind.relationship_with(&"abitante_b").adjust(40.0, 0.0)
	mind.memory.add(_fact(ME, &"stole_from", &"abitante_a", -20.0))
	_carry(player, &"mela")
	player.money = 17
	knowledge.learn(&"fatto_x", &"abitante_a", 3.0)
	knowledge.find_clue(&"indizio_y", 3.0)
	var book := SceneBook.new()
	book.flags.append(&"a_dubita")
	var v := SceneFacts.collect(mind, ctx, knowledge, player, &"piazzetta", book)
	assert_true(SceneGate.make(SceneGate.TRUST, 25.0).holds(v), "fiducia")
	assert_true(SceneGate.make(SceneGate.SUSPICION, 10.0).holds(v), "sospetto")
	assert_true(SceneGate.make(SceneGate.MOOD, 60.0, 70.0).holds(v), "umore")
	assert_true(SceneGate.make(SceneGate.HOUR, 20.0, 6.0).holds(v), "è sera")
	assert_true(SceneGate.make(SceneGate.DAY, 4.0).holds(v), "giorno")
	assert_true(SceneGate.make(SceneGate.MONEY, 15.0).holds(v), "soldi")
	assert_true(SceneGate.make(SceneGate.REMEMBERS, &"stole_from").holds(v), "ricorda il furto")
	assert_false(SceneGate.make(SceneGate.REMEMBERS, &"helped").holds(v))
	assert_true(SceneGate.make(SceneGate.ITEM, &"mela").holds(v), "oggetto addosso")
	assert_true(SceneGate.make(SceneGate.KNOWS, &"fatto_x").holds(v), "fatto saputo")
	assert_true(SceneGate.make(SceneGate.CLUE, &"indizio_y").holds(v), "indizio trovato")
	assert_true(SceneGate.make(SceneGate.FLAG, &"a_dubita").holds(v), "segno di un'altra scena")
	assert_true(SceneGate.make(SceneGate.PLACE, &"piazzetta").holds(v), "luogo")
	assert_true(SceneGate.make(SceneGate.BOND, &"abitante_b", 20.0).holds(v), "stima per un altro")
	assert_false(SceneGate.make(SceneGate.SECRET, &"segreto_di_a").holds(v), "di un segreto che non c'è non sa niente")


func test_facts_without_a_mind_are_empty() -> void:
	assert_true(SceneFacts.collect(null, ctx, knowledge, player).is_empty())


func test_apply_goes_through_the_doors() -> void:
	var mind := _mind()
	mind.agent.money = 30
	player.money = 5
	var mela := _carry(player, &"mela")
	var requests: Array[Dictionary] = [
		SceneEffect.make(SceneEffect.REGARD, 12.0).to_request(),
		SceneEffect.make(SceneEffect.TRUST, -6.0).to_request(),
		SceneEffect.make(SceneEffect.SUSPICION, 8.0).to_request(),
		SceneEffect.make(SceneEffect.MOOD, 10.0).to_request(),
		SceneEffect.make(SceneEffect.LEARN, &"fatto_x").to_request(),
		SceneEffect.make(SceneEffect.CLUE, &"indizio_y").to_request(),
		SceneEffect.make(SceneEffect.TAKE, &"mela").to_request(),
		SceneEffect.make(SceneEffect.PAY, 20.0).to_request(),
		SceneEffect.make(SceneEffect.FLAG, &"a_dubita").to_request(),
	]
	var left := SceneApply.apply(requests, mind, knowledge, player, ctx.items, 50.0, 3)
	assert_true(left.is_empty(), "tutto eseguito: %s" % [left])
	assert_eq(mind.affection_for(ME), 12.0)
	assert_eq(mind.trust_for(ME), -6.0)
	assert_eq(mind.relationship_with(ME).suspicion, 8.0)
	assert_eq(mind.agent.mood_bonus, 10.0)
	assert_true(knowledge.knows(&"fatto_x"))
	assert_true(knowledge.has_clue(&"indizio_y"))
	assert_true(mind.agent.inventory.has(mela), "la mela è passata all'abitante")
	assert_false(player.inventory.has(mela))
	assert_eq(player.money, 25)
	assert_eq(mind.agent.money, 10)


func test_given_item_is_born_if_missing() -> void:
	var mind := _mind()
	var left := SceneApply.apply([SceneEffect.make(SceneEffect.GIVE, &"mela").to_request()], mind, knowledge, player, ctx.items, 1.0, 1)
	assert_true(left.is_empty())
	assert_eq(player.inventory.count(&"mela"), 1)


func test_what_fails_or_needs_the_world_comes_back() -> void:
	var mind := _mind()
	player.money = 2
	var rumor := SceneEffect.make(SceneEffect.RUMOR, &"went_to", 5.0)
	rumor.subject = &"abitante_b"
	rumor.object = &"miniera"
	var requests: Array[Dictionary] = [
		SceneEffect.make(SceneEffect.PAY, -50.0).to_request(),
		SceneEffect.make(SceneEffect.TAKE, &"mela").to_request(),
		SceneEffect.make(SceneEffect.REMEMBER, &"lied_to", -18.0).to_request(),
		SceneEffect.make(SceneEffect.PACT, &"segreto_di_a").to_request(),
		rumor.to_request(),
	]
	var left := SceneApply.apply(requests, mind, knowledge, player, ctx.items, 1.0, 1)
	assert_eq(left.size(), 4)
	assert_true(left[0].get("failed", false), "i soldi non bastano")
	assert_true(left[1].get("failed", false), "la mela non ce l'ha")
	assert_eq(left[2]["kind"], SceneEffect.REMEMBER)
	assert_false(left[2].has("failed"), "il ricordo tocca al paese, non è fallito")
	assert_eq(left[3]["kind"], SceneEffect.PACT)
	assert_eq(player.money, 2, "un pagamento fallito non toglie niente")
	assert_eq(knowledge.rumors.about(&"abitante_b").size(), 1, "la voce raccontata è tra quelle sentite")


func test_book_describes_itself() -> void:
	var book := SceneBook.new()
	assert_eq(book.describe(), "nessuna vissuta")
	book.played[&"prova_conto"] = {"ending": &"pace", "day": 3, "path": [] as Array[StringName]}
	assert_true(book.describe().contains("prova_conto → pace"))
