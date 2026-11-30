extends TestCase
## I ricordi diventano un giudizio (sim/mind_memory.gd): giudizio fresco, stima,
## perdono secondo il carattere, residuo nel rapporto di fondo.

var mind: NpcMind


func _init() -> void:
	mind = NpcMind.new()
	mind.npc_id = &"ernesto"
	mind.personality = Personality.new()


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	return m


func _days(n: float) -> void:
	for i in int(n * 24.0):
		MindMemory.fade(mind, 1.0)


func test_a_wrong_lowers_regard_for_days_then_fades() -> void:
	mind.relationship_with(&"rosa").adjust_lasting(20.0, 0.0)
	assert_eq(mind.regard_for(&"rosa"), mind.affection_for(&"rosa"), "senza ricordi la stima è l'affetto")
	mind.memory.add(_fact(&"rosa", &"insulted", &"ernesto", -40.0))
	var angry := mind.regard_for(&"rosa")
	assert_true(angry < mind.affection_for(&"rosa") - 15.0, "un insulto fresco pesa: %.1f" % angry)
	_days(2.0)
	var later := mind.regard_for(&"rosa")
	assert_true(later > angry and later < mind.affection_for(&"rosa") - 5.0, "dopo due giorni brucia meno ma brucia: %.1f" % later)
	_days(10.0)
	assert_eq(MindMemory.fresh(mind, &"rosa"), 0.0, "dopo dieci giorni è passata")


func test_what_was_done_to_me_counts_more_than_to_others() -> void:
	mind.memory.add(_fact(&"rosa", &"stole_from", &"ernesto", -60.0))
	mind.memory.add(_fact(&"giulia", &"stole_from", &"ottavio", -60.0))
	assert_true(MindMemory.fresh(mind, &"rosa") < MindMemory.fresh(mind, &"giulia"))
	assert_true(MindMemory.fresh(mind, &"giulia") < 0.0, "ma un ladro resta un ladro")


func test_hearsay_counts_less_and_depends_on_who_tells() -> void:
	mind.memory.add(_fact(&"rosa", &"stole", &"lampada", -60.0))
	var seen := MindMemory.fresh(mind, &"rosa")
	var rng := seeded_rng()
	var told := _fact(&"giulia", &"stole", &"lampada", -60.0).retold(&"ottavio", 0.0, rng)
	mind.memory.add(told)
	var heard := MindMemory.fresh(mind, &"giulia")
	assert_true(heard < 0.0 and heard > seen * 0.5, "sentito dire pesa meno di metà: %.1f contro %.1f" % [heard, seen])
	mind.relationship_with(&"ottavio").adjust(0.0, -80.0)
	assert_true(MindMemory.fresh(mind, &"giulia") > heard, "e ancora meno se non crede a chi lo racconta")


func test_troubles_of_others_are_not_held_against_them() -> void:
	mind.memory.add(_fact(&"rosa", &"gave_up_on", &"cena_sabato", -30.0))
	mind.memory.add(_fact(&"ernesto", &"insulted", &"rosa", -40.0))
	assert_eq(MindMemory.fresh(mind, &"rosa"), 0.0, "un obiettivo fallito fa pena, non antipatia")
	assert_eq(MindMemory.fresh(mind, &"ernesto"), 0.0, "e non giudica sé stesso")
	assert_true(MindMemory.judged_people(mind).is_empty())


func test_a_kindness_makes_up_for_a_wrong() -> void:
	mind.memory.add(_fact(&"player", &"insulted", &"ernesto", -40.0))
	var before := mind.regard_for(&"player")
	mind.memory.add(_fact(&"player", &"gave", &"legna", 30.0))
	assert_true(mind.regard_for(&"player") > before)
	assert_eq(MindMemory.reasons(mind, &"player")[0].verb, &"insulted", "il motivo che pesa di più viene per primo")


func test_strong_memories_leave_a_mark_when_forgotten_small_ones_do_not() -> void:
	mind.memory.add(_fact(&"rosa", &"stole_from", &"ernesto", -60.0))
	mind.memory.add(_fact(&"giulia", &"asked_about", &"miniera", -5.0))
	mind.memory.add(_fact(LockRules.SOMEONE, &"forced_lock", &"porta", -60.0))
	_days(40.0)
	assert_true(mind.memory.memories.is_empty(), "dopo quaranta giorni non ricorda più i fatti")
	for r: Relationship in mind.relationships.values():
		r.drift_to_baseline(100.0)
	assert_true(mind.affection_for(&"rosa") < -8.0, "ma Rosa non gli piace più: %.1f" % mind.affection_for(&"rosa"))
	assert_eq(mind.affection_for(&"giulia"), 0.0, "una curiosità si dimentica del tutto")
	assert_false(mind.relationships.has(LockRules.SOMEONE), "e non ce l'ha con 'qualcuno'")


func test_character_decides_how_fast_a_grudge_fades() -> void:
	var grudging := Personality.new()
	grudging.morality = 20.0
	grudging.trust = 15.0
	grudging.sociability = 20.0
	var kind := Personality.new()
	kind.morality = 90.0
	kind.trust = 85.0
	kind.sociability = 70.0
	assert_true(MindMemory.forgiveness(kind) > 1.0 and MindMemory.forgiveness(grudging) < 1.0)
	var left: Array[float] = []
	for p: Personality in [grudging, kind]:
		mind = NpcMind.new()
		mind.npc_id = &"ernesto"
		mind.personality = p
		mind.memory.add(_fact(&"rosa", &"insulted", &"ernesto", -40.0))
		mind.memory.add(_fact(&"rosa", &"gave", &"torta", 40.0))
		_days(3.0)
		left.append(MindMemory.contribution(mind, mind.memory.memories[0]))
		assert_almost(mind.memory.memories[1].salience, 1.0 - MemoryStore.SALIENCE_DECAY_PER_HOUR * 72.0 / 2.6, 0.01, "i ricordi belli sbiadiscono uguale per tutti")
	assert_true(left[0] < left[1], "chi rimugina dopo tre giorni ce l'ha ancora di più: %.1f contro %.1f" % [left[0], left[1]])
