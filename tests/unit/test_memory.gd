extends TestCase


func _fact() -> Memory:
	var m := Memory.new()
	m.subject = &"player"
	m.verb = &"took"
	m.object = &"lampada"
	m.place = &"stalla"
	m.emotional_weight = 40.0
	return m


func test_retold_marks_source_and_lowers_reliability() -> void:
	var told := _fact().retold(&"rosa", 0.0, seeded_rng())
	assert_eq(told.source, Memory.Source.HEARD)
	assert_eq(told.heard_from, &"rosa")
	assert_almost(told.reliability, 0.8)
	assert_eq(told.times_retold, 1)


func test_false_rumor_stays_false_when_retold() -> void:
	var lie := _fact()
	lie.is_true = false
	assert_false(lie.retold(&"rosa", 1.0, seeded_rng()).is_true)


func test_store_merges_same_fact() -> void:
	var store := MemoryStore.new()
	store.add(_fact().retold(&"rosa", 0.0, seeded_rng()))
	store.add(_fact())
	assert_eq(store.memories.size(), 1)
	assert_almost(store.memories[0].reliability, 1.0, 0.001, "tiene la versione più affidabile")


func test_emotional_memories_last_longer() -> void:
	var store := MemoryStore.new()
	var dull := _fact()
	dull.object = &"pane"
	dull.emotional_weight = 0.0
	var strong := _fact()
	strong.emotional_weight = 100.0
	store.add(dull)
	store.add(strong)
	store.decay(60.0)
	assert_false(store.knows(dull.key()), "il fatto banale è dimenticato")
	assert_true(store.knows(strong.key()), "il fatto emotivo resta")


func test_repeated_fact_counts_times_and_becomes_a_habit() -> void:
	var store := MemoryStore.new()
	for day in 6:
		var m := _fact()
		m.game_time = 24.0 * day
		store.add(m)
	assert_eq(store.memories.size(), 1, "un ricordo solo, non sei doppioni")
	assert_eq(store.memories[0].times, 6)
	assert_true(MemoryStore.is_habit(store.memories[0]), "sei volte: un'abitudine")
	var once := _fact()
	assert_true(MemoryStore.retain_hours(store.memories[0]) > MemoryStore.retain_hours(once), "un'abitudine si ricorda più a lungo")
	var back := Memory.from_dict(JSON.parse_string(JSON.stringify(store.memories[0].to_dict())))
	assert_eq(back.times, 6, "il conto si salva")


func test_retelling_the_same_episode_is_not_another_time() -> void:
	var store := MemoryStore.new()
	var seen := _fact()
	seen.game_time = 10.0
	store.add(seen)
	var told := _fact().retold(&"rosa", 0.0, seeded_rng())
	told.game_time = 10.0
	store.add(told)
	assert_eq(store.memories[0].times, 1, "sentirlo raccontare non lo fa succedere di nuovo")
