extends TestCase
## Scheda dell'NPC nella modalità debug (ui/npc_card.gd).


func _need(id: StringName, value: float) -> Need:
	var n := Need.new()
	n.id = id
	n.value = value
	return n


func _mind(needs: Array[Need]) -> NpcMind:
	var def := NpcDefinition.new()
	def.id = &"test"
	def.display_name = "Test Prova"
	def.personality = Personality.new()
	def.needs = needs
	return NpcMind.from_definition(def)


func test_bar_has_fixed_length() -> void:
	assert_eq(NpcCard.bar(70.0), "███████░░░")
	assert_eq(NpcCard.bar(0.0), "░░░░░░░░░░")
	assert_eq(NpcCard.bar(150.0), "██████████")


func test_thought_names_lowest_need() -> void:
	var mind := _mind([_need(&"fame", 20.0), _need(&"sete", 10.0), _need(&"energia", 90.0)])
	assert_eq(NpcCard.thought(mind), "ha sete")


func test_thought_falls_back_to_mood() -> void:
	var mind := _mind([_need(&"fame", 90.0)])
	mind.agent.satisfaction = 80.0
	assert_eq(NpcCard.thought(mind), "è contento")


func test_reasons_sorted_by_score() -> void:
	var mind := _mind([_need(&"fame", 50.0)])
	mind.last_scores = {&"dormire": 0.2, &"mangiare": 0.9, &"bere": 0.5, &"messa": 0.1}
	assert_eq(NpcCard.reasons(mind, 3), "mangiare 0.90, bere 0.50, dormire 0.20")


func test_detailed_card_lists_needs_and_opinion() -> void:
	var mind := _mind([_need(&"fame", 30.0), _need(&"energia", 80.0)])
	var lines: PackedStringArray = []
	NpcCard.detailed(lines, mind, &"casa_test", {})
	var text := "\n".join(lines)
	assert_true(text.contains("Test Prova"), text)
	assert_true(text.contains("(ora a casa test)"), text)
	assert_true(text.contains("███░░░░░░░ fame"), text)
	assert_true(text.contains("di te: non ti conosce ancora"), text)
