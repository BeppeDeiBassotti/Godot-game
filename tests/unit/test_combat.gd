extends TestCase
## Rissa, primo passo (sim/combat/): zone e danni dei pugni, a terra invece che
## morti, reazioni secondo il carattere (Assault) e conseguenze sui rapporti.


func _mind(id: StringName) -> NpcMind:
	var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
	return NpcMind.from_definition(def)


func test_zone_from_height() -> void:
	assert_eq(CombatRules.zone_at(1.7, 1.8), CombatRules.Zone.HEAD, "in alto è la testa")
	assert_eq(CombatRules.zone_at(1.2, 1.8), CombatRules.Zone.TORSO, "a metà è il busto")
	assert_eq(CombatRules.zone_at(0.4, 1.8), CombatRules.Zone.LIMB, "in basso sono le gambe")


func test_fists_use_the_table_weapons_their_damage() -> void:
	assert_eq(CombatRules.damage_for(CombatRules.FIST, CombatRules.Zone.HEAD, 0.0), CombatRules.FIST_DAMAGE[CombatRules.Zone.HEAD])
	assert_true(CombatRules.damage_for(CombatRules.FIST, CombatRules.Zone.HEAD, 0.0) > CombatRules.damage_for(CombatRules.FIST, CombatRules.Zone.TORSO, 0.0), "un pugno in faccia fa più male")
	assert_almost(CombatRules.damage_for(&"randello", CombatRules.Zone.HEAD, 10.0), 20.0, 0.001, "un'arma in testa vale doppio")
	assert_almost(CombatRules.damage_for(&"cinghiale", CombatRules.Zone.LIMB, 20.0), 12.0, 0.001, "la carica di un animale sulle gambe")


func test_enough_punches_knock_down_but_never_kill() -> void:
	var c := AgentCondition.new()
	var down := false
	var punches := 0
	while not down and punches < 50:
		down = c.take_damage(CombatRules.FIST_DAMAGE[CombatRules.Zone.HEAD], 10.0, &"player", CombatRules.KNOCKOUT_HOURS) == CombatRules.Outcome.KNOCKED_OUT
		punches += 1
	assert_true(down, "alla fine va a terra")
	assert_true(punches >= 5 and punches <= 10, "servono un po' di pugni (%d)" % punches)
	assert_false(c.is_dead(), "un pugno non uccide")
	assert_true(c.is_knocked_out(10.5), "resta a terra")
	assert_eq(c.knocked_out_by, &"player")
	assert_eq(c.take_damage(50.0, 10.5, &"player", 1.0), CombatRules.Outcome.NONE, "chi è a terra non si prende altri pugni")
	c.update(10.0 + CombatRules.KNOCKOUT_HOURS + 0.1)
	assert_false(c.is_knocked_out(11.2), "poi si rialza")
	assert_true(c.health >= CombatRules.WAKE_HEALTH, "con un po' di salute")


func test_characters_react_by_temper() -> void:
	# Stesso colpo, salute piena, nessun rancore: il carattere decide.
	var expected := {
		&"ernesto": Hostility.Level.ATTACKING,
		&"giulia": Hostility.Level.ATTACKING,
		&"ottavio": Hostility.Level.ATTACKING,
		&"rosa": Hostility.Level.HOSTILE,
		&"don_livio": Hostility.Level.FLEEING,
	}
	for id: StringName in expected:
		var m := _mind(id)
		assert_eq(Assault.reaction(m.personality, 0.0, 100.0, false), expected[id], String(id))


func test_low_health_or_a_gun_makes_anyone_run() -> void:
	var ernesto := _mind(&"ernesto")
	assert_eq(Assault.reaction(ernesto.personality, 0.0, 20.0, false), Hostility.Level.FLEEING, "ferito scappa")
	assert_eq(Assault.reaction(ernesto.personality, 0.0, 100.0, true), Hostility.Level.FLEEING, "contro una pistola scappa")


func test_a_grudge_gives_courage() -> void:
	var rosa := _mind(&"rosa")
	assert_true(Assault.courage(rosa.personality, -60.0, 100.0, false) > Assault.courage(rosa.personality, 0.0, 100.0, false))


func test_being_hit_hurts_the_relationship_and_starts_a_fight() -> void:
	var ernesto := _mind(&"ernesto")
	var before := ernesto.regard_for(AgentState.PLAYER_ID)
	var level := Assault.on_hit(ernesto, AgentState.PLAYER_ID, false)
	assert_eq(level, Hostility.Level.ATTACKING, "Ernesto risponde")
	assert_eq(ernesto.hostility_toward(AgentState.PLAYER_ID), Hostility.Level.ATTACKING)
	assert_true(ernesto.relationships[AgentState.PLAYER_ID].has_tag(Assault.TAG))
	var fact := Memory.new()
	fact.subject = AgentState.PLAYER_ID
	fact.verb = Assault.VERB_HIT
	fact.object = &"ernesto"
	fact.emotional_weight = Assault.HIT_WEIGHT
	ernesto.memory.add(fact)
	assert_true(ernesto.regard_for(AgentState.PLAYER_ID) < before - 40.0, "la stima crolla (%.0f)" % ernesto.regard_for(AgentState.PLAYER_ID))
	assert_true(Hostility.refuses_talk(ernesto.hostility_toward(AgentState.PLAYER_ID)), "non ti parla")


func test_the_fight_cools_down_but_the_grudge_stays() -> void:
	var ernesto := _mind(&"ernesto")
	Assault.on_hit(ernesto, AgentState.PLAYER_ID, false)
	var rel: Relationship = ernesto.relationships[AgentState.PLAYER_ID]
	Hostility.tick(rel, 1.5)
	assert_eq(rel.hostility, Hostility.Level.HOSTILE, "dopo un'ora smette di menare ma resta ostile")
	Hostility.tick(rel, 48.0)
	assert_eq(rel.hostility, Hostility.Level.NONE, "col tempo si calma")
	assert_true(rel.baseline_affection < 0.0, "ma il segno resta")


func test_knocking_the_attacker_down_stops_the_beating() -> void:
	var ernesto := _mind(&"ernesto")
	Assault.on_hit(ernesto, AgentState.PLAYER_ID, false)
	Assault.on_down(ernesto, AgentState.PLAYER_ID)
	assert_eq(ernesto.hostility_toward(AgentState.PLAYER_ID), Hostility.Level.HOSTILE)


func test_witnesses_defend_friends_or_run() -> void:
	var giulia := _mind(&"giulia")
	giulia.relationship_with(&"ernesto").adjust_lasting(60.0, 40.0)
	assert_eq(Assault.on_witness(giulia, AgentState.PLAYER_ID, &"ernesto", false), Hostility.Level.ATTACKING, "Giulia difende l'amico")
	var livio := _mind(&"don_livio")
	livio.relationship_with(&"ernesto").adjust_lasting(60.0, 40.0)
	assert_eq(Assault.on_witness(livio, AgentState.PLAYER_ID, &"ernesto", false), Hostility.Level.FLEEING, "Don Livio scappa a chiamare gente")
	var rosa := _mind(&"rosa")
	rosa.relationship_with(&"ernesto").adjust_lasting(-40.0, 0.0)
	assert_eq(Assault.on_witness(rosa, AgentState.PLAYER_ID, &"ernesto", false), Hostility.Level.WARNING, "per uno che non sopporta si limita ad avvertire")
	assert_true(rosa.trust_for(AgentState.PLAYER_ID) < 0.0, "ma si fida meno di te")


func test_fleeing_beats_fighting_and_levels_rise() -> void:
	var rel := Relationship.new()
	Assault.set_level(rel, Hostility.Level.ATTACKING)
	Assault.set_level(rel, Hostility.Level.WARNING)
	assert_eq(rel.hostility, Hostility.Level.ATTACKING, "non scende per un colpo nuovo")
	Assault.set_level(rel, Hostility.Level.FLEEING)
	assert_eq(rel.hostility, Hostility.Level.FLEEING, "la paura vince")


func test_a_knocked_out_mind_does_nothing() -> void:
	var ernesto := _mind(&"ernesto")
	var ctx := WorldContext.new()
	ernesto.tick(0.1, ctx)
	ernesto.agent.condition.take_damage(500.0, ctx.total_hours(), AgentState.PLAYER_ID, 1.0)
	ernesto.tick(0.1, ctx)
	assert_true(ernesto.is_knocked_out(), "a terra")


func test_the_fact_has_words_and_weight() -> void:
	assert_true(MindMemory.JUDGED.has(Assault.VERB_HIT) and MindMemory.JUDGED.has(Assault.VERB_KNOCKED_OUT), "pesa nella stima")
	assert_true(MemoryText.VERBS.has(Assault.VERB_HIT) and MemoryText.VERBS.has(Assault.VERB_KNOCKED_OUT), "si può raccontare")
	assert_true(Mortality.fact_weight(CombatRules.Outcome.KNOCKED_OUT) < Mortality.fact_weight(CombatRules.Outcome.HURT), "lasciare a terra è peggio")


func test_no_one_keeps_beating_someone_who_is_down() -> void:
	# Due abitanti in rissa tra loro: quando uno va a terra, l'altro smette.
	var ottavio := _mind(&"ottavio")
	var giulia := _mind(&"giulia")
	Assault.set_level(ottavio.relationship_with(&"giulia"), Hostility.Level.ATTACKING)
	Assault.set_level(giulia.relationship_with(&"ottavio"), Hostility.Level.ATTACKING)
	Assault.on_down(ottavio, &"giulia")
	Assault.on_down(giulia, &"giulia")
	assert_eq(ottavio.hostility_toward(&"giulia"), Hostility.Level.HOSTILE, "chi l'ha messa a terra smette di menare")
	assert_eq(giulia.hostility_toward(&"ottavio"), Hostility.Level.ATTACKING, "chi è a terra non cambia idea su chi l'ha picchiato")


func test_a_hit_spoils_the_mood() -> void:
	var ernesto := _mind(&"ernesto")
	ernesto.satisfaction = 70.0
	Assault.mood_after_hit(ernesto, Hostility.Level.ATTACKING, 10.0)
	assert_eq(MoodRules.state(ernesto, 10.5), MoodRules.ANGRY, "chi risponde è arrabbiato")
	assert_true(ernesto.satisfaction < 55.0, "l'umore cala subito (%.0f)" % ernesto.satisfaction)
	assert_eq(MoodRules.word(ernesto, 10.5), "arrabbiato")
	var rosa := _mind(&"rosa")
	Assault.mood_after_hit(rosa, Hostility.Level.FLEEING, 10.0)
	assert_eq(MoodRules.state(rosa, 11.0), MoodRules.SHAKEN, "chi scappa resta scosso")
	assert_eq(MoodRules.state(rosa, 10.0 + Assault.SHAKEN_HOURS + 0.1), &"" if rosa.satisfaction >= MoodRules.ANGRY_BELOW else MoodRules.ANGRY, "poi passa")


func test_who_fled_lets_you_come_near_slowly_after_a_while() -> void:
	var rel := Relationship.new()
	rel.hostility = Hostility.Level.FLEEING
	rel.hostility_hours_left = Hostility.DURATION_HOURS[Hostility.Level.FLEEING]
	assert_true(Assault.keeps_fleeing(rel, false, false), "appena colpito scappa sempre")
	rel.hostility_hours_left -= 0.5
	assert_false(Assault.keeps_fleeing(rel, false, false), "dopo, se vieni piano a mani vuote, ti lascia parlare")
	assert_true(Assault.keeps_fleeing(rel, true, false), "con un'arma in mano no")
	assert_true(Assault.keeps_fleeing(rel, false, true), "di corsa no")
