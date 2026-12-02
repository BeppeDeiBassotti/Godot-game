extends TestCase
## Le intenzioni sociali nel dialogo col giocatore (sim/dialogue/intent_talk.gd): quello
## che l'NPC aveva in mente lo dice lui per primo, sparla, chiede una mano, e una
## promessa non mantenuta pesa più di un no.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID

var mind: NpcMind
var ctx: WorldContext


func _init() -> void:
	mind = NpcMind.from_definition(load("res://data/npcs/giulia.tres"))
	mind.satisfaction = 70.0
	mind.goals.goals.clear()
	mind.first_goals.clear()
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()


func _start() -> DialogueSession:
	SocialIntentions.update(mind, ctx)
	var s := DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, ctx.rng, {&"rosa": "Rosa", &"ottavio": "Ottavio"})
	s.player_inventory = Inventory.create(ME, 20.0, 8)
	return s


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.game_time = ctx.total_hours()
	mind.memory.add(m)
	return m


func _option(s: DialogueSession, kind: DialogueOption.Kind) -> DialogueOption:
	for o in s.options():
		if o.kind == kind:
			return o
	return null


func test_nothing_in_mind_nothing_added() -> void:
	var s := _start()
	assert_false(s.npc_line.contains("grazie") or s.npc_line.contains("scordato"), s.npc_line)
	assert_true(_option(s, DialogueOption.Kind.PROMISE_YES) == null)


func test_thanks_come_first_and_only_once() -> void:
	_fact(ME, &"gave", &"chiodi", 30.0)
	var s := _start()
	assert_true(s.npc_line.contains("grazie") and s.npc_line.contains("mi hai portato quello che mi serviva"), s.npc_line)
	assert_true(mind.intentions.toward(ME) == null, "detto: l'intenzione è chiusa")
	assert_false(_start().npc_line.contains("grazie"), "non lo ripete ogni volta")


func test_the_impulsive_tell_you_off_and_feel_better() -> void:
	_fact(ME, &"insulted", &"giulia", -70.0)
	mind.relationship_with(ME).adjust_lasting(-20.0, 0.0)
	var angry := mind.regard_for(ME)
	var s := _start()
	assert_true(s.npc_line.contains("mi hai insultato"), s.npc_line)  # Giulia dà del tu
	assert_true(mind.regard_for(ME) > angry + 5.0, "si è sfogata: %.1f, prima %.1f" % [mind.regard_for(ME), angry])


func test_gossip_about_whom_she_resents_reaches_the_player() -> void:
	mind.personality.impulsivity = 30.0
	mind.personality.morality = 40.0
	mind.personality.sociability = 80.0
	_fact(&"ottavio", &"stole_from", &"giulia", -70.0)
	mind.relationship_with(&"ottavio").adjust_lasting(-60.0, 0.0)
	mind.relationship_with(ME).adjust_lasting(10.0, 10.0)
	var s := _start()
	assert_eq(mind.intentions.toward(&"ottavio").kind, Intention.BADMOUTH)
	assert_true(s.npc_line.contains("occhio a Ottavio"), s.npc_line)
	assert_true(s.knowledge.rumors.knows("ottavio|stole_from|giulia"), "ora il giocatore lo sa")


func _needs_nails() -> void:
	var step := GoalStep.create("Appendere le foto", &"scrivere", 1.0)
	step.needs_item = &"mela"
	var def := GoalDefinition.create(&"mostra", "Mostra di fotografie", [step], 7, 0.5)
	mind.goals.learn(def)
	mind.goals.start(&"mostra", ctx.day)
	mind.personality.sociability = 70.0
	mind.relationship_with(ME).adjust_lasting(20.0, 20.0)


func test_asks_for_a_hand_and_a_no_costs_nothing() -> void:
	_needs_nails()
	var s := _start()
	assert_true(s.npc_line.contains("mela"), s.npc_line)
	var before := mind.regard_for(ME)
	var no := _option(s, DialogueOption.Kind.PROMISE_NO)
	assert_not_null(no)
	s.choose_option(no, ctx, ctx.rng)
	assert_true(_option(s, DialogueOption.Kind.PROMISE_NO) == null, "risposto: la riga sparisce")
	ctx.day += 5
	SocialIntentions.update(mind, ctx)
	assert_almost(mind.regard_for(ME), before, 3.0)
	assert_false(mind.memory.memories.any(func(m: Memory) -> bool: return m.verb == &"broke_promise"))


func test_a_stranger_or_the_same_day_is_not_asked() -> void:
	_needs_nails()
	mind.relationship_with(ME).adjust_lasting(-40.0, 0.0)
	assert_true(_option(_start(), DialogueOption.Kind.PROMISE_YES) == null, "a uno che non stima non chiede")
	mind.relationship_with(ME).adjust_lasting(60.0, 0.0)
	assert_not_null(_option(_start(), DialogueOption.Kind.PROMISE_YES))
	assert_true(_option(_start(), DialogueOption.Kind.PROMISE_YES) == null, "non lo richiede lo stesso giorno")


func test_a_broken_promise_costs_more_than_a_no() -> void:
	_needs_nails()
	var s := _start()
	s.choose_option(_option(s, DialogueOption.Kind.PROMISE_YES), ctx, ctx.rng)
	assert_true(mind.intentions.promises.has(&"mela"))
	var before := mind.regard_for(ME)
	ctx.day += IntentTalk.PROMISE_DAYS
	SocialIntentions.update(mind, ctx)
	assert_almost(mind.regard_for(ME), before, 3.0, "finché c'è tempo non succede niente")
	ctx.day += 1
	SocialIntentions.update(mind, ctx)
	assert_true(mind.regard_for(ME) < before - 5.0, "promessa mancata: %.1f, prima %.1f" % [mind.regard_for(ME), before])
	assert_false(mind.intentions.promises.has(&"mela"))


func test_a_kept_promise_is_worth_more_than_a_gift() -> void:
	_needs_nails()
	var s := _start()
	s.choose_option(_option(s, DialogueOption.Kind.PROMISE_YES), ctx, ctx.rng)
	var trust := mind.trust_for(ME)
	var s2 := _start()
	Inventory.transfer(ctx.items.create(ItemDefinition.find(&"mela"), ME), null, s2.player_inventory, ME, ctx.total_hours())
	var give := _option(s2, DialogueOption.Kind.GIVE_ITEM)
	assert_not_null(give)
	s2.choose_option(give, ctx, ctx.rng)
	assert_false(mind.intentions.promises.has(&"mela"), "promessa mantenuta")
	assert_true(mind.trust_for(ME) >= trust + GoalTalk.GIFT_TRUST + IntentTalk.KEPT_TRUST - 0.01, "fiducia: %.1f, prima %.1f" % [mind.trust_for(ME), trust])
	ctx.day += 5
	SocialIntentions.update(mind, ctx)
	assert_false(mind.memory.memories.any(func(m: Memory) -> bool: return m.verb == &"broke_promise"))


## --- I5b: ti viene incontro, ti invita ---------------------------------------------

func test_comes_to_you_only_when_it_makes_sense() -> void:
	_fact(ME, &"gave", &"chiodi", 30.0)
	SocialIntentions.update(mind, ctx)
	var now := ctx.total_hours()
	assert_true(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", now), "stesso luogo e qualcosa da dire: viene")
	assert_false(IntentTalk.wants_to_approach(mind, &"piazzetta", &"osteria", now), "non ti insegue per il paese")
	assert_false(IntentTalk.wants_to_approach(mind, &"", &"", now), "per strada no")
	mind.agenda.add(&"orto", "Orto", [&"orto"], now - 0.1, 1.0, 0.4)
	assert_true(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", now), "due parole non fanno saltare l'orto")
	mind.agenda.add(&"messa", "Messa", [&"messa"], now - 0.05, 1.0, 0.9)
	assert_false(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", now), "ma dalla messa non si alza")
	mind.agenda.entries.clear()
	IntentTalk.approach_ended(mind, now)
	assert_false(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", now + 1.0), "ci ha appena provato: non insiste")
	assert_true(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", now + IntentTalk.APPROACH_EVERY_HOURS + 0.1), "più tardi ci riprova")
	_start()  # glielo dice
	assert_false(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", now + 10.0), "detto: non ha più motivo")


func test_nothing_to_say_no_approach() -> void:
	SocialIntentions.update(mind, ctx)
	assert_false(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", ctx.total_hours()))


func _lonely_and_fond() -> void:
	mind.needs[&"socialita"].value = 5.0
	mind.personality.sociability = 80.0
	mind.relationship_with(ME).adjust_lasting(60.0, 20.0)


func test_invites_you_and_remembers_if_you_came() -> void:
	_lonely_and_fond()
	var s := _start()
	assert_true(s.npc_line.contains("osteria"), s.npc_line)
	var yes := _option(s, DialogueOption.Kind.INVITE_YES)
	assert_not_null(yes)
	s.choose_option(yes, ctx, ctx.rng)
	assert_true(_option(s, DialogueOption.Kind.INVITE_YES) == null)
	var date: Dictionary = mind.agenda.entries.filter(func(e: Dictionary) -> bool: return e.get("with", "") == String(ME))[0]
	assert_eq(date["label"], "Un bicchiere con il forestiero")
	# la sera lei è all'osteria e il giocatore pure
	ctx.hour = fmod(float(date["start"]), 24.0) + 0.2
	ctx.npc_places[&"giulia"] = &"osteria"
	ctx.player_place = &"osteria"
	SocialIntentions.note_company(mind, ctx)
	date["done"] = 1.0
	var before := mind.regard_for(ME)
	SocialIntentions.after_date_with_player(mind, date, ctx.total_hours())
	assert_true(mind.regard_for(ME) > before, "bella serata")


func test_saying_yes_and_not_coming_is_remembered_saying_no_is_not() -> void:
	_lonely_and_fond()
	var s := _start()
	s.choose_option(_option(s, DialogueOption.Kind.INVITE_NO), ctx, ctx.rng)
	assert_true(mind.agenda.entries.filter(func(e: Dictionary) -> bool: return e.has("with")).is_empty(), "un no: nessun impegno")
	assert_false(mind.memory.memories.any(func(m: Memory) -> bool: return m.verb in [&"stood_up", &"turned_down"]), "e nessun rancore")
	# un'altra sera dice di sì e non va
	var start := SocialIntentions.evening_slot(mind, null, ctx.total_hours())
	var date := SocialIntentions.book_date(mind, ME, "il forestiero", start)
	date["done"] = 1.0
	var before := mind.regard_for(ME)
	SocialIntentions.after_date_with_player(mind, date, start + 1.5)
	assert_true(mind.regard_for(ME) < before - 5.0, "l'ha aspettato per niente: %.1f, prima %.1f" % [mind.regard_for(ME), before])


func test_too_late_for_tonight_no_invitation_and_no_approach() -> void:
	_lonely_and_fond()
	ctx.hour = 20.0
	var s := _start()
	assert_true(_option(s, DialogueOption.Kind.INVITE_YES) == null)
	assert_false(IntentTalk.wants_to_approach(mind, &"piazzetta", &"piazzetta", ctx.total_hours()))


func test_a_promise_no_longer_needed_is_not_held_against_you() -> void:
	_needs_nails()
	var s := _start()
	s.choose_option(_option(s, DialogueOption.Kind.PROMISE_YES), ctx, ctx.rng)
	assert_true(mind.intentions.promises.has(&"mela"))
	# l'oggetto arriva da un'altra parte (un amico, un ripiego)
	Inventory.transfer(ctx.items.create(ItemDefinition.find(&"mela"), mind.agent.id), null, mind.agent.inventory, mind.agent.id, ctx.total_hours())
	SocialIntentions.update(mind, ctx)
	assert_false(mind.intentions.promises.has(&"mela"), "non serve più")
	ctx.day += IntentTalk.PROMISE_DAYS + 2
	SocialIntentions.update(mind, ctx)
	assert_false(mind.memory.memories.any(func(m: Memory) -> bool: return m.verb == &"broke_promise"))


## Se sospetta di te per un fatto del paese te lo dice in faccia, una volta; a cosa
## chiarita non lo dice più.
func test_who_suspects_you_says_so_once() -> void:
	var m := _fact(ME, StoryEffect.SUSPECTED, &"ginevra", -22.0)
	m.id = &"player_suspected_ginevra_3"
	m.origin = mind.npc_id
	m.is_true = false
	var s := _start()
	assert_true(s.npc_line.contains("da quando è sparita Ginevra"), s.npc_line)
	assert_false(_start().npc_line.contains("Ginevra"), "non lo ripete")


func test_a_cleared_suspicion_is_not_thrown_at_you() -> void:
	var m := _fact(ME, StoryEffect.SUSPECTED, &"ginevra", -22.0 * StoryEffect.CLEARED)
	m.id = &"player_suspected_ginevra_3"
	m.origin = mind.npc_id
	assert_false(_start().npc_line.contains("Ginevra"))
