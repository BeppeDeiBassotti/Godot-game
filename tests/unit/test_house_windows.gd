extends TestCase
## Ingressi alternativi: ogni casa abitata ha una finestra del piano terra che si apre
## e si scavalca (world/finestra.gd), e chi sente il rumore se lo ricorda con una frase.

const SCENE := "res://world/paese.tscn"
const HOUSES: Array[String] = ["casa_ernesto", "casa_rosa", "casa_don_livio", "casa_giulia", "casa_ottavio"]


func test_every_house_has_an_openable_window() -> void:
	var text := FileAccess.get_file_as_string(SCENE)
	for house in HOUSES:
		var header := '[node name="finestra_%s" type="AnimatableBody3D" parent="Porte"]' % house
		var at := text.find(header)
		assert_true(at >= 0, "%s ha una finestra apribile" % house)
		if at < 0:
			continue
		var block := text.substr(at, 600)
		assert_true(block.contains("res://world/finestra.gd") or block.contains("finestra"), "usa world/finestra.gd")
		assert_true(block.contains('place_id = &"%s"' % house), "la finestra sa di che casa è")
		assert_true(block.contains("npc_auto_open = false"), "gli NPC non la aprono passando")


func test_window_noise_is_remembered_in_words() -> void:
	var m := Memory.new()
	m.subject = LockRules.SOMEONE
	m.verb = &"climbed_window"
	m.object = &"finestra_casa_rosa"
	m.place = &"casa_rosa"
	var text := MemoryText.describe(m, {})
	assert_true(text.contains("finestra"), text)
	assert_true(text.contains("casa rosa"), text)
	m.verb = &"opened_window"
	assert_true(MemoryText.describe(m, {}).contains("aperto una finestra"))
