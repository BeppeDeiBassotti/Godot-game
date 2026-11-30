extends TestCase
## Le parole con uno scopo (sim/social/social_talk.gd) e l'aiuto a chi è fermo:
## sparlare, difendere, mettere in guardia, portare quello che manca.

var ctx: WorldContext
var rng: RandomNumberGenerator


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 9.0
	rng = seeded_rng()


func _mind(id: StringName, sociability: float = 50.0) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = id
	m.personality = Personality.new()
	m.personality.sociability = sociability
	m.personality.impulsivity = 30.0
	return m


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.game_time = ctx.total_hours()
	return m


## Rosa (chiacchierona, poco retta) ce l'ha con Ottavio che l'ha insultata.
func _rosa_with_a_grudge() -> NpcMind:
	var rosa := _mind(&"rosa", 0.0)  # socievolezza a zero: di suo non racconterebbe niente
	rosa.memory.add(_fact(&"ottavio", &"insulted", &"rosa", -70.0))
	rosa.memory.add(_fact(&"giulia", &"gave", &"mela", 90.0))  # una cosa più "interessante"
	rosa.personality.sociability = 80.0
	rosa.personality.morality = 40.0
	SocialIntentions.update(rosa, ctx)
	rosa.personality.sociability = 0.0
	return rosa


func test_who_wants_to_badmouth_tells_the_worst_first_even_if_not_talkative() -> void:
	var rosa := _rosa_with_a_grudge()
	assert_eq(rosa.intentions.toward(&"ottavio").kind, Intention.BADMOUTH)
	var ernesto := _mind(&"ernesto")
	var before := ernesto.regard_for(&"ottavio")
	var told := RumorExchange.tell(rosa, ernesto, rng, ctx.total_hours())
	assert_not_null(told, "lo dice anche se non è in vena di chiacchiere")
	assert_eq(told.subject, &"ottavio")
	assert_true(ernesto.regard_for(&"ottavio") < before, "la stima per Ottavio cala")
	assert_true(ernesto.memory.memories.any(func(m: Memory) -> bool: return m.verb == &"badmouthed" and m.subject == &"rosa" and m.object == &"ottavio"), "e ricorda chi ne ha parlato male")
	assert_true(RumorExchange.tell(rosa, ernesto, rng, ctx.total_hours()) == null, "detta una volta, non la ripete")


func test_she_does_not_badmouth_him_to_his_face() -> void:
	var rosa := _rosa_with_a_grudge()
	assert_true(SocialTalk.pick(rosa, _mind(&"ottavio")) == null)


func test_a_friend_of_the_victim_doubts_it_and_minds_the_gossip() -> void:
	var rosa := _rosa_with_a_grudge()
	var neutral := _mind(&"ernesto")
	RumorExchange.tell(rosa, neutral, rng, ctx.total_hours())
	var friend := _mind(&"don_livio")
	friend.relationship_with(&"ottavio").adjust_lasting(60.0, 0.0)
	RumorExchange.tell(rosa, friend, rng, ctx.total_hours())
	var heard_n := neutral.memory.find_by_key("ottavio|insulted|rosa")
	var heard_f := friend.memory.find_by_key("ottavio|insulted|rosa")
	assert_true(heard_f.reliability < heard_n.reliability, "l'amico ci crede meno")
	assert_true(friend.regard_for(&"rosa") < neutral.regard_for(&"rosa"), "e Rosa gli piace meno che all'altro")


func test_nobody_spreads_the_dirt_on_someone_they_esteem() -> void:
	var livio := _mind(&"don_livio", 100.0)
	livio.relationship_with(&"ottavio").adjust_lasting(60.0, 0.0)
	livio.memory.add(_fact(&"ottavio", &"stole", &"candela", -60.0))
	assert_true(RumorExchange.tell(livio, _mind(&"ernesto"), rng, ctx.total_hours()) == null, "se lo tiene per sé")
	livio.relationship_with(&"ottavio").adjust_lasting(-120.0, 0.0)
	assert_not_null(RumorExchange.tell(livio, _mind(&"ernesto"), rng, ctx.total_hours()), "di uno che non stima lo racconta")


func test_gossip_that_reaches_its_target_stings() -> void:
	var rosa := _rosa_with_a_grudge()
	var ernesto := _mind(&"ernesto", 100.0)
	RumorExchange.tell(rosa, ernesto, rng, ctx.total_hours())
	var ottavio := _mind(&"ottavio")
	var before := ottavio.regard_for(&"rosa")
	for i in 5:
		RumorExchange.tell(ernesto, ottavio, rng, ctx.total_hours())
	assert_true(ottavio.memory.knows("rosa|badmouthed|ottavio"), "prima o poi lo viene a sapere")
	assert_true(ottavio.regard_for(&"rosa") < before - 5.0, "e se la prende: %.1f" % ottavio.regard_for(&"rosa"))


func test_a_friend_is_warned_first_about_what_was_done_to_him() -> void:
	var giulia := _mind(&"giulia", 0.0)
	giulia.relationship_with(&"ernesto").adjust_lasting(40.0, 0.0)
	giulia.memory.add(_fact(&"ottavio", &"stole_from", &"ernesto", -50.0))
	var ernesto := _mind(&"ernesto")
	var told := RumorExchange.tell(giulia, ernesto, rng, ctx.total_hours())
	assert_not_null(told, "a un amico lo dice anche se è di poche parole")
	assert_eq(told.verb, &"stole_from")
	var stranger := _mind(&"rosa")
	giulia.memory.add(_fact(&"ottavio", &"stole_from", &"rosa", -50.0))
	assert_true(RumorExchange.tell(giulia, stranger, rng, ctx.total_hours()) == null, "a una che non le sta a cuore no")


## --- Aiutare ------------------------------------------------------------------------

func _ernesto_stuck_without_nails() -> NpcMind:
	var ernesto := _mind(&"ernesto")
	ernesto.agent = AgentState.create(&"ernesto")
	var step := GoalStep.create("Inchiodare la statuina", &"intagliare", 1.0)
	step.needs_item = &"mela"
	step.needs_count = 2
	var def := GoalDefinition.create(&"statuina", "Statuina per la festa", [step], 7, 0.5)
	ernesto.goals.learn(def)
	ernesto.goals.start(&"statuina", ctx.day)
	var events := ernesto.goals.plan(ernesto.agenda, ernesto.agent.inventory, ctx.total_hours())
	assert_eq(events[0][0], GoalBook.Event.BLOCKED)
	return ernesto


func test_who_knows_a_friend_is_stuck_brings_what_is_missing() -> void:
	var ernesto := _ernesto_stuck_without_nails()
	var ottavio := _mind(&"ottavio")
	ottavio.agent = AgentState.create(&"ottavio")
	ottavio.relationship_with(&"ernesto").adjust_lasting(30.0, 0.0)
	SocialIntentions.update(ottavio, ctx)
	assert_true(ottavio.intentions.toward(&"ernesto") == null, "finché non lo sa non fa niente")
	ottavio.memory.add(_fact(&"ernesto", &"stuck_on", &"statuina", -25.0).retold(&"rosa", 0.0, rng))
	SocialIntentions.update(ottavio, ctx)
	assert_eq(ottavio.intentions.toward(&"ernesto").kind, Intention.HELP)
	assert_true(SocialIntentions.lines(ottavio, {})[0].contains("dare una mano a"), SocialIntentions.lines(ottavio, {})[0])
	var items := ItemRegistry.new()
	assert_true(SocialIntentions.carry_out(ottavio, ernesto, Intention.HELP, ctx.total_hours(), items))
	assert_eq(ernesto.agent.inventory.count(&"mela"), 2, "gli ha portato quello che mancava")
	ernesto.goals.plan(ernesto.agenda, ernesto.agent.inventory, ctx.total_hours())
	assert_eq(ernesto.goals.find(&"statuina").state, Goal.State.ACTIVE, "e l'obiettivo riparte")
	SocialIntentions.update(ernesto, ctx)
	assert_eq(ernesto.intentions.toward(&"ottavio").kind, Intention.THANK, "Ernesto vorrà ringraziarlo")


func test_the_cold_or_the_indifferent_do_not_help() -> void:
	var cold := _mind(&"rosa")
	cold.personality.morality = 30.0
	cold.relationship_with(&"ernesto").adjust_lasting(30.0, 0.0)
	cold.memory.add(_fact(&"ernesto", &"stuck_on", &"statuina", -25.0))
	SocialIntentions.update(cold, ctx)
	assert_true(cold.intentions.toward(&"ernesto") == null or cold.intentions.toward(&"ernesto").kind != Intention.HELP)
	var stranger := _mind(&"giulia")
	stranger.memory.add(_fact(&"ernesto", &"stuck_on", &"statuina", -25.0))
	SocialIntentions.update(stranger, ctx)
	assert_true(stranger.intentions.toward(&"ernesto") == null, "per uno che le è indifferente non si muove")
