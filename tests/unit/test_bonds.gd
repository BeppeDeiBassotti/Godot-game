extends TestCase
## I legami tra abitanti (sim/social/bonds.gd): l'attrazione cresce con chiacchiere e
## serate secondo l'intesa tirata a sorte, una cotta diventa voglia di farsi avanti, due
## innamorati si mettono insieme, una voce può accendere qualcosa, la gelosia e le rotture.

var rosa: NpcMind
var ottavio: NpcMind
var giulia: NpcMind
var ctx: WorldContext
var rng: RandomNumberGenerator


func _init() -> void:
	rng = seeded_rng()
	ctx = WorldContext.new()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	rosa = _mind("rosa")
	ottavio = _mind("ottavio")
	giulia = _mind("giulia")
	ctx.ages = {&"rosa": rosa.age, &"ottavio": ottavio.age, &"giulia": giulia.age}


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	_free(m)
	ctx.npc_places[m.npc_id] = &"piazza"
	return m


func _click(a: NpcMind, b: NpcMind, chemistry: float = 1.0) -> void:
	a.relationship_with(b.npc_id).chemistry = chemistry
	b.relationship_with(a.npc_id).chemistry = chemistry


func _love(a: NpcMind, b: NpcMind, amount: float) -> void:
	a.relationship_with(b.npc_id).attraction = amount


func test_chemistry_is_rolled_once_and_age_gap_lowers_it() -> void:
	var first := Bonds.chemistry(rosa, &"ottavio", ottavio.age, rng)
	assert_true(first >= 0.0 and first <= 1.0)
	assert_eq(Bonds.chemistry(rosa, &"ottavio", ottavio.age, rng), first, "tirata una volta sola")
	var near := 0.0
	var far := 0.0
	for i in 200:
		giulia.relationships.clear()
		near += Bonds.chemistry(giulia, &"ottavio", 33, rng)
		far += Bonds.chemistry(giulia, &"ernesto", 74, rng)
	assert_true(far < near * 0.6, "con quarant'anni di differenza l'intesa è rara: %.1f contro %.1f" % [far, near])


func test_chatting_warms_only_with_chemistry_and_good_regard() -> void:
	_click(rosa, ottavio, 1.0)
	_click(rosa, giulia, 0.0)
	rosa.relationship_with(&"ottavio").adjust_lasting(20.0, 0.0)
	for i in 10:
		Bonds.after_chat(rosa, ottavio, rng)
		Bonds.after_chat(rosa, giulia, rng)
	assert_true(Bonds.attraction(rosa, &"ottavio") > 10.0, "%.1f" % Bonds.attraction(rosa, &"ottavio"))
	assert_eq(Bonds.attraction(rosa, &"giulia"), 0.0, "senza intesa non nasce niente")


func test_a_grudge_cools_it_down() -> void:
	_click(rosa, ottavio)
	_love(rosa, ottavio, 30.0)
	rosa.relationship_with(&"ottavio").adjust_lasting(-80.0, 0.0)
	Bonds.after_chat(rosa, ottavio, rng)
	assert_true(Bonds.attraction(rosa, &"ottavio") < 30.0)


func test_a_crush_becomes_wanting_to_court() -> void:
	rosa.relationship_with(&"ottavio").adjust_lasting(20.0, 10.0)
	_love(rosa, ottavio, 60.0)
	assert_eq(Bonds.kind(rosa, &"ottavio"), Bonds.Kind.CRUSH)
	SocialIntentions.update(rosa, ctx)
	var held := rosa.intentions.toward(&"ottavio")
	assert_not_null(held)
	assert_eq(held.kind, Intention.COURT)


func test_courting_invites_for_the_evening() -> void:
	_love(rosa, ottavio, 60.0)
	rosa.relationship_with(&"ottavio").adjust_lasting(20.0, 10.0)
	SocialIntentions.update(rosa, ctx)
	var said := SocialIntentions.meet(rosa, ottavio, ctx.total_hours())
	assert_true(said.has(Intention.COURT), "lo invita")
	assert_true(rosa.agenda.entries.any(func(e: Dictionary) -> bool: return e.get("with", "") == "ottavio"))
	assert_true(ottavio.agenda.entries.any(func(e: Dictionary) -> bool: return e.get("with", "") == "rosa"))


func test_being_turned_down_cools_it() -> void:
	_love(rosa, ottavio, 60.0)
	rosa.relationship_with(&"ottavio").adjust_lasting(20.0, 10.0)
	ottavio.relationship_with(&"rosa").adjust_lasting(-60.0, 0.0)
	SocialIntentions.update(rosa, ctx)
	SocialIntentions.meet(rosa, ottavio, ctx.total_hours())
	assert_true(Bonds.attraction(rosa, &"ottavio") < 60.0)


func test_two_in_love_get_together_after_an_evening() -> void:
	_click(rosa, ottavio)
	_love(rosa, ottavio, 65.0)
	_love(ottavio, rosa, 65.0)
	Bonds.after_evening(rosa, ottavio, true, rng)
	Bonds.after_evening(ottavio, rosa, true, rng)
	assert_eq(Bonds.settle(rosa, ottavio, ctx.total_hours()), Bonds.TOGETHER)
	assert_eq(Bonds.kind(rosa, &"ottavio"), Bonds.Kind.COUPLE)
	assert_eq(Bonds.kind(ottavio, &"rosa"), Bonds.Kind.COUPLE)
	assert_eq(Bonds.partner_of(rosa), &"ottavio")
	assert_eq(Bonds.settle(rosa, ottavio, ctx.total_hours()), &"", "una volta sola")


func test_one_sided_love_is_let_down_after_a_few_evenings() -> void:
	_click(rosa, ottavio, 0.0)
	_love(rosa, ottavio, 80.0)
	for i in Bonds.EVENINGS_TO_CONFESS:
		assert_eq(Bonds.settle(rosa, ottavio, ctx.total_hours()), &"")
		Bonds.after_evening(rosa, ottavio, true, rng)
	_love(rosa, ottavio, 80.0)
	var mood := rosa.agent.mood_bonus
	assert_eq(Bonds.settle(rosa, ottavio, ctx.total_hours()), Bonds.LET_DOWN)
	assert_true(Bonds.attraction(rosa, &"ottavio") < 45.0)
	assert_true(rosa.agent.mood_bonus < mood)
	assert_true(rosa.memory.knows("ottavio|let_down|rosa"))


func test_someone_taken_does_not_pair_again() -> void:
	rosa.relationship_with(&"giulia").add_tag(Bonds.TAG_COUPLE)
	_love(rosa, ottavio, 90.0)
	_love(ottavio, rosa, 90.0)
	assert_eq(Bonds.settle(rosa, ottavio, ctx.total_hours()), &"")
	assert_true(Bonds.openness(rosa, &"ottavio") < Bonds.openness(ottavio, &"rosa") or Bonds.openness(rosa, &"ottavio") < 0.5)


func test_hearing_you_are_fancied_can_kindle_something() -> void:
	_click(rosa, ottavio)
	var m := Memory.new()
	m.subject = &"ottavio"
	m.verb = Bonds.VERB_FANCIES
	m.object = &"rosa"
	m.reliability = 0.8
	Bonds.on_heard(rosa, m, ctx.ages, rng)
	assert_true(Bonds.attraction(rosa, &"ottavio") > 5.0)
	var before := Bonds.attraction(giulia, &"ottavio")
	Bonds.on_heard(giulia, m, ctx.ages, rng)
	assert_eq(Bonds.attraction(giulia, &"ottavio"), before, "non parla di lei")


func test_the_player_can_play_matchmaker_with_an_invented_rumor() -> void:
	_click(rosa, ottavio)
	rosa.relationship_with(AgentState.PLAYER_ID).adjust_lasting(0.0, 100.0)
	var menu: DialogueMenu = load("res://data/dialogue/scelte_base.tres")
	var tpl: RumorTemplate = null
	for t in menu.invented_rumors:
		if t.verb == Bonds.VERB_FANCIES:
			tpl = t
	assert_not_null(tpl, "c'è la voce sul debole")
	var s := DialogueSession.start(rosa, ctx, [rosa.phrase_book] as Array[PhraseBook], menu, rng, {&"ottavio": "Ottavio"})
	var kindled := false
	for i in 12:
		rosa.memory.memories.clear()
		var m := s.invent(&"ottavio", tpl)
		assert_eq(m.object, &"rosa")
		s.hear_rumor(m, ctx, rng)
		kindled = kindled or Bonds.attraction(rosa, &"ottavio") > 0.0
	assert_true(kindled, "se ci crede, qualcosa si accende")


func test_jealousy_makes_a_rival_once() -> void:
	_love(giulia, ottavio, 70.0)
	var m := Memory.new()
	m.subject = &"rosa"
	m.verb = Bonds.VERB_TOGETHER
	m.object = &"ottavio"
	giulia.memory.add(m)
	var before := giulia.regard_for(&"rosa")
	Bonds.daily(giulia, 4)
	assert_true(giulia.regard_for(&"rosa") < before - 10.0, "Rosa le ha portato via Ottavio")
	var after: float = giulia.relationship_with(&"rosa").baseline_affection
	Bonds.daily(giulia, 5)
	assert_eq(giulia.relationship_with(&"rosa").baseline_affection, after, "ci resta male una volta sola")


func test_attraction_fades_without_meeting_but_not_for_couples() -> void:
	_love(rosa, ottavio, 30.0)
	_love(rosa, giulia, 80.0)
	rosa.relationship_with(&"giulia").add_tag(Bonds.TAG_COUPLE)
	rosa.relationship_with(&"giulia").adjust_lasting(30.0, 0.0)
	Bonds.daily(rosa, 4)
	Bonds.daily(rosa, 4)
	assert_eq(Bonds.attraction(rosa, &"ottavio"), 30.0 - Bonds.FADE_PER_DAY, "cala piano, una volta al giorno")
	assert_eq(Bonds.attraction(rosa, &"giulia"), 80.0)


func test_a_couple_breaks_up_when_regard_is_gone() -> void:
	for pair: Array in [[rosa, ottavio], [ottavio, rosa]]:
		(pair[0] as NpcMind).relationship_with((pair[1] as NpcMind).npc_id).add_tag(Bonds.TAG_COUPLE)
	rosa.relationship_with(&"ottavio").adjust_lasting(-90.0, 0.0)
	rosa.relationship_with(&"ottavio").affection = -60.0
	var dumped := Bonds.daily(rosa, 4)
	assert_eq(dumped, [&"ottavio"] as Array[StringName])
	assert_eq(Bonds.kind(rosa, &"ottavio"), Bonds.Kind.EX)
	var mood := ottavio.agent.mood_bonus
	Bonds.left(ottavio, &"rosa", ctx.total_hours())
	assert_eq(Bonds.kind(ottavio, &"rosa"), Bonds.Kind.EX)
	assert_true(ottavio.agent.mood_bonus < mood, "essere lasciati fa male")
	assert_true(ottavio.memory.knows("rosa|broke_up_with|ottavio"))


func test_friend_is_regard_and_trust() -> void:
	rosa.relationship_with(&"giulia").adjust_lasting(100.0, 100.0)
	rosa.relationship_with(&"giulia").affection = 60.0
	rosa.relationship_with(&"giulia").trust = 40.0
	assert_eq(Bonds.kind(rosa, &"giulia"), Bonds.Kind.FRIEND)
	assert_true(Bonds.lines(rosa, {&"giulia": "Giulia"}).has("amico di Giulia"))


func test_a_couple_is_told_to_the_player_and_a_crush_only_in_confidence() -> void:
	ottavio.relationship_with(&"rosa").add_tag(Bonds.TAG_COUPLE)
	var facts := WorldTalk.collect(ottavio, ctx, {&"rosa": "Rosa"})
	assert_true(facts.any(func(f: TalkFact) -> bool: return f.situation == &"mondo_legame_coppia" and f.values["chi"] == "Rosa"))
	_love(giulia, ottavio, 60.0)
	assert_false(WorldTalk.collect(giulia, ctx).any(func(f: TalkFact) -> bool: return f.situation == &"mondo_legame_cotta"), "a uno sconosciuto no")
	giulia.relationship_with(AgentState.PLAYER_ID).adjust_lasting(60.0, 0.0)
	giulia.relationship_with(AgentState.PLAYER_ID).affection = 50.0
	assert_true(WorldTalk.collect(giulia, ctx).any(func(f: TalkFact) -> bool: return f.situation == &"mondo_legame_cotta"), "a chi stima sì")


## Qui si provano i legami tra persone libere: niente famiglia né coppie di partenza
## (Rosa e Gigi, Ernesto e Ines: scheda 14).
func _free(m: NpcMind) -> void:
	m.family.clear()
	for id: StringName in m.relationships:
		var rel: Relationship = m.relationships[id]
		if rel.has_tag(Bonds.TAG_COUPLE):
			rel.tags.erase(Bonds.TAG_COUPLE)
			rel.attraction = 0.0


## Una mente con la sua famiglia (marito e moglie già in coppia), a differenza di _mind().
func _married(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	return m


func _flirt_memory(who: StringName, with: StringName) -> Memory:
	var m := Memory.new()
	m.subject = who
	m.verb = Bonds.VERB_FLIRTED
	m.object = with
	m.emotional_weight = 6.0
	return m


func test_a_jealous_husband_sulks_and_confronts_who_courts_his_wife() -> void:
	var ernesto := _married("ernesto")
	assert_eq(Bonds.partner_of(ernesto), &"ines", "partono sposati")
	ernesto.memory.add(_flirt_memory(AgentState.PLAYER_ID, &"ines"))
	var regard_player := ernesto.regard_for(AgentState.PLAYER_ID)
	var regard_wife := ernesto.regard_for(&"ines")
	var mood := ernesto.agent.mood_bonus
	Bonds.daily(ernesto, 4)
	assert_true(ernesto.relationship_with(AgentState.PLAYER_ID).has_tag(Bonds.TAG_RIVAL), "il forestiero è un rivale")
	assert_true(ernesto.regard_for(AgentState.PLAYER_ID) < MindMemory.GRUDGE, "ce l'ha con lui: %.0f" % ernesto.regard_for(AgentState.PLAYER_ID))
	assert_true(ernesto.regard_for(AgentState.PLAYER_ID) < regard_player)
	assert_true(ernesto.regard_for(&"ines") < regard_wife, "tiene il muso a Ines")
	assert_true(ernesto.agent.mood_bonus < mood)
	assert_true(ernesto.memory.knows("ines|made_jealous|ernesto"))
	assert_eq(Bonds.kind(ernesto, &"ines"), Bonds.Kind.COUPLE, "ma restano marito e moglie")
	assert_eq(SocialIntentions._want(ernesto, AgentState.PLAYER_ID, 4).get("kind"), Intention.TELL_OFF, "va a dirglielo in faccia")
	var after: float = ernesto.relationship_with(AgentState.PLAYER_ID).baseline_affection
	Bonds.daily(ernesto, 5)
	assert_eq(ernesto.relationship_with(AgentState.PLAYER_ID).baseline_affection, after, "una volta sola")
	assert_true(Array(Bonds.lines(ernesto)).any(func(l: String) -> bool: return l.begins_with("geloso di")), "si vede in F3")


func test_a_rumor_that_the_wife_fancies_another_makes_him_jealous_of_him() -> void:
	var ernesto := _married("ernesto")
	var m := Memory.new()
	m.subject = &"ines"
	m.verb = Bonds.VERB_FANCIES
	m.object = &"gigi"
	m.source = Memory.Source.HEARD
	m.reliability = 0.8
	ernesto.memory.add(m)
	assert_eq(Bonds.spouse_jealousy(ernesto, 80.0), [&"gigi"] as Array[StringName])


func test_a_calm_spouse_lets_it_go() -> void:
	var ines := _married("ines")
	ines.personality.impulsivity = 0.0
	ines.personality.traits.erase(&"geloso")
	ines.personality.traits.append(&"gentile")
	ines.memory.add(_flirt_memory(&"giulia", &"ernesto"))
	assert_true(Bonds.spouse_jealousy(ines, 80.0).is_empty(), "ci passa sopra")


func test_husband_and_wife_do_not_break_up_they_sulk() -> void:
	var ernesto := _married("ernesto")
	ernesto.relationship_with(&"ines").adjust_lasting(-90.0, 0.0)
	ernesto.relationship_with(&"ines").affection = -60.0
	assert_true(Bonds.daily(ernesto, 4).is_empty(), "non la lascia")
	assert_eq(Bonds.kind(ernesto, &"ines"), Bonds.Kind.COUPLE)
