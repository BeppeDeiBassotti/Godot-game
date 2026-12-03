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



# --- Dipendenza, offrire, esagerare (S4) ------------------------------------

func test_dependence_grows_and_craving_comes() -> void:
	var c := AgentCondition.new()
	c.update(0.0)
	SubstanceRules.take(c, &"metanfetamina", 0.0)
	assert_false(Dependence.is_hooked(c, SubstanceRules.METH), "una volta sola non basta")
	SubstanceRules.take(c, &"metanfetamina", 1.0)
	assert_true(Dependence.is_hooked(c, SubstanceRules.METH))
	assert_eq(Dependence.craving(c, SubstanceRules.METH, 2.0), 0.0, "finché ce l'ha in corpo, niente voglia")
	var later := 4.0 + Dependence.CRAVE_AFTER[SubstanceRules.METH] + Dependence.CRAVE_RAMP_HOURS
	assert_true(Dependence.craving(c, SubstanceRules.METH, later) > Dependence.WITHDRAWAL_AT)
	assert_true(Dependence.in_withdrawal(c, later))
	assert_almost(SubstanceRules.speed_factor(c, later), 0.75, 0.001, "il crollo")


func test_withdrawal_hurts_but_does_not_kill() -> void:
	var agent := AgentState.create(&"altro")
	agent.needs = NeedRules.player_needs()
	var c := agent.condition
	c.update(0.0)
	for i in 3:
		SubstanceRules.take(c, &"metanfetamina", 0.0)
	c.health = 30.0
	for h in range(10, 40):
		SubstanceRules.step(agent, 1.0, float(h))
	assert_almost(c.health, Dependence.FLOOR_HEALTH, 0.01)
	assert_false(c.is_dead())


func test_dependence_fades_without_the_substance() -> void:
	var agent := AgentState.create(&"altro")
	SubstanceRules.take(agent.condition, &"sigaretta", 0.0)
	SubstanceRules.take(agent.condition, &"sigaretta", 0.5)
	SubstanceRules.take(agent.condition, &"sigaretta", 1.0)
	var before := Dependence.level(agent.condition, SubstanceRules.NICOTINE)
	assert_almost(before, 30.0)
	SubstanceRules.step(agent, 24.0, 30.0)
	assert_true(Dependence.level(agent.condition, SubstanceRules.NICOTINE) < before - 5.0)


func test_dependence_is_saved() -> void:
	SubstanceRules.take(player.condition, &"cocaina", 1.0)
	var back := AgentCondition.from_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(player.condition.to_dict()))))
	assert_almost(Dependence.level(back, SubstanceRules.COCAINE), 14.0)
	assert_almost(float(back.last_dose[SubstanceRules.COCAINE]), 1.0)


func test_craving_villager_prefers_the_habit() -> void:
	var c := AgentCondition.new()
	for i in 4:
		SubstanceRules.take(c, &"sigaretta", 0.0)
	assert_eq(Dependence.pull(c, &"sigaretta", 0.2), 1.0)
	assert_true(Dependence.pull(c, &"sigaretta", 10.0) > 2.0)
	assert_eq(Dependence.pull(c, &"pane", 10.0), 1.0)


func test_impulsive_villager_overdoes() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.impulsivity = 100.0
	ernesto.personality.morality = 0.0
	var calm := _mind("ernesto")
	calm.personality.impulsivity = 0.0
	calm.personality.morality = 100.0
	assert_true(SubstanceHabits.overdo_chance(ernesto, &"grappa") > SubstanceHabits.overdo_chance(calm, &"grappa") + 0.3)
	for i in 3:
		Inventory.transfer(ctx.items.create(ItemDefinition.find(&"grappa"), &"ernesto"), null, ernesto.agent.inventory, &"ernesto", 0.0)
	var took := 0
	for i in 2:
		took += SubstanceHabits.consume(ernesto, &"grappa", ctx)
	assert_eq(ernesto.agent.inventory.count(&"grappa"), 3 - (took - 2), "ogni dose in più è una bottiglia presa")


func test_drunk_villager_makes_a_scene_once_a_day() -> void:
	var rosa := _mind("rosa")
	var giulia := _mind("giulia")
	rosa.relationship_with(&"giulia").affection = -60.0
	rosa.personality.impulsivity = 100.0
	for i in 2:
		SubstanceRules.take(rosa.agent.condition, &"grappa", _now())
	var done := {}
	for i in 200:
		done = SubstanceHabits.act_up(rosa, ctx)
		if not done.is_empty():
			break
	assert_eq(done.get("kind"), &"scenata")
	assert_eq(done.get("with"), &"giulia")
	assert_true(SubstanceHabits.act_up(rosa, ctx).is_empty(), "una volta al giorno")
	assert_true(giulia != null)


func test_drunk_villager_sings_when_nobody_is_hated() -> void:
	var rosa := _mind("rosa")
	rosa.personality.impulsivity = 100.0
	for i in 2:
		SubstanceRules.take(rosa.agent.condition, &"grappa", _now())
	var done := {}
	for i in 200:
		done = SubstanceHabits.act_up(rosa, ctx)
		if not done.is_empty():
			break
	assert_eq(done.get("kind"), &"spettacolo")
	assert_eq(done.get("situation"), &"sbronza_canto")


func _offer(m: NpcMind, item_id: StringName) -> DialogueSession:
	var item := ctx.items.create(ItemDefinition.find(item_id), ME)
	Inventory.transfer(item, null, player.inventory, ME, 0.0)
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, ctx.rng, {})
	var row: DialogueOption = null
	for o in s.options():
		if o.kind == DialogueOption.Kind.OFFER and o.item == item:
			row = o
	assert_not_null(row, "manca la riga Offri")
	if row != null:
		s.choose_option(row, ctx, ctx.rng)
	return s


func test_who_likes_it_accepts_and_drinks() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.likes.append(SubstanceRules.ALCOHOL)
	ernesto.agent.condition.update(_now())
	var s := _offer(ernesto, &"grappa")
	assert_eq(player.inventory.count(&"grappa"), 0, "la grappa è passata a lui")
	assert_eq(SubstanceRules.doses_of(ernesto.agent.condition, SubstanceRules.ALCOHOL, _now() + 0.1), 2)
	assert_true(s.take_facts().any(func(m: Memory) -> bool: return m.verb == &"shared_substance" and m.emotional_weight > 0.0))
	var again := DialogueSession.start(ernesto, ctx, [ernesto.phrase_book, BASE], MENU, ctx.rng, {})
	assert_false(again.options().any(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.OFFER), "una volta al giorno")


func test_moral_villager_is_offended_by_hard_drugs() -> void:
	var livio := _mind("don_livio")
	livio.personality.morality = 90.0
	livio.agent.condition.update(_now())
	var s := _offer(livio, &"metanfetamina")
	assert_eq(player.inventory.count(&"metanfetamina"), 1, "non l'ha presa")
	assert_true(s.take_facts().any(func(m: Memory) -> bool: return m.verb == &"offered_drugs" and m.emotional_weight < -15.0))


func test_children_always_refuse_and_it_is_a_scandal() -> void:
	var kid := _mind("rosa")
	kid.age = 10
	kid.personality.likes.append(SubstanceRules.NICOTINE)
	kid.agent.condition.update(_now())
	var s := _offer(kid, &"sigaretta")
	assert_true(s.over)
	assert_eq(player.inventory.count(&"sigaretta"), 1)
	assert_true(s.take_facts().any(func(m: Memory) -> bool: return m.verb == &"offered_drugs" and m.emotional_weight <= OfferTalk.CHILD_WEIGHT))


func test_a_drink_loosens_the_tongue() -> void:
	var rosa := _mind("rosa")
	rosa.relationship_with(ME)
	rosa.agent.condition.update(_now())
	var sober := LineGrammar.rapport(rosa)
	SubstanceRules.take(rosa.agent.condition, &"grappa", _now())
	rosa.agent.condition.update(_now() + 0.1)
	assert_almost(LineGrammar.rapport(rosa) - sober, 2 * SubstanceRules.LOOSE_PER_DRINK, 0.5)

func assert_ne_text(actual: String, unexpected: String) -> void:
	assert_true(actual != unexpected, "atteso diverso da \"%s\"" % unexpected)


## Revisione 0.7: da ubriachi non si fa la scenata a un bambino, anche se è quello che
## si sopporta meno tra i presenti.
func test_a_drunk_never_makes_a_scene_at_a_child() -> void:
	var rosa := _mind("rosa")
	var michele := _mind("michele")
	rosa.relationship_with(&"michele").affection = -80.0
	rosa.personality.impulsivity = 100.0
	ctx.ages[&"michele"] = michele.age
	ctx.npc_places[&"rosa"] = &"osteria"
	ctx.npc_places[&"michele"] = &"osteria"
	for i in 2:
		SubstanceRules.take(rosa.agent.condition, &"grappa", _now())
	var done := {}
	for i in 200:
		done = SubstanceHabits.act_up(rosa, ctx)
		if not done.is_empty():
			break
	assert_eq(done.get("kind"), &"spettacolo", "canta, non se la prende con lui")
	assert_true((done.get("witnesses", []) as Array).has(&"michele"), "ma lui c'era e ha visto")


## Revisione 0.7 (scheda 16, S2): il grappino di Ernesto, la sera, da solo. L'azione è
## nella sua scheda, consuma una grappa che ha addosso e gli dà l'effetto; senza
## bottiglie non succede niente.
func test_ernesto_has_his_evening_grappa() -> void:
	var def: NpcDefinition = load("res://data/npcs/ernesto.tres")
	var on_him := def.starting_items.filter(func(i: ItemDefinition) -> bool: return i.id == &"grappa")
	assert_true(on_him.size() >= 2, "la fiaschetta addosso: %d" % on_him.size())
	var ernesto := _mind("ernesto")
	var habit: NpcAction = null
	for a in ernesto.actions:
		if a.id == &"grappa":
			habit = a
	assert_not_null(habit, "l'abitudine è un'azione della scheda")
	assert_eq(habit.consumes_item, &"grappa")
	ctx.places[&"casa_ernesto"] = PlaceInfo.create(&"casa_ernesto", Vector3.ZERO, [&"casa"] as Array[StringName], 0.0, 24.0, &"ernesto")
	ctx.npc_places[&"ernesto"] = &"casa_ernesto"
	ctx.day = 6  # sabato
	ctx.hour = 21.25
	assert_true(habit.score(ernesto, ctx) > 0.0, "il sabato sera gli va")
	ctx.day = 4
	assert_eq(habit.score(ernesto, ctx), 0.0, "il giovedì no (ci sono le carte)")
	ctx.day = 6
	ctx.hour = 15.0
	assert_eq(habit.score(ernesto, ctx), 0.0, "e non di pomeriggio")
	ctx.hour = 21.25
	habit.start(ernesto, ctx)
	assert_eq(SubstanceRules.signs(ernesto.agent.condition, _now()), SubstanceRules.Sign.NONE, "senza bottiglia è un bicchiere vuoto")
	for i in 2:
		Inventory.transfer(ctx.items.create(ItemDefinition.find(&"grappa"), &"ernesto"), null, ernesto.agent.inventory, &"ernesto", 0.0)
	habit.start(ernesto, ctx)
	assert_true(ernesto.agent.inventory.count(&"grappa") < 2, "una bottiglia in meno")
	assert_true(SubstanceRules.signs(ernesto.agent.condition, _now()) > SubstanceRules.Sign.NONE, "e si vede che ha bevuto")
	for m: NpcMind in [_mind("michele"), _mind("nino")]:
		assert_true(m.actions.all(func(a: NpcAction) -> bool: return a.consumes_item == &"" or not SubstanceRules.BY_ITEM.has(a.consumes_item)), "i bambini non hanno abitudini del genere")
