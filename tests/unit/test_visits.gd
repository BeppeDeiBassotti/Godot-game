extends TestCase
## Bussare, entrare con permesso, entrare senza (sim/property/visit_rules.gd).

const ERNESTO: NpcDefinition = preload("res://data/npcs/ernesto.tres")
const ROSA: NpcDefinition = preload("res://data/npcs/rosa.tres")
const GIULIA: NpcDefinition = preload("res://data/npcs/giulia.tres")
const P := AgentState.PLAYER_ID


func test_knock_is_remembered_for_a_while() -> void:
	var m := NpcMind.from_definition(ERNESTO)
	VisitRules.knock(m, P, 10.0)
	assert_true(VisitRules.knocked_recently(m, P, 10.2))
	assert_false(VisitRules.knocked_recently(m, P, 11.0), "dopo un po' non vale più")


func test_comes_to_door_only_if_home_and_awake() -> void:
	var m := NpcMind.from_definition(ROSA)
	assert_true(VisitRules.comes_to_door(m, P, true))
	assert_false(VisitRules.comes_to_door(m, P, false), "non è in casa")
	Hostility.raise(m.relationship_with(P), Hostility.Level.FLEEING)
	assert_false(VisitRules.comes_to_door(m, P, true), "ha paura di te")


func test_character_decides_who_lets_a_stranger_in() -> void:
	# Di giorno, uno sconosciuto: Rosa (socievolissima) apre, Ernesto (burbero) no.
	assert_eq(VisitRules.decide(NpcMind.from_definition(ROSA), P, 11.0), VisitRules.Answer.LET_IN)
	assert_eq(VisitRules.decide(NpcMind.from_definition(ERNESTO), P, 11.0), VisitRules.Answer.REFUSE)


func test_trust_opens_doors_and_night_closes_them() -> void:
	var e := NpcMind.from_definition(ERNESTO)
	e.relationship_with(P).trust = 40.0
	assert_eq(VisitRules.decide(e, P, 11.0), VisitRules.Answer.LET_IN, "di te si fida")
	assert_eq(VisitRules.decide(e, P, 23.0), VisitRules.Answer.REFUSE, "ma non di notte")


func test_thieves_and_hostility_stay_outside() -> void:
	var r := NpcMind.from_definition(ROSA)
	r.relationship_with(P).add_tag(&"suspected_thief")
	assert_eq(VisitRules.decide(r, P, 11.0), VisitRules.Answer.REFUSE, "fama di ladro")
	var r2 := NpcMind.from_definition(ROSA)
	Hostility.raise(r2.relationship_with(P), Hostility.Level.WARNING)
	assert_eq(VisitRules.decide(r2, P, 11.0), VisitRules.Answer.REFUSE, "è arrabbiata con te")
	assert_eq(VisitRules.answer_situation(r2, P, VisitRules.Answer.REFUSE), &"porta_ostile")


func test_guest_is_not_an_intruder() -> void:
	var r := NpcMind.from_definition(ROSA)
	VisitRules.invite(r, P, 10.0)
	assert_eq(VisitRules.on_intruder(r, P, 11.0), VisitRules.Intrusion.GUEST)
	assert_eq(r.hostility_toward(P), Hostility.Level.NONE)
	assert_false(r.household.is_cautious())


func test_friends_can_walk_in() -> void:
	var r := NpcMind.from_definition(ROSA)
	r.relationship_with(P).trust = 70.0
	assert_eq(VisitRules.on_intruder(r, P, 11.0), VisitRules.Intrusion.WELCOME)


func test_walking_in_without_knocking_alarms_the_owner() -> void:
	var e := NpcMind.from_definition(ERNESTO)
	assert_eq(VisitRules.on_intruder(e, P, 11.0), VisitRules.Intrusion.ALARMED)
	assert_true(e.trust_for(P) < 0.0, "si fida meno")
	assert_eq(e.hostility_toward(P), Hostility.Level.SUSPICIOUS, "ti tiene d'occhio")
	assert_true(e.household.is_cautious(), "chiude la porta a chiave")
	assert_true(e.awareness_of(P).detected)


func test_entering_after_a_no_is_worse_and_depends_on_character() -> void:
	var e := NpcMind.from_definition(ERNESTO)
	VisitRules.refuse(e, P)
	VisitRules.on_intruder(e, P, 11.0)
	assert_eq(e.hostility_toward(P), Hostility.Level.WARNING, "gli aveva detto di no")
	var g := NpcMind.from_definition(GIULIA)
	VisitRules.refuse(g, P)
	VisitRules.on_intruder(g, P, 11.0)
	assert_eq(g.hostility_toward(P), Hostility.Level.WARNING, "la prima volta avverte anche Giulia")
	VisitRules.on_intruder(g, P, 12.0)
	assert_eq(g.hostility_toward(P), Hostility.Level.HOSTILE, "alla seconda, impulsiva com'è, non la passa")


func test_repeated_intrusions_close_the_door_for_good() -> void:
	var r := NpcMind.from_definition(ROSA)
	assert_eq(VisitRules.decide(r, P, 11.0), VisitRules.Answer.LET_IN)
	VisitRules.on_intruder(r, P, 11.0)
	VisitRules.on_intruder(r, P, 12.0)
	Hostility.tick(r.relationships[P], 1000.0)
	assert_eq(VisitRules.decide(r, P, 11.0), VisitRules.Answer.REFUSE, "si ricorda delle intrusioni")


func test_asking_at_the_door_in_a_dialogue() -> void:
	var r := NpcMind.from_definition(ROSA)
	var ctx := WorldContext.new()
	ctx.hour = 11.0
	ctx.rng = seeded_rng()
	var s := DialogueSession.start(r, ctx, [] as Array[PhraseBook], null, ctx.rng)
	s.at_door = true
	var first := s.options()[0]
	assert_eq(first.kind, DialogueOption.Kind.ASK_ENTER, "la prima domanda è se puoi entrare")
	assert_true(s.choose_option(first, ctx, ctx.rng))
	assert_eq(s.entry_answer, VisitRules.Answer.LET_IN)
	assert_true(s.over, "detto di sì il discorso sulla soglia finisce: si entra")
	assert_true(VisitRules.is_guest(r, P, ctx.total_hours()), "ora sei suo ospite")
	for o in s.options():
		assert_true(o.kind != DialogueOption.Kind.ASK_ENTER, "non si chiede due volte")


func test_refused_at_the_door_ends_the_talk() -> void:
	var e := NpcMind.from_definition(ERNESTO)
	var ctx := WorldContext.new()
	ctx.hour = 11.0
	ctx.rng = seeded_rng()
	var s := DialogueSession.start(e, ctx, [] as Array[PhraseBook], null, ctx.rng)
	s.at_door = true
	s.choose_option(s.options()[0], ctx, ctx.rng)
	assert_eq(s.entry_answer, VisitRules.Answer.REFUSE)
	assert_true(s.over, "ti chiude la porta in faccia")
	assert_true(e.relationships[P].has_tag(&"refused_at_door"))
