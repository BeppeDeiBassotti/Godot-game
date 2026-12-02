extends TestCase
## Le sostanze (scheda 16): sim/substances/ (SubstanceRules, SubstanceSight, SubstanceTalk).
## Grappa che rovescia la visuale, cocaina ×2, canapa ×0,5 e fame, metanfetamina ×3 che
## toglie salute e storpia le parole; gli abitanti che se ne accorgono secondo la moralità.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID

var ctx: WorldContext
var player: AgentState


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.npc_places[&"rosa"] = &"piazza"
	ctx.npc_places[&"giulia"] = &"piazza"
	ctx.player_place = &"piazza"


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	return m


func _now() -> float:
	return ctx.total_hours()


func test_every_substance_is_an_item() -> void:
	for id: StringName in SubstanceRules.BY_ITEM:
		var def := ItemDefinition.find(id)
		assert_not_null(def, "manca l'oggetto %s" % id)
		if def != null and id != &"vino":
			assert_true(def.has_tag(&"sostanza"), "%s deve avere la categoria sostanza" % id)
			assert_true((load(PriceList.PATH) as PriceList).by_item.has(id), "%s senza prezzo" % id)
	assert_not_null(ItemDefinition.find(&"pipa"))


func test_sober_goes_normal_speed() -> void:
	assert_almost(SubstanceRules.speed_factor(player.condition, _now()), 1.0)
	assert_false(SubstanceRules.inverts_look(player.condition, _now()))
	assert_eq(SubstanceRules.signs(player.condition, _now()), SubstanceRules.Sign.NONE)


func test_grappa_turns_the_view_upside_down_at_the_second() -> void:
	SubstanceRules.take(player.condition, &"grappa", _now())
	assert_eq(SubstanceRules.doses_of(player.condition, SubstanceRules.ALCOHOL, _now()), 2)
	assert_false(SubstanceRules.inverts_look(player.condition, _now()), "una grappa sola non basta")
	assert_eq(SubstanceRules.signs(player.condition, _now()), SubstanceRules.Sign.TIPSY)
	SubstanceRules.take(player.condition, &"grappa", _now() + 0.2)
	assert_true(SubstanceRules.inverts_look(player.condition, _now() + 0.3))
	assert_eq(SubstanceRules.signs(player.condition, _now() + 0.3), SubstanceRules.Sign.DRUNK)
	assert_false(SubstanceRules.inverts_look(player.condition, _now() + 3.0), "dopo qualche ora passa")


func test_wine_counts_as_alcohol_too() -> void:
	for i in 3:
		SubstanceRules.take(player.condition, &"vino", _now())
	assert_true(SubstanceRules.inverts_look(player.condition, _now() + 0.1))


func test_speeds() -> void:
	var c := AgentCondition.new()
	SubstanceRules.take(c, &"cocaina", 0.0)
	assert_almost(SubstanceRules.speed_factor(c, 0.5), 2.0)
	var w := AgentCondition.new()
	SubstanceRules.take(w, &"canna", 0.0)
	assert_almost(SubstanceRules.speed_factor(w, 0.5), 0.5)
	var m := AgentCondition.new()
	SubstanceRules.take(m, &"metanfetamina", 0.0)
	assert_almost(SubstanceRules.speed_factor(m, 0.5), 3.0)
	SubstanceRules.take(m, &"cocaina", 0.0)
	assert_almost(SubstanceRules.speed_factor(m, 0.5), SubstanceRules.MAX_SPEED, 0.001, "mescolando non si vola")
	assert_almost(SubstanceRules.speed_factor(m, 10.0), 1.0, 0.001, "finito l'effetto si torna normali")


func test_meth_hurts_and_garbles() -> void:
	var c := AgentCondition.new()
	c.update(0.0)
	SubstanceRules.take(c, &"metanfetamina", 0.0)
	assert_true(SubstanceRules.garbles_talk(c, 1.0))
	assert_eq(SubstanceRules.signs(c, 1.0), SubstanceRules.Sign.WASTED)
	c.update(2.9)
	assert_almost(c.health, 71.0, 0.5, "la dose toglie 30 di salute in tre ore")
	assert_false(SubstanceRules.garbles_talk(c, 3.5))


func test_too_much_meth_kills_and_says_so() -> void:
	var c := AgentCondition.new()
	c.update(0.0)
	for i in 4:
		SubstanceRules.take(c, &"metanfetamina", 0.0)
	c.update(3.0)
	assert_true(c.is_dead())
	assert_eq(c.cause_of_death, &"metanfetamina")


func test_pipe_tobacco_needs_the_pipe() -> void:
	assert_true(SubstanceRules.can_take(&"sigaretta", player.inventory))
	assert_false(SubstanceRules.can_take(&"trinciato", player.inventory))
	assert_ne_text(SubstanceRules.missing_tool(&"cime_canapa", player.inventory), "")
	var pipe := ctx.items.create(ItemDefinition.find(&"pipa"), ME)
	Inventory.transfer(pipe, null, player.inventory, ME, 0.0)
	assert_true(SubstanceRules.can_take(&"trinciato", player.inventory))
	assert_eq(SubstanceRules.missing_tool(&"trinciato", player.inventory), "")


func test_weed_makes_hungry_and_coke_keeps_awake() -> void:
	player.needs = NeedRules.player_needs()
	var hunger := (player.needs[&"fame"] as Need).value
	SubstanceRules.take(player.condition, &"canna", 0.0)
	SubstanceRules.step(player, 1.0, 0.5)
	assert_true((player.needs[&"fame"] as Need).value < hunger - 5.0)
	var other := AgentState.create(&"altro")
	other.needs = NeedRules.player_needs()
	(other.needs[&"energia"] as Need).value = 20.0
	SubstanceRules.take(other.condition, &"cocaina", 0.0)
	SubstanceRules.step(other, 1.0, 0.5)
	assert_true((other.needs[&"energia"] as Need).value > 25.0)


func test_effects_survive_a_save() -> void:
	SubstanceRules.take(player.condition, &"grappa", _now())
	SubstanceRules.take(player.condition, &"canna", _now())
	var back := AgentCondition.from_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(player.condition.to_dict()))))
	assert_eq(SubstanceRules.doses_of(back, SubstanceRules.ALCOHOL, _now() + 0.1), 2)
	assert_eq(SubstanceRules.signs(back, _now() + 0.1), SubstanceRules.Sign.HIGH)


func test_a_moral_villager_remembers_and_walks_away_from_the_wasted() -> void:
	var livio := _mind("don_livio")
	ctx.npc_places[&"don_livio"] = &"piazza"
	SubstanceRules.take(player.condition, &"metanfetamina", _now())
	var s := DialogueSession.start(livio, ctx, [livio.phrase_book, BASE], MENU, ctx.rng, {})
	assert_true(s.over, "Don Livio con uno strafatto non ci parla")
	var facts := s.take_facts()
	assert_true(facts.any(func(m: Memory) -> bool: return m.verb == SubstanceSight.VERB and m.emotional_weight < -10.0))
	var again := DialogueSession.start(livio, ctx, [livio.phrase_book, BASE], MENU, ctx.rng, {})
	assert_false(again.take_facts().any(func(m: Memory) -> bool: return m.verb == SubstanceSight.VERB), "una volta al giorno")


func test_morality_weighs_the_judgement() -> void:
	var rosa := _mind("rosa")
	var livio := _mind("don_livio")
	var giulia := _mind("giulia")
	var high := SubstanceRules.Sign.HIGH
	assert_true(SubstanceSight.weight_for(giulia, high) < SubstanceSight.weight_for(rosa, high), "chi ha più moralità lo pesa di più")
	assert_true(SubstanceSight.weight_for(livio, high) < 0.0)


func test_who_smokes_the_same_does_not_judge() -> void:
	var rosa := _mind("rosa")
	rosa.personality.likes.append(SubstanceRules.CANNABIS)
	SubstanceRules.take(player.condition, &"canna", _now())
	assert_true(SubstanceSight.complicit(rosa, SubstanceRules.Sign.HIGH))
	assert_eq(SubstanceSight.weight_for(rosa, SubstanceRules.Sign.HIGH), 0.0)
	var seen := SubstanceSight.confront(rosa, ctx)
	assert_eq(seen["situation"], &"mondo_complice")
	assert_false(seen["leaves"])


func test_villager_notices_in_passing() -> void:
	var rosa := _mind("rosa")
	SubstanceRules.take(player.condition, &"cocaina", _now())
	assert_true(SubstanceSight.notice(rosa, ctx).is_empty(), "non l'ha visto")
	var aw := Awareness.new()
	aw.detected = true
	rosa.awareness[ME] = aw
	var seen := SubstanceSight.notice(rosa, ctx)
	assert_eq(seen["situation"], &"mondo_agitato")
	assert_true(seen["first"])
	assert_true(SubstanceSight.notice(rosa, ctx).is_empty(), "non lo ripete subito")


func test_tipsy_is_said_but_not_remembered() -> void:
	var rosa := _mind("rosa")
	SubstanceRules.take(player.condition, &"vino", _now())
	SubstanceRules.take(player.condition, &"vino", _now())
	var s := DialogueSession.start(rosa, ctx, [rosa.phrase_book, BASE], MENU, ctx.rng, {})
	assert_false(s.over)
	assert_false(s.take_facts().any(func(m: Memory) -> bool: return m.verb == SubstanceSight.VERB))


func test_garbled_words() -> void:
	var rng := seeded_rng(7)
	var line := "Buongiorno, come va la vita in paese oggi?"
	var out := SubstanceTalk.garble(line, rng, 1.0)
	assert_ne_text(out, line)
	for i in 50:
		var k := SubstanceTalk.misfire(2, 5, rng)
		assert_true(k >= 0 and k < 5)
	assert_eq(SubstanceTalk.misfire(0, 1, rng), 0, "con una riga sola parte quella")


func test_villager_drinking_grappa_gets_drunk() -> void:
	var ernesto := _mind("ernesto")
	var bottle := ctx.items.create(ItemDefinition.find(&"grappa"), &"ernesto")
	Inventory.transfer(bottle, null, ernesto.agent.inventory, &"ernesto", 0.0)
	var a := NpcAction.new()
	a.id = &"bere_grappa"
	a.consumes_item = &"grappa"
	a.start(ernesto, ctx)
	assert_eq(ernesto.agent.inventory.count(&"grappa"), 0)
	assert_eq(SubstanceRules.doses_of(ernesto.agent.condition, SubstanceRules.ALCOHOL, _now() + 0.1), 2)


func assert_ne_text(actual: String, unexpected: String) -> void:
	assert_true(actual != unexpected, "atteso diverso da \"%s\"" % unexpected)
