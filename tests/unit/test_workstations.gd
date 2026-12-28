extends TestCase
## Le postazioni delle attività (world/postazione.gd) sono nella scena del paese:
## l'NPC ci va, si gira verso −Z locale e fa l'animazione. Le genera
## tools/modelli/genera_paese.py dai punti["postazioni"] degli edifici.

const SCENE := "res://world/paese.tscn"


func _stations() -> Array[Dictionary]:
	var text := FileAccess.get_file_as_string(SCENE)
	var re := RegEx.create_from_string('\\[node name="([^"]+)" type="Marker3D" parent="Postazioni"\\]\\ntransform = [^\\n]+\\nscript = [^\\n]+\\nkind = &"([^"]+)"\\nplace_id = &"([^"]+)"')
	var out: Array[Dictionary] = []
	for m in re.search_all(text):
		out.append({"name": m.get_string(1), "kind": m.get_string(2), "place": m.get_string(3)})
	return out


func _count(stations: Array[Dictionary], kind: String, place: String) -> int:
	var n := 0
	for s in stations:
		if s.kind == kind and s.place == place:
			n += 1
	return n


func test_activity_stations_exist() -> void:
	var st := _stations()
	assert_eq(_count(st, "dietro_banco", "osteria"), 1, "Rosa serve dietro il banco")
	assert_eq(_count(st, "cucina", "osteria"), 1, "cucina dell'osteria")
	assert_eq(_count(st, "carte", "osteria"), 4, "quattro posti al tavolo delle carte")
	assert_eq(_count(st, "altare", "chiesa"), 1, "don Livio dietro l'altare")
	assert_eq(_count(st, "campana", "chiesa"), 1, "corda della campana")
	assert_eq(_count(st, "mungere", "stalla"), 1, "sgabello della stalla")
	for house: String in ["casa_ernesto", "casa_rosa", "casa_don_livio", "casa_giulia"]:
		assert_eq(_count(st, "cucina", house), 1, "fornelli in %s" % house)


func test_routine_stations_p2_exist() -> void:
	var st := _stations()
	assert_eq(_count(st, "zappare", "casa_ernesto"), 2, "due vialetti nell'orto di Ernesto")
	assert_eq(_count(st, "zappare", "casa_don_livio"), 1, "orto della canonica")
	assert_eq(_count(st, "spaccare_legna", "casa_ernesto"), 1, "ceppo davanti alla catasta")
	assert_eq(_count(st, "intagliare", "casa_ernesto"), 1, "banco da intaglio")
	assert_eq(_count(st, "leggere", "casa_don_livio"), 2, "breviario in panchina e a tavola")
	assert_eq(_count(st, "scrivere", "casa_giulia"), 1, "portatile di Giulia")
	assert_eq(_count(st, "fotografare", "casa_giulia"), 1, "treppiede dietro casa")
	assert_eq(_count(st, "posta", "fermata"), 1, "cassetta della posta alla fermata")
	assert_eq(_count(st, "banco_scuola", "municipio"), 2, "banco davanti alla maestra per Michele e Nino")
	for house: String in ["casa_ernesto", "casa_rosa", "casa_don_livio", "casa_giulia", "casa_ottavio"]:
		assert_eq(_count(st, "lavarsi", house), 1, "catino per lavarsi in %s" % house)


func test_toilets_exist() -> void:
	var st := _stations()
	for house: String in ["casa_ernesto", "casa_rosa", "casa_don_livio", "casa_giulia", "casa_ottavio"]:
		assert_eq(_count(st, "gabinetto", house), 1, "gabinetto in %s" % house)
	assert_eq(_count(st, "gabinetto", "osteria"), 1, "latrina dei clienti all'osteria")
	assert_eq(_count(st, "gabinetto", "stalla"), 1, "latrina di Ottavio vicino alla stalla")


func test_player_home_has_bed_tap_and_bucket() -> void:
	var text := FileAccess.get_file_as_string(SCENE)
	for node: String in ["materasso_casa_giocatore", "rubinetto_casa_giocatore", "secchio_casa_giocatore"]:
		assert_true(text.contains('[node name="%s' % node), "a casa tua c'è %s" % node)
	assert_true(text.contains("res://data/attivita/sciacquarsi.tres"), "al rubinetto ci si sciacqua anche")
	var bere: NpcAction = load("res://data/attivita/bere.tres")
	var sciacquarsi: NpcAction = load("res://data/attivita/sciacquarsi.tres")
	var a := AgentState.create(AgentState.PLAYER_ID)
	a.needs = NeedRules.player_needs()
	(a.needs[&"igiene"] as Need).value = 10.0
	assert_eq(NeedRules.choose(a, bere, sciacquarsi).id, &"sciacquarsi", "sporco più che assetato: ci si sciacqua")
	(a.needs[&"sete"] as Need).value = 5.0
	assert_eq(NeedRules.choose(a, bere, sciacquarsi).id, &"bere", "assetato: si beve")
	assert_eq(NeedRules.main_need(load("res://data/attivita/gabinetto.tres")), &"bagno")


func test_station_script_has_kind_and_place() -> void:
	var w := Workstation.new()
	w.kind = &"cucina"
	w.place_id = &"casa_rosa"
	assert_true(w.is_free(), "una postazione nuova è libera")
	w.occupant = Node3D.new()
	assert_false(w.is_free(), "occupata")
	w.occupant.free()
	w.free()


## I tre posti che mancavano (controllo della vita degli abitanti, 28/12/2026): le bustine
## si pesano al banco della sacrestia, Tóni munge sullo sgabello al pascolo, e alla fermata
## c'è una panchina vera su cui Bill si siede.
func test_missing_spots_of_daily_life_exist() -> void:
	var st := _stations()
	assert_eq(_count(st, "bustine", "chiesa"), 1, "banco della sacrestia")
	assert_eq(_count(st, "mungere", "alpeggio"), 1, "sgabello al pascolo")
	var text := FileAccess.get_file_as_string(SCENE)
	var re := RegEx.create_from_string('parent="Sedili"\\]\\ntransform = [^\\n]+\\nscript = [^\\n]+\\nplace_id = &"fermata"')
	assert_eq(re.search_all(text).size(), 2, "due posti sulla panchina della fermata")
	var station := &""
	for a in (load("res://data/npcs/don_livio.tres") as NpcDefinition).actions:
		if a.id == &"pesare_bustine":
			station = a.station
	assert_eq(station, &"bustine", "le bustine si pesano alla postazione della sacrestia")
