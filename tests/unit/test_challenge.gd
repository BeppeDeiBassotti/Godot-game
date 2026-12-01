extends TestCase
## La sfida (sim/dialogue/challenge.gd e challenge_talk.gd): chi vede addosso a qualcuno
## una cosa d'altri gliene chiede conto, e la prende secondo il carattere e quello che sa.
## Vale per il giocatore nel dialogo e tra abitanti.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var player: AgentState
var rng: RandomNumberGenerator


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.player_place = &"piazza"


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazza"
	return m


## Mette in mano a `agent` un oggetto di `owner`, preso (non ricevuto dal padrone).
func _give(agent: AgentState, item_id: StringName, owner: StringName, in_hand: bool = true) -> ItemInstance:
	var item := ctx.items.create(ItemDefinition.find(item_id), owner)
	Inventory.transfer(item, null, agent.inventory, agent.id, 0.0)
	if in_hand:
		agent.equip(item, AgentState.SLOT_MAIN)
	return item


func _start(m: NpcMind) -> DialogueSession:
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES)
	s.player_inventory = player.inventory
	return s


func _pick(s: DialogueSession, move: Challenge.Move) -> bool:
	for o in s.options():
		if o.kind == DialogueOption.Kind.CHALLENGE and o.move == move:
			s.choose_option(o, ctx, rng)
			return true
	return false


func _verbs(s: DialogueSession) -> Array[StringName]:
	var out: Array[StringName] = []
	for m in s.pending_facts:
		out.append(m.verb)
	return out


# --- Cosa si vede e chi chiede ---------------------------------------------------

func test_own_and_ownerless_items_are_not_foreign() -> void:
	_give(player, &"foto_nonno", ME)
	assert_true(Challenge.spotted(player) == null, "la roba tua non è d'altri")
	player.unequip(AgentState.SLOT_MAIN)
	_give(player, &"mela", &"")
	assert_true(Challenge.spotted(player) == null, "la roba di nessuno non è d'altri")


func test_item_handed_over_by_its_owner_is_legit() -> void:
	var ernesto := _mind("ernesto")
	var item := ctx.items.create(ItemDefinition.find(&"foto_nonno"), &"ernesto")
	Inventory.transfer(item, null, ernesto.agent.inventory, &"ernesto", 0.0)
	Inventory.transfer(item, ernesto.agent.inventory, player.inventory, &"ernesto", 1.0)
	player.equip(item, AgentState.SLOT_MAIN)
	assert_false(Challenge.is_foreign(item, ME), "gliel'ha dato il padrone")
	assert_true(Challenge.spotted(player) == null)


func test_backpack_is_not_seen_and_belt_only_up_close() -> void:
	var item := _give(player, &"foto_nonno", &"ernesto", false)
	assert_true(Challenge.spotted(player) == null, "da lontano si vede solo quello che è in mano")
	assert_true(Challenge.spotted(player, true) == item, "da vicino anche la cintura")
	player.hotbar.clear(player.hotbar.index_of(item))
	assert_true(Challenge.spotted(player, true) == null, "nello zaino non si vede")


func test_owner_always_asks_and_only_once_a_day() -> void:
	var ernesto := _mind("ernesto")
	var item := _give(player, &"foto_nonno", &"ernesto")
	assert_true(Challenge.wants_to_ask(ernesto, ME, item, ctx.day))
	Challenge.ask(ernesto, item, ctx.day)
	assert_false(Challenge.wants_to_ask(ernesto, ME, item, ctx.day), "oggi l'ha già chiesto")
	assert_true(Challenge.wants_to_ask(ernesto, ME, item, ctx.day + 1))


func test_nosy_bystander_asks_and_quiet_one_does_not() -> void:
	var item := _give(player, &"foto_nonno", &"ernesto")
	assert_true(Challenge.wants_to_ask(_mind("giulia"), ME, item, ctx.day), "Giulia è curiosa")
	assert_false(Challenge.wants_to_ask(_mind("ottavio"), ME, item, ctx.day), "Ottavio si fa i fatti suoi")


func test_anonymous_goods_are_claimed_only_by_who_knows_of_the_theft() -> void:
	var item := _give(player, &"mela", &"ernesto")
	var giulia := _mind("giulia")
	assert_false(Challenge.wants_to_ask(giulia, ME, item, ctx.day), "una mela è una mela")
	assert_false(Challenge.wants_to_ask(_mind("ernesto"), ME, item, ctx.day), "anche per il padrone")
	var m := Memory.new()
	m.subject = ME
	m.verb = &"stole_from"
	m.object = &"ernesto"
	m.emotional_weight = -60.0
	giulia.memory.add(m)
	assert_true(Challenge.wants_to_ask(giulia, ME, item, ctx.day), "ma se sa del furto, fa due più due")


# --- Nel dialogo con il giocatore ------------------------------------------------

func test_owner_opens_with_the_question_and_offers_only_moves() -> void:
	var ernesto := _mind("ernesto")
	_give(player, &"foto_nonno", &"ernesto")
	var s := _start(ernesto)
	assert_false(s.challenge.is_empty())
	assert_true(s.npc_line.contains("roba mia"), s.npc_line)
	for o in s.options():
		assert_eq(o.kind, DialogueOption.Kind.CHALLENGE)
		assert_true(o.move != Challenge.Move.GIVEN, "al padrone non si dice che te l'ha dato lui")
	assert_true(s.options().size() >= 3)


func test_giving_it_back_moves_the_item_and_ends_it() -> void:
	var ernesto := _mind("ernesto")
	var item := _give(player, &"foto_nonno", &"ernesto")
	var s := _start(ernesto)
	assert_true(_pick(s, Challenge.Move.RETURN))
	assert_true(ernesto.agent.inventory.items.has(item), "la foto torna a Ernesto")
	assert_false(player.inventory.items.has(item))
	assert_true(s.challenge.is_empty())
	assert_false(s.over)
	assert_true(_verbs(s).has(Challenge.VERB_BACK))
	assert_true(s.options().size() > 0 and s.options()[0].kind != DialogueOption.Kind.CHALLENGE, "poi si parla d'altro")


func test_owner_insists_then_threatens_on_refusal() -> void:
	var ernesto := _mind("ernesto")
	_give(player, &"foto_nonno", &"ernesto")
	var s := _start(ernesto)
	_pick(s, Challenge.Move.REFUSE)
	assert_false(s.challenge.is_empty(), "al primo no insiste")
	assert_false(s.over)
	_pick(s, Challenge.Move.REFUSE)
	assert_true(s.over, "al secondo chiude")
	assert_eq(ernesto.hostility_toward(ME), Hostility.Level.WARNING)
	assert_true(_verbs(s).has(Challenge.VERB))


func test_meek_owner_lets_go() -> void:
	var livio := _mind("don_livio")
	_give(player, &"diario_parroco", &"don_livio")
	var s := _start(livio)
	_pick(s, Challenge.Move.REFUSE)
	assert_true(s.challenge.is_empty(), "il remissivo lascia perdere")
	assert_false(s.over)
	assert_eq(livio.hostility_toward(ME), Hostility.Level.NONE)


func test_owner_never_believes_it_is_yours() -> void:
	var ernesto := _mind("ernesto")
	var item := _give(player, &"foto_nonno", &"ernesto")
	assert_eq(Challenge.credibility(ernesto, ME, item, Challenge.Move.MINE), 0.0)


func test_failed_excuse_costs_regard_and_trust() -> void:
	var ernesto := _mind("ernesto")
	_give(player, &"foto_nonno", &"ernesto")
	var before_regard := ernesto.regard_for(ME)
	var before_trust := ernesto.trust_for(ME)
	var s := _start(ernesto)
	_pick(s, Challenge.Move.MINE)
	assert_true(ernesto.regard_for(ME) < before_regard, "una scusa che non regge costa stima")
	assert_true(ernesto.trust_for(ME) < before_trust)
	assert_true(ernesto.relationships[ME].suspicion > 0.0)


func test_believed_story_ends_quietly_with_a_bystander() -> void:
	var giulia := _mind("giulia")
	giulia.relationship_with(ME).adjust_lasting(0.0, 100.0)
	_give(player, &"foto_nonno", &"ernesto")
	var believed := 0
	for i in 20:
		giulia.challenged.clear()
		var s := _start(giulia)
		assert_true(s.npc_line.contains("Ernesto"), s.npc_line)
		_pick(s, Challenge.Move.FOUND)
		if s.challenge.is_empty() and _verbs(s).find(Challenge.VERB) < 0:
			believed += 1
	assert_true(believed >= 10, "a chi si fida molto di solito basta: %d su 20" % believed)


func test_witness_of_the_theft_believes_nothing() -> void:
	var giulia := _mind("giulia")
	var item := _give(player, &"foto_nonno", &"ernesto")
	var m := Memory.new()
	m.subject = ME
	m.verb = &"stole_from"
	m.object = &"ernesto"
	giulia.memory.add(m)
	for move: int in [Challenge.Move.FOUND, Challenge.Move.GIVEN, Challenge.Move.MINE]:
		assert_eq(Challenge.credibility(giulia, ME, item, move as Challenge.Move), 0.0)


func test_bystander_refused_twice_will_tell_the_owner() -> void:
	var giulia := _mind("giulia")
	_give(player, &"foto_nonno", &"ernesto")
	var s := _start(giulia)
	_pick(s, Challenge.Move.REFUSE)
	_pick(s, Challenge.Move.REFUSE)
	assert_true(s.challenge.is_empty())
	assert_false(s.over, "non è roba sua: non ti caccia")
	assert_true(_verbs(s).has(Challenge.VERB), "ma se lo ricorda, e la voce gira")
	var fact: Memory = s.pending_facts[-1]
	assert_eq(fact.object, &"ernesto")


func test_sees_it_from_afar_and_walks_up() -> void:
	var ernesto := _mind("ernesto")
	_give(player, &"foto_nonno", &"ernesto")
	assert_false(ChallengeTalk.wants_to_approach(ernesto, ctx, &"piazza"), "non l'ha ancora visto")
	ernesto.awareness_of(ME).detected = true
	assert_true(ChallengeTalk.wants_to_approach(ernesto, ctx, &"piazza"))
	assert_false(ChallengeTalk.wants_to_approach(ernesto, ctx, &"osteria"), "non sono nello stesso luogo")


# --- Tra abitanti ---------------------------------------------------------------

func test_between_villagers_the_upright_one_gives_it_back() -> void:
	var ernesto := _mind("ernesto")
	var livio := _mind("don_livio")
	var item := _give(livio.agent, &"foto_nonno", &"ernesto")
	var res := Challenge.between(ernesto, livio, ctx.total_hours(), ctx.day, rng, NAMES)
	assert_false(res.is_empty())
	assert_eq(res["outcome"], Challenge.Outcome.TAKEN_BACK)
	assert_true(ernesto.agent.inventory.items.has(item))
	assert_eq(res["lines"][0]["who"], &"ernesto")
	assert_eq(res["lines"][1]["who"], &"don_livio")
	assert_eq(res["lines"][0]["values"][Challenge.LISTENER], &"don_livio", "ogni battuta dice chi la ascolta")
	assert_eq(res["lines"][1]["values"][Challenge.LISTENER], &"ernesto")
	for line: Dictionary in res["lines"]:
		assert_true(Challenge.LINES.has(line["situation"]), String(line["situation"]))


func test_between_villagers_the_hothead_refuses_and_it_ends_badly() -> void:
	var ernesto := _mind("ernesto")
	var giulia := _mind("giulia")
	giulia.personality.morality = 30.0
	_give(giulia.agent, &"foto_nonno", &"ernesto")
	var res := Challenge.between(ernesto, giulia, ctx.total_hours(), ctx.day, rng, NAMES)
	assert_eq(res["outcome"], Challenge.Outcome.THREATENS)
	assert_eq(ernesto.hostility_toward(&"giulia"), Hostility.Level.WARNING)
	assert_eq(res["facts"][-1]["verb"], Challenge.VERB)
	assert_true(Challenge.between(ernesto, giulia, ctx.total_hours(), ctx.day, rng, NAMES).is_empty(), "una volta al giorno")


func test_nothing_to_ask_between_villagers_with_their_own_things() -> void:
	var ernesto := _mind("ernesto")
	var rosa := _mind("rosa")
	_give(rosa.agent, &"foto_nonno", &"rosa")
	assert_true(Challenge.between(ernesto, rosa, ctx.total_hours(), ctx.day, rng, NAMES).is_empty())


func test_memory_text_and_judgement_know_the_new_verbs() -> void:
	assert_true(MemoryText.VERBS.has(Challenge.VERB) and MemoryText.VERBS.has(Challenge.VERB_BACK))
	assert_true(MindMemory.JUDGED.has(Challenge.VERB) and MindMemory.JUDGED.has(Challenge.VERB_BACK))
