extends TestCase
## Il carattere oltre i cinque assi (sim/character/): tratti, valori, gusti e la lenta
## deriva degli assi nel tempo.

const NPCS := ["ernesto", "rosa", "don_livio", "giulia", "ottavio"]


func _mind(traits: Array[StringName] = [], soc := 50.0) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = &"ernesto"
	m.personality = Personality.new()
	m.personality.sociability = soc
	m.personality.traits = traits
	m.drift = CharacterDrift.create(m.personality)
	return m


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float, at: float = 0.0) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.game_time = at
	return m


func _ctx(day: int, hour: float) -> WorldContext:
	var c := WorldContext.new()
	c.day = day
	c.hour = hour
	return c


func test_every_npc_has_known_traits_values_and_tastes() -> void:
	for id: String in NPCS:
		var def: NpcDefinition = load("res://data/npcs/%s.tres" % id)
		var p := def.personality
		assert_true(p.traits.size() >= 3, "%s ha almeno tre tratti" % id)
		for t in p.traits:
			assert_true(CharacterTraits.TRAITS.has(t), "%s: tratto sconosciuto %s" % [id, t])
		for v: Variant in p.values:
			assert_true(CharacterTraits.VALUES.has(StringName(v)), "%s: valore sconosciuto %s" % [id, v])
		assert_false(p.likes.is_empty(), "%s ha qualcosa che gli piace" % id)


func test_reserved_comes_from_the_trait_and_falls_back_on_sociability() -> void:
	assert_true(CharacterTraits.is_reserved(_mind([&"riservato"], 90.0).personality), "il tratto vince sulla socievolezza")
	assert_false(CharacterTraits.is_reserved(_mind([&"caloroso"], 20.0).personality), "con i tratti scritti decide il tratto")
	assert_true(CharacterTraits.is_reserved(_mind([], 20.0).personality), "senza tratti: socievolezza bassa")
	var ernesto := NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	assert_true(GoalTalk.is_reserved(ernesto), "Ernesto è riservato")
	assert_false(GoalTalk.is_reserved(rosa), "Rosa no")


func test_living_copy_does_not_share_lists_with_the_resource() -> void:
	var def: NpcDefinition = load("res://data/npcs/rosa.tres")
	var mind := NpcMind.from_definition(def)
	mind.personality.traits.append(&"ansioso")
	mind.personality.trust = 1.0
	assert_false(def.personality.traits.has(&"ansioso"), "la risorsa in data/ non cambia")
	assert_true(def.personality.trust > 1.0)


func test_proud_holds_grudges_longer_and_kind_forgives_sooner() -> void:
	var plain := MindMemory.forgiveness(_mind().personality)
	assert_true(MindMemory.forgiveness(_mind([&"orgoglioso"]).personality) < plain)
	assert_true(MindMemory.forgiveness(_mind([&"gentile"]).personality) > plain)


func test_values_weigh_on_wrongs() -> void:
	var greedy := _mind()
	greedy.personality.values = {&"soldi": 100.0}
	var detached := _mind()
	detached.personality.values = {&"soldi": 0.0}
	var neutral := _mind()
	for m: NpcMind in [greedy, detached, neutral]:
		m.memory.add(_fact(&"rosa", &"stole_from", &"ernesto", -40.0))
	var g := MindMemory.fresh(greedy, &"rosa")
	var d := MindMemory.fresh(detached, &"rosa")
	var n := MindMemory.fresh(neutral, &"rosa")
	assert_true(g < n and n < d, "chi tiene ai soldi se la lega di più: %.1f %.1f %.1f" % [g, n, d])


func test_loyal_takes_a_wrong_to_a_friend_personally() -> void:
	var loyal := _mind([&"leale"])
	var other := _mind([&"burbero"])
	for m: NpcMind in [loyal, other]:
		m.relationship_with(&"ottavio").adjust_lasting(50.0, 0.0)
		m.memory.add(_fact(&"giulia", &"insulted", &"ottavio", -40.0))
	assert_true(MindMemory.fresh(loyal, &"giulia") < MindMemory.fresh(other, &"giulia"), "il leale difende l'amico")


func test_warm_people_warm_up_faster_in_chat() -> void:
	var warm := _mind([&"caloroso"])
	var gruff := _mind([&"burbero"])
	for m: NpcMind in [warm, gruff]:
		m.satisfaction = 70.0
		PlayerTalk.gain_affection(m, 2.0, 1.0)
	assert_true(warm.affection_for(AgentState.PLAYER_ID) > gruff.affection_for(AgentState.PLAYER_ID))


func test_tastes_and_values_move_action_scores_and_are_neutral_otherwise() -> void:
	var a := NpcAction.new()
	a.id = &"intagliare"
	a.animation = &"intagliare"
	assert_eq(CharacterTraits.action_factor(Personality.new(), a), 1.0, "nessun gusto, nessun valore: neutro")
	var p := Personality.new()
	p.likes = [&"intagliare"]
	assert_true(CharacterTraits.action_factor(p, a) > 1.0)
	p.likes = []
	p.dislikes = [&"intagliare"]
	assert_true(CharacterTraits.action_factor(p, a) < 1.0)
	var mass := NpcAction.new()
	mass.id = &"messa"
	var believer := Personality.new()
	believer.values = {&"fede": 90.0}
	var sceptic := Personality.new()
	sceptic.values = {&"fede": 10.0}
	assert_true(CharacterTraits.action_factor(believer, mass) > CharacterTraits.action_factor(sceptic, mass))


func test_masking_comes_from_traits_or_from_a_cold_character() -> void:
	assert_true(CharacterTraits.masks_feelings(_mind([&"calcolatore"]).personality))
	assert_false(CharacterTraits.masks_feelings(_mind([&"caloroso"]).personality))
	var cold := _mind()
	cold.personality.morality = 20.0
	cold.personality.impulsivity = 20.0
	assert_true(CharacterTraits.masks_feelings(cold.personality))


func test_betrayals_slowly_lower_trust_kindness_raises_it() -> void:
	var m := _mind()
	m.drift.update(m, _ctx(1, 8.0))
	m.memory.add(_fact(&"rosa", &"lied_about", &"ernesto", -30.0, 10.0))
	m.memory.add(_fact(&"rosa", &"broke_promise", &"ernesto", -30.0, 12.0))
	m.drift.update(m, _ctx(2, 0.5))
	assert_almost(m.personality.trust, 50.0 - minf(-2.0 * CharacterDrift.BETRAYAL_TRUST, CharacterDrift.MAX_PER_DAY), 0.01, "due tradimenti in un giorno")
	var after := m.personality.trust
	assert_false(m.drift.history.is_empty(), "lo scrive nella storia")
	m.memory.add(_fact(&"giulia", &"helped", &"ernesto", 30.0, 30.0))
	m.drift.update(m, _ctx(3, 0.5))
	assert_true(m.personality.trust > after, "una gentilezza la fa risalire")


func test_drift_is_capped_per_day_and_in_total() -> void:
	var m := _mind()
	m.drift.update(m, _ctx(1, 8.0))
	for d in range(1, 60):
		for i in 5:
			m.memory.add(_fact(StringName("p%d_%d" % [d, i]), &"lied_about", &"ernesto", -30.0, d * 24.0 + i))
		m.drift.update(m, _ctx(d + 1, 0.5))
		assert_true(m.personality.trust >= 50.0 - CharacterDrift.MAX_PER_DAY * d - 0.01, "al massimo un punto al giorno")
	assert_almost(m.personality.trust, 50.0 - CharacterDrift.MAX_DRIFT, 0.01, "e mai oltre il tetto")


func test_hearsay_and_wrongs_to_others_do_not_change_character() -> void:
	var m := _mind()
	m.drift.update(m, _ctx(1, 8.0))
	m.memory.add(_fact(&"rosa", &"lied_about", &"giulia", -30.0, 10.0))
	var heard := _fact(&"rosa", &"lied_about", &"ernesto", -30.0, 11.0)
	heard.source = Memory.Source.HEARD
	m.memory.add(heard)
	m.drift.update(m, _ctx(2, 0.5))
	assert_eq(m.personality.trust, 50.0)


func test_gloomy_days_close_people_up() -> void:
	var m := _mind()
	m.drift.update(m, _ctx(1, 8.0))
	m.satisfaction = 15.0
	for i in 10:
		m.drift.update(m, _ctx(1, 9.0 + i))
	m.drift.update(m, _ctx(2, 0.5))
	assert_true(m.personality.sociability < 50.0)


func test_save_round_trip() -> void:
	var p := Personality.new()
	p.trust = 33.0
	p.traits = [&"orgoglioso"]
	p.values = {&"fede": 80.0}
	p.likes = [&"bosco"]
	p.dislikes = [&"osteria"]
	var back := Personality.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(back.to_dict(), p.to_dict())
	assert_true(back.has_trait(&"orgoglioso"))
	assert_eq(back.value_of(&"fede"), 80.0)
	var m := _mind()
	m.drift.update(m, _ctx(1, 8.0))
	m.memory.add(_fact(&"rosa", &"lied_about", &"ernesto", -30.0, 10.0))
	m.drift.update(m, _ctx(2, 0.5))
	var d := CharacterDrift.from_dict(JSON.parse_string(JSON.stringify(m.drift.to_dict())))
	assert_eq(d.to_dict(), m.drift.to_dict())
