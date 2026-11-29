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
