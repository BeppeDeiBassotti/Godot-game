extends TestCase
## Più modi di guadagnare affetto (Warmth), argomenti preferiti (InterestTalk), regali
## (GiftTalk) e chi ha fretta che si scoccia (Hurry).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"gigi": "Gigi", &"chiara": "Chiara"}

var ctx: WorldContext
var rng: RandomNumberGenerator
var player: AgentState
var knowledge: PlayerKnowledge


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	ctx.places[&"piazzetta"] = PlaceInfo.create(&"piazzetta", Vector3.ZERO)
	ctx.player_place = &"piazzetta"
	knowledge = PlayerKnowledge.new()


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	for need_id: StringName in m.agent.needs:
		(m.agent.needs[need_id] as Need).value = 80.0
	m._now = ctx.total_hours()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.voice.book if m.voice != null else m.phrase_book, m.phrase_book, BASE], MENU, rng, NAMES, null, knowledge)


func _pick(s: DialogueSession, kind: DialogueOption.Kind, act: StringName = &"") -> DialogueOption:
	for o in s.options():
		if o.kind == kind and (act == &"" or o.act == act):
			return o
	return null


func _affection(m: NpcMind) -> float:
	return m.affection_for(ME)


# --- Gesti con attese separate -------------------------------------------------------

func test_greeting_does_not_eat_the_compliment() -> void:
	var m := _mind("rosa")
	Warmth.gain(m, &"saluto", 1.0, 10.0)
	var before := _affection(m)
	assert_true(Warmth.gain(m, &"tono_gentile", 3.0, 10.0) > 0.0, "il complimento subito dopo il saluto conta")
	assert_true(_affection(m) > before)
	assert_eq(Warmth.gain(m, &"tono_gentile", 3.0, 10.5), 0.0, "lo stesso gesto rifatto subito no")


func test_daily_cap_stops_farming() -> void:
	var m := _mind("rosa")
	var total := 0.0
	for i in 40:
		total += Warmth.gain(m, StringName("gesto_%d" % i), 3.0, 10.0)
	assert_true(total <= Warmth.DAILY_CAP * 1.5, "in un giorno non più del tetto (per il carattere): %s" % total)
	assert_true(Warmth.gain(m, &"altro", 3.0, 34.0) > 0.0, "il giorno dopo si ricomincia")


func test_gain_mostly_stays() -> void:
	var m := _mind("rosa")
	var start := _affection(m)
	Warmth.gain(m, &"saluto", 2.0, 10.0)
	m.relationship_with(ME).drift_to_baseline(48.0)
	assert_true(_affection(m) > start + 1.0, "dopo due giorni ne resta la gran parte")


func test_kindness_memory_grows_on_new_days() -> void:
	var m := _mind("rosa")
	var first := Warmth.kindness_weight(m, &"complimented", null, 10.0)
	var mem := Memory.new()
	mem.emotional_weight = first
	assert_almost(Warmth.kindness_weight(m, &"complimented", mem, 12.0), first, 0.001, "stesso giorno: non cresce")
	assert_true(Warmth.kindness_weight(m, &"complimented", mem, 36.0) > first, "giorno nuovo: cresce")


func test_good_conversation_leaves_a_nice_memory() -> void:
	var m := _mind("rosa")
	var s := _start(m)
	s.turns = TalkEnd.GOOD_CHAT_TURNS - 1
	TalkEnd.after_turn(s, ctx, rng)
	var facts := s.take_facts().filter(func(f: Memory) -> bool: return f.verb == &"chatted_nicely")
	assert_eq(facts.size(), 1, "due belle chiacchiere diventano un ricordo")


# --- Argomenti preferiti --------------------------------------------------------------

func test_favourite_topic_warms_and_goes_in_the_notebook() -> void:
	var m := _mind("gigi")
	assert_true(Interests.favourites(m).has(&"carte"), "a Gigi piacciono le carte")
	var s := _start(m)
	s.choose_option(_pick(s, DialogueOption.Kind.OPEN_CHAT), ctx, rng)
	s.choose_option(_pick(s, DialogueOption.Kind.OPEN_INTERESTS), ctx, rng)
	var before := m.regard_for(ME)
	var o := _pick(s, DialogueOption.Kind.INTEREST, &"carte")
	assert_not_null(o, "le carte sono tra i temi")
	s.choose_option(o, ctx, rng)
	for f in s.take_facts():
		m.memory.add(f)
	assert_true(m.regard_for(ME) > before + 3.0, "il suo tema lo scalda: %s -> %s" % [before, m.regard_for(ME)])
	assert_true(knowledge.knows(InterestTalk.fact(InterestTalk.LIKES_FACT, &"gigi", &"carte")), "lo sa il taccuino")
	assert_true(Notebook.title(InterestTalk.fact(InterestTalk.LIKES_FACT, &"gigi", &"carte"), NAMES).contains("carte"))
	assert_eq(_pick(s, DialogueOption.Kind.INTEREST, &"carte"), null, "una volta al giorno")


func test_hated_topic_sours_the_talk() -> void:
	var m := _mind("gigi")
	var s := _start(m)
	var before := _affection(m)
	var line := InterestTalk.talk(s, &"libri", ctx, rng)
	assert_true(line != "", "risponde")
	assert_true(_affection(m) < before, "i libri a Gigi non piacciono")
	assert_true(s.soured)


func test_personal_topics_need_confidence() -> void:
	var m := _mind("gigi")
	m.relationship_with(ME).trust = -50.0
	var s := _start(m)
	assert_false(InterestTalk.topics(s).has(&"vecchi_tempi"), "dei vecchi tempi si parla solo in confidenza")
	assert_true(InterestTalk.topics(s).has(&"carte"))


# --- Regali -----------------------------------------------------------------------

func test_gift_of_the_favourite_game_warms_a_lot() -> void:
	var m := _mind("chiara")
	knowledge.meet(&"chiara", 0.0)
	var item := ctx.items.create(ItemDefinition.find(&"dama"), ME)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	var s := _start(m)
	assert_not_null(_pick(s, DialogueOption.Kind.OPEN_GIFT), "c'è Regala…")
	var before := _affection(m)
	var line := GiftTalk.give(s, item, ctx, rng)
	assert_true(m.agent.inventory.items.has(item), "la dama adesso ce l'ha lei")
	assert_true(_affection(m) > before + 5.0, "il suo gioco preferito la scalda molto: %s" % line)


func test_no_gifts_from_someone_he_holds_a_grudge_against() -> void:
	var m := _mind("chiara")
	knowledge.meet(&"chiara", 0.0)
	var item := ctx.items.create(ItemDefinition.find(&"mela"), ME)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	m.relationship_with(ME).affection = -60.0
	var s := _start(m)
	assert_false(GiftTalk.willing(s), "da chi non sopporta non accetta regali")


# --- Fretta -----------------------------------------------------------------------

func test_hurried_npc_gets_fed_up_when_held_again() -> void:
	var m := _mind("chiara")
	m.agenda.add(&"scuola", "La scuola", [&"insegnare"] as Array[StringName], ctx.total_hours() - 0.1, 3.0, 0.95)
	assert_false(TalkEnd.pressing(m, ctx.total_hours()).is_empty(), "la scuola preme")
	var limits: Array[int] = []
	for attempt in 5:
		var s := _start(m)
		var said := 0
		while not s.over and said < 10:
			s.npc_line = "…"
			TalkEnd.after_turn(s, ctx, rng)
			said += 1
		limits.append(said if s.turns > 0 else 0)
		if s.turns == 0 or Hurry.times(m, ctx.total_hours()) == 0:
			break
	assert_true(limits.size() >= 2 and limits[1] < limits[0], "la seconda volta concede meno battute: %s" % [limits])
	var last := _start(m)
	assert_true(last.over, "alla fine ti manda via subito: %s" % last.npc_line)
