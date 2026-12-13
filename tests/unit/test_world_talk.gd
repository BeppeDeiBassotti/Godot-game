extends TestCase
## Il mondo nelle battute (sim/dialogue/world_talk.gd) e le armi addosso al giocatore
## (sim/perception/armed_rules.gd): l'abitante apre con il fatto più importante, lo dice
## una volta al giorno, e davanti a un'arma reagisce secondo il fegato e la stima.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID

var mind: NpcMind
var ctx: WorldContext
var player: AgentState


func _init() -> void:
	mind = _mind("rosa")
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.places[&"casa_rosa"] = PlaceInfo.new()
	(ctx.places[&"casa_rosa"] as PlaceInfo).owner_id = &"rosa"
	ctx.npc_places[&"rosa"] = &"piazza"
	ctx.player_place = &"piazza"


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	return m


func _start(m: NpcMind = null) -> DialogueSession:
	var who := m if m != null else mind
	return DialogueSession.start(who, ctx, [who.phrase_book, BASE], MENU, ctx.rng, {&"ottavio": "Ottavio"})


func _hold(item_id: StringName, in_hand: bool = true) -> void:
	var item := ctx.items.create(ItemDefinition.find(item_id), ME)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	if in_hand:
		player.equip(item, AgentState.SLOT_MAIN)
	else:
		player.unequip(AgentState.SLOT_MAIN)
		player.unequip(AgentState.SLOT_OFF)


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float, hours_ago: float = 1.0) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.game_time = ctx.total_hours() - hours_ago
	mind.memory.add(m)
	return m


func _kinds(facts: Array[TalkFact]) -> Array[StringName]:
	var out: Array[StringName] = []
	for f in facts:
		out.append(f.situation)
	return out


# --- Fatti --------------------------------------------------------------------

func test_weather_is_said_once_a_day() -> void:
	var s := _start()
	var sky: String = WorldTalk.LINES[[&"mondo_sereno", &"mondo_velato", &"mondo_nebbia"][Weather.for_day(ctx.day)]]
	assert_true(s.npc_line.ends_with(sky), s.npc_line)
	mind.last_player_talk = -1.0
	var again := _start()
	assert_false(again.npc_line.ends_with(sky), again.npc_line)
	ctx.day += 1
	mind.last_player_talk = -1.0
	assert_true(_kinds(WorldTalk.collect(mind, ctx)).size() >= 1)


func test_village_event_beats_weather_and_player_learns_it() -> void:
	_fact(&"don_livio", &"rang_alone", &"campana", -30.0, 6.0)
	var facts := WorldTalk.collect(mind, ctx)
	assert_eq(facts[0].situation, &"mondo_evento")
	var know := PlayerKnowledge.new()
	var s := DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, ctx.rng, {}, null, know)
	assert_true(s.npc_line.contains("campana"), s.npc_line)
	assert_eq(know.rumors.memories.size(), 1)


func test_old_event_is_not_news() -> void:
	_fact(&"don_livio", &"rang_alone", &"campana", -30.0, 30.0)
	assert_false(_kinds(WorldTalk.collect(mind, ctx)).has(&"mondo_evento"))


func test_news_answer_uses_fresh_event() -> void:
	_fact(&"ottavio", &"goat_missing", &"ginevra", -40.0, 2.0)
	mind.told_player["meteo"] = ctx.day
	var s := _start()
	mind.told_player.erase("evento|" + mind.memory.memories[-1].key())
	var text := WorldTalk.news(s, ctx, ctx.rng)
	assert_true(text.contains("Ginevra"), text)
	assert_eq(WorldTalk.news(s, ctx, ctx.rng), "")


func test_commitment_soon_is_mentioned_with_hour() -> void:
	mind.agenda.add(&"carte", "Carte all'osteria", [&"carte"] as Array[StringName], ctx.total_hours() + 1.0, 2.0, 0.8)
	var facts := WorldTalk.collect(mind, ctx)
	assert_eq(facts[0].situation, &"mondo_impegno")
	assert_eq(facts[0].values["ora"], "11:00")
	assert_true(_start().npc_line.contains("carte all'osteria"))


func test_fresh_memory_about_player_comes_out() -> void:
	mind = _mind("giulia")
	ctx.npc_places[&"giulia"] = &"piazza"
	_fact(ME, &"insulted", &"giulia", -30.0)
	var facts := WorldTalk.collect(mind, ctx)
	assert_eq(facts[0].situation, &"mondo_ricordo_male")
	assert_true(_start().npc_line.contains("mi hai insultato"))  # Giulia dà del tu


func test_proud_one_keeps_the_hurt_to_himself() -> void:
	mind = _mind("ernesto")
	ctx.npc_places[&"ernesto"] = &"piazza"
	assert_true(CharacterTraits.hides_hurt(mind.personality))
	_fact(ME, &"insulted", &"ernesto", -30.0)
	assert_false(_kinds(WorldTalk.collect(mind, ctx)).has(&"mondo_ricordo_male"))


func test_reserved_one_does_not_chat_about_weather() -> void:
	mind = _mind("ernesto")
	ctx.npc_places[&"ernesto"] = &"piazza"
	var s := _start()
	for key: StringName in [&"mondo_sereno", &"mondo_velato", &"mondo_nebbia"]:
		assert_false(s.npc_line.ends_with(WorldTalk.LINES[key]), s.npc_line)


func test_night_outside_is_remarked() -> void:
	ctx.hour = 1.0
	assert_eq(WorldTalk.collect(mind, ctx)[0].situation, &"mondo_notte")


# --- Armi ---------------------------------------------------------------------

func test_threat_levels() -> void:
	assert_eq(ArmedRules.threat_of(ItemDefinition.find(&"pistola")), ArmedRules.Threat.GUN)
	assert_eq(ArmedRules.threat_of(ItemDefinition.find(&"coltello")), ArmedRules.Threat.BLADE)
	assert_eq(ArmedRules.threat_of(ItemDefinition.find(&"pala")), ArmedRules.Threat.TOOL)
	assert_eq(ArmedRules.threat_of(ItemDefinition.find(&"mela")), ArmedRules.Threat.NONE)
	_hold(&"pala")
	assert_eq(ArmedRules.sight(player, false, 10.0)["threat"], ArmedRules.Threat.TOOL)
	assert_eq(ArmedRules.sight(player, true, 10.0)["threat"], ArmedRules.Threat.BLADE, "in casa d'altri una pala è un'arma")
	assert_eq(ArmedRules.sight(player, false, 23.0)["threat"], ArmedRules.Threat.BLADE, "anche di notte")


func test_gun_in_hand_scares_the_meek_and_ends_the_talk() -> void:
	_hold(&"pistola")
	assert_eq(ArmedRules.stance(mind, ME, ArmedRules.Threat.GUN), ArmedRules.Stance.AFRAID)
	var s := _start()
	assert_true(s.over)
	assert_true(s.npc_line.contains("quella pistola"), s.npc_line)
	assert_eq(mind.reaction.felt, Reaction.Kind.ALARM)
	assert_true(s.suspicion() > 0.0)
	var facts := s.take_facts()
	assert_true(facts.any(func(m: Memory) -> bool: return m.verb == ArmedRules.VERB))
	# ogni volta che ci riprova lo rimanda via, ma il ricordo è uno al giorno
	var again := _start()
	assert_true(again.over)
	assert_false(again.take_facts().any(func(m: Memory) -> bool: return m.verb == ArmedRules.VERB))


func test_brave_one_says_it_coldly_and_keeps_talking() -> void:
	mind = _mind("ernesto")
	ctx.npc_places[&"ernesto"] = &"piazza"
	_hold(&"coltello")
	assert_eq(ArmedRules.stance(mind, ME, ArmedRules.Threat.BLADE), ArmedRules.Stance.WARY)
	var s := _start()
	assert_false(s.over)
	assert_true(s.npc_line.contains("quel coltello"), s.npc_line)
	assert_eq(mind.reaction.felt, Reaction.Kind.TRUST_DOWN)
	mind.last_player_talk = -1.0
	assert_false(_start().npc_line.contains("coltello"), "una volta al giorno")


func test_friend_forgives_the_knife_not_the_gun() -> void:
	mind.relationship_with(ME).adjust_lasting(60.0, 30.0)
	assert_eq(ArmedRules.stance(mind, ME, ArmedRules.Threat.BLADE), ArmedRules.Stance.CALM)
	assert_eq(ArmedRules.stance(mind, ME, ArmedRules.Threat.GUN), ArmedRules.Stance.WARY)


func test_weapon_at_home_means_out() -> void:
	ctx.npc_places[&"rosa"] = &"casa_rosa"
	ctx.player_place = &"casa_rosa"
	mind = _mind("ernesto")
	mind.npc_id = &"rosa"
	_hold(&"martello")
	var s := _start()
	assert_true(s.over)
	assert_true(s.npc_line.contains("casa mia"), s.npc_line)


func test_gun_in_the_inventory_is_not_seen() -> void:
	# Giulia sgridava per il fucile che stava solo nell'inventario (barra rapida): conta
	# solo quello che uno ha in mano.
	_hold(&"pistola", false)
	assert_true(ArmedRules.worn(player) == null)
	var seen := ArmedRules.sight(player, false, 10.0)
	assert_eq(seen["threat"], ArmedRules.Threat.NONE)
	var s := _start()
	assert_false(s.over)
	assert_false(s.npc_line.contains("pistola"), s.npc_line)
	assert_false(Ordinances.is_armed_in_sight(player))


func test_tool_by_day_is_just_a_remark_and_empty_hands_nothing() -> void:
	assert_eq(WorldTalk.armed_opening(_start(), ctx, ctx.rng), "")
	_hold(&"pala")
	mind.told_player.clear()
	var s := _start()
	assert_false(s.over)
	assert_true(_kinds(WorldTalk.collect(_mind("rosa"), ctx)).has(&"mondo_attrezzo"))


func test_tool_by_day_never_leaves_the_memory() -> void:
	_hold(&"pala")
	var s := _start()
	assert_false(s.take_facts().any(func(m: Memory) -> bool: return m.verb == ArmedRules.VERB))
	assert_eq(s.suspicion(), 0.0)
	mind.awareness_of(ME).detected = true
	assert_true(ArmedRules.notice(mind, ctx).is_empty())


# --- Visto da lontano ---------------------------------------------------------

func test_seen_armed_from_afar_once_every_few_hours() -> void:
	_hold(&"coltello")
	assert_true(ArmedRules.notice(mind, ctx).is_empty(), "non l'ha visto")
	mind.awareness_of(ME).detected = true
	var seen := ArmedRules.notice(mind, ctx)
	assert_eq(seen["situation"], &"mondo_arma_freddo")
	assert_true(seen["first"])
	assert_eq(mind.reaction.felt, Reaction.Kind.TRUST_DOWN)
	assert_true(mind.relationship_with(ME).suspicion > 0.0)
	assert_eq(mind.hostility_toward(ME), Hostility.Level.NONE, "per un coltello non scappa")
	assert_true(ArmedRules.notice(mind, ctx).is_empty(), "non lo ripete subito")
	ctx.hour += ArmedRules.NOTICE_EVERY_HOURS + 0.5
	var again := ArmedRules.notice(mind, ctx)
	assert_false(again.is_empty())
	assert_false(again["first"], "il ricordo è uno al giorno")


func test_meek_one_runs_from_a_drawn_gun() -> void:
	_hold(&"pistola")
	mind.awareness_of(ME).detected = true
	ArmedRules.notice(mind, ctx)
	assert_eq(mind.hostility_toward(ME), Hostility.Level.FLEEING)


func test_talking_first_silences_the_shout() -> void:
	mind = _mind("ernesto")
	ctx.npc_places[&"ernesto"] = &"piazza"
	_hold(&"coltello")
	_start()
	mind.awareness_of(ME).detected = true
	assert_true(ArmedRules.notice(mind, ctx).is_empty())


func test_hurt_player_is_noticed_by_who_does_not_hate_him() -> void:
	player.condition.health = 40.0
	assert_eq(WorldTalk.collect(mind, ctx)[0].situation, &"mondo_ferito")
	mind.relationship_with(ME).adjust_lasting(-60.0, 0.0)
	assert_false(_kinds(WorldTalk.collect(mind, ctx)).has(&"mondo_ferito"))


# --- Parole e salvataggio -----------------------------------------------------

func test_that_article() -> void:
	assert_eq(MemoryText.that("Pistola"), "quella pistola")
	assert_eq(MemoryText.that("Accetta"), "quell'accetta")
	assert_eq(MemoryText.that("Fucile da caccia"), "quel fucile da caccia")
	assert_eq(MemoryText.that("Zaino"), "quello zaino")
	assert_eq(MemoryText.that("Chiave inglese"), "quella chiave inglese")


func test_fact_round_trip() -> void:
	var f := TalkFact.make(&"impegno", 30.0, &"mondo_impegno", "impegno|carte", {"ora": "21:00"})
	var g := TalkFact.from_dict(f.to_dict())
	assert_eq(g.to_dict(), f.to_dict())
	assert_eq(g.describe(), "mondo_impegno 30")
