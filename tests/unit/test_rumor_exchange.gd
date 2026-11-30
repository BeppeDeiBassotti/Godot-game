extends TestCase


func _mind(id: StringName, sociability: float) -> NpcMind:
	var m := NpcMind.new()
	m.npc_id = id
	m.personality = Personality.new()
	m.personality.sociability = sociability
	return m


func test_player_lie_travels_and_gets_weaker() -> void:
	var rng := seeded_rng()
	var rosa := _mind(&"rosa", 100.0)
	var ernesto := _mind(&"ernesto", 100.0)
	ernesto.relationship_with(&"rosa").trust = 100.0

	# Il giocatore racconta a Rosa una voce falsa.
	var lie := Memory.new()
	lie.subject = &"ottavio"
	lie.verb = &"stole"
	lie.object = &"offerte"
	lie.emotional_weight = 60.0
	lie.is_true = false
	rosa.memory.add(lie.retold(&"player", 0.0, rng))

	RumorExchange.exchange(rosa, ernesto, rng)

	var heard := ernesto.memory.find_by_key(lie.key())
	assert_not_null(heard, "la voce è arrivata a Ernesto")
	if heard == null:
		return
	assert_eq(heard.heard_from, &"rosa")
	assert_false(heard.is_true, "resta falsa")
	assert_true(heard.reliability < rosa.memory.find_by_key(lie.key()).reliability, "più debole a ogni passaggio")


func test_unsocial_npc_keeps_quiet() -> void:
	var rng := seeded_rng()
	var ernesto := _mind(&"ernesto", 0.0)
	var giulia := _mind(&"giulia", 50.0)
	var m := Memory.new()
	m.subject = &"ernesto"
	m.verb = &"went_to"
	m.object = &"miniera"
	ernesto.memory.add(m)
	assert_eq(RumorExchange.tell(ernesto, giulia, rng), null)


func test_reading_trust_does_not_create_a_relationship() -> void:
	# D8: chi ascolta una voce legge la fiducia nella fonte senza creare la relazione.
	var rng := seeded_rng()
	var rosa := _mind(&"rosa", 100.0)
	var ernesto := _mind(&"ernesto", 100.0)
	var fact := Memory.new()
	fact.subject = &"ottavio"
	fact.verb = &"stole"
	fact.object = &"offerte"
	fact.emotional_weight = 60.0
	rosa.memory.add(fact)
	assert_not_null(RumorExchange.tell(rosa, ernesto, rng), "Rosa racconta")
	assert_false(ernesto.relationships.has(&"rosa"), "ascoltare non crea la relazione")
	assert_almost(ernesto.trust_for(&"rosa"), 0.0)
	assert_false(ernesto.relationships.has(&"rosa"), "nemmeno leggere la fiducia")
	ernesto.relationship_with(&"rosa").trust = 40.0
	assert_almost(ernesto.trust_for(&"rosa"), 40.0)
