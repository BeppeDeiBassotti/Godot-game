extends TestCase
## Gli edifici dei nuovi abitanti (scheda 14, N1) sono nella scena del paese, ognuno
## con il suo luogo, la finestra che si apre (ingresso alternativo), il bagno e le
## postazioni del mestiere. Li genera tools/modelli/genera_paese.py da edifici_paese.py.

const SCENE := "res://world/paese.tscn"
const BUILDINGS: Array[String] = ["municipio", "negozio", "caserma", "ambulatorio", "casa_maestra", "baita_margaro"]
## Chi abita sopra la bottega: lavabo, gabinetto e cucina di sopra sono della sua casa.
const HOME_ABOVE := {"municipio": "casa_aldo", "negozio": "casa_pina", "ambulatorio": "casa_ettore", "caserma": "casa_cuccurullo"}


func _text() -> String:
	return FileAccess.get_file_as_string(SCENE)


func _count_stations(text: String, kind: String, place: String) -> int:
	var re := RegEx.create_from_string('parent="Postazioni"\\]\\ntransform = [^\\n]+\\nscript = [^\\n]+\\nkind = &"%s"\\nplace_id = &"%s"' % [kind, place])
	return re.search_all(text).size()


## Le postazioni di casa di un edificio: le sue, o quelle della casa di sopra se ci abita qualcuno.
func _home_stations(text: String, kind: String, building: String) -> int:
	return _count_stations(text, kind, building) + _count_stations(text, kind, HOME_ABOVE.get(building, "-"))


func test_every_building_is_placed_with_its_place() -> void:
	var text := _text()
	for b in BUILDINGS:
		assert_true(text.contains('[node name="%s" parent="Navigazione/Case"' % b), "%s è nel paese" % b)
		assert_true(text.contains('[node name="%s" type="Marker3D" parent="Luoghi"]' % b), "%s ha il suo luogo" % b)


func test_every_building_has_an_alternative_entrance_and_a_toilet() -> void:
	var text := _text()
	for b in BUILDINGS:
		assert_true(text.contains('[node name="finestra_%s" type="AnimatableBody3D" parent="Porte"]' % b), "%s ha la finestra che si apre" % b)
		assert_eq(_home_stations(text, "gabinetto", b), 1, "%s ha il gabinetto" % b)


func test_trade_stations_exist() -> void:
	var text := _text()
	assert_eq(_count_stations(text, "insegnare", "municipio"), 1, "lavagna della scuoletta")
	assert_eq(_count_stations(text, "timbrare", "municipio"), 1, "scrivania del sindaco")
	assert_eq(_count_stations(text, "dietro_banco", "negozio"), 1, "banco del negozio")
	assert_eq(_count_stations(text, "scrivere", "caserma"), 1, "scrivania dell'appuntato")
	assert_eq(_count_stations(text, "visitare", "ambulatorio"), 1, "lettino del medico")
	assert_eq(_count_stations(text, "caseificare", "baita_margaro"), 1, "caldaia del formaggio")
	for b: String in ["municipio", "negozio", "caserma", "ambulatorio", "casa_maestra", "baita_margaro"]:
		assert_eq(_home_stations(text, "cucina", b), 1, "%s ha dove cucinare" % b)


func test_flats_above_shops_belong_to_who_lives_there() -> void:
	var text := _text()
	for b: String in HOME_ABOVE:
		for kind: String in ["lavarsi", "gabinetto", "cucina"]:
			assert_eq(_count_stations(text, kind, HOME_ABOVE[b]), 1, "%s: %s di sopra è di %s" % [b, kind, HOME_ABOVE[b]])
			assert_eq(_count_stations(text, kind, b), 0, "%s: niente %s della bottega" % [b, kind])


func test_the_cell_has_a_barred_door() -> void:
	var text := _text()
	var at := text.find('[node name="cella_caserma" type="AnimatableBody3D" parent="Porte"]')
	assert_true(at >= 0, "la cella della caserma ha la sua porta")
	assert_true(text.contains("porte/caserma_1.glb"), "con l'anta a sbarre")


func test_shops_and_offices_are_open_homes_are_not() -> void:
	var text := _text()
	for b: String in ["municipio", "ambulatorio", "caserma"]:
		var at := text.find('[node name="porta_%s" type="AnimatableBody3D"' % b)
		assert_true(at >= 0 and text.substr(at, 500).contains("start_open = true"), "%s è aperto" % b)
	# le botteghe si aprono da sole solo quando c'è chi ci lavora (ShopRules)
	for b: String in ["negozio", "osteria"]:
		var at := text.find('[node name="porta_%s" type="AnimatableBody3D"' % b)
		var door := text.substr(at, 500)
		assert_true(at >= 0 and door.contains('shop_id = &"%s"' % b) and not door.contains("start_open = true"), "%s è una bottega" % b)
	for b: String in ["casa_maestra", "baita_margaro"]:
		var at := text.find('[node name="porta_%s" type="AnimatableBody3D"' % b)
		assert_true(at >= 0 and not text.substr(at, 500).contains("start_open = true"), "%s è accostata" % b)
