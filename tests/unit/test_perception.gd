extends TestCase
## Percezione degli NPC: luce, vista, udito, misuratore di attenzione e
## "sa che sei in casa" (sim/perception/).


func test_daylight_follows_the_sun() -> void:
	assert_almost(PerceptionRules.daylight(12.0), 1.0, 0.001, "mezzogiorno")
	assert_almost(PerceptionRules.daylight(0.0), PerceptionRules.NIGHT_LIGHT, 0.001, "mezzanotte")
	assert_true(PerceptionRules.daylight(7.0) < PerceptionRules.daylight(10.0), "il mattino schiarisce")


func test_lamps_light_up_a_house_at_night() -> void:
	var dark := PerceptionRules.light_at(23.0, true, false)
	var lit := PerceptionRules.light_at(23.0, true, true)
	assert_true(lit > dark * 5.0, "con le luci accese si vede")
	assert_true(PerceptionRules.light_at(12.0, true, false) < PerceptionRules.light_at(12.0, false, false), "dentro c'è meno luce")


func test_sight_needs_cone_light_and_no_walls() -> void:
	assert_true(PerceptionRules.sight(5.0, 10.0, 1.0, false, false) > 0.5, "davanti, di giorno")
	assert_eq(PerceptionRules.sight(5.0, 120.0, 1.0, false, false), 0.0, "alle spalle non vede")
	assert_eq(PerceptionRules.sight(5.0, 10.0, 1.0, false, true), 0.0, "un muro in mezzo")
	assert_eq(PerceptionRules.sight(5.0, 10.0, PerceptionRules.NIGHT_LIGHT, false, false), 0.0, "di notte a 5 m non vede")
	var side := PerceptionRules.sight(3.0, 50.0, 1.0, false, false)
	var front := PerceptionRules.sight(3.0, 10.0, 1.0, false, false)
	assert_true(side > 0.0 and side < front, "con la coda dell'occhio vede meno")


func test_crouching_hides_better() -> void:
	var standing := PerceptionRules.sight(7.0, 0.0, 1.0, false, false)
	var crouched := PerceptionRules.sight(7.0, 0.0, 1.0, true, false)
	assert_true(crouched < standing, "accovacciato si vede meno")
	assert_eq(PerceptionRules.sight(10.0, 0.0, 1.0, true, false), 0.0, "accovacciato a 10 m non ti vede")


func test_hearing_depends_on_noise_and_sleep() -> void:
	assert_true(PerceptionRules.hearing(4.0, 1.0, false) > 0.5, "corsa vicina")
	assert_eq(PerceptionRules.hearing(4.0, 0.2, false), 0.0, "accovacciato a 4 m non si sente")
	assert_eq(PerceptionRules.hearing(4.0, 0.0, false), 0.0, "fermo non fa rumore")
	assert_true(PerceptionRules.hearing(3.0, 1.0, true) < PerceptionRules.hearing(3.0, 1.0, false), "chi dorme sente meno")


func test_awareness_rises_with_sight_and_fades() -> void:
	var a := Awareness.create(AgentState.PLAYER_ID)
	var became := false
	for i in 120:  # due secondi reali guardandoti bene
		became = a.update(1.0, 0.0, 1.0 / 3600.0, 0.0) or became
	assert_true(became and a.detected, "dopo un po' ti vede")
	assert_eq(a.state(), Awareness.State.DETECTED)
	for i in 600:
		a.update(0.0, 0.0, 1.0 / 3600.0, 0.0)
	assert_eq(a.state(), Awareness.State.UNAWARE, "senza vederti si calma")


func test_hearing_alone_only_makes_suspicious() -> void:
	var a := Awareness.create(AgentState.PLAYER_ID)
	for i in 1000:
		a.update(0.0, 1.0, 1.0 / 3600.0, 0.0)
	assert_false(a.detected, "col solo udito non ti vede")
	assert_eq(a.state(), Awareness.State.SUSPICIOUS, "ma si insospettisce")


func test_knows_you_are_in_his_house_until_you_leave() -> void:
	var a := Awareness.create(AgentState.PLAYER_ID)
	a.alert(1.0)
	a.update(1.0, 0.0, 0.01, 10.0, &"ernesto", &"ernesto")
	assert_eq(a.known_in_house, &"ernesto", "ti ha visto in casa sua")
	# Anche se non ti vede più, finché resti dentro lo sa.
	a.update(0.0, 0.0, 0.5, 10.5, &"ernesto", &"ernesto")
	assert_eq(a.known_in_house, &"ernesto")
	a.update(0.0, 0.0, 0.01, 10.6, &"", &"ernesto")
	assert_eq(a.known_in_house, &"", "uscito di casa")
	# Visto in casa d'altri: non conta come "casa sua".
	a.alert(1.0)
	a.update(1.0, 0.0, 0.01, 11.0, &"rosa", &"ernesto")
	assert_eq(a.known_in_house, &"")


func test_house_owner_from_position() -> void:
	var places := {
		&"casa_ernesto": PlaceInfo.create(&"casa_ernesto", Vector3(0, 0, 0), [], 0.0, 24.0, &"ernesto"),
		&"piazzetta": PlaceInfo.create(&"piazzetta", Vector3(3, 0, 0)),
	}
	assert_eq(PerceptionRules.house_owner_at(Vector3(2, 0, 1), places, true), &"ernesto")
	assert_eq(PerceptionRules.house_owner_at(Vector3(2, 0, 1), places, false), &"", "all'aperto non è in casa")
	assert_eq(PerceptionRules.house_owner_at(Vector3(20, 0, 0), places, true), &"", "troppo lontano")


func test_shop_floor_is_not_the_home_upstairs() -> void:
	# le misure del negozio vero: il bancone a terra, la camera di Nino sopra
	var places := {
		&"negozio": PlaceInfo.create(&"negozio", Vector3(7.61, 0, 24.62), [&"spesa", &"bottega"] as Array[StringName], 7.5, 19.5),
		&"casa_pina": PlaceInfo.create(&"casa_pina", Vector3(9.57, 2.9, 28.96), [&"casa"] as Array[StringName], 0.0, 24.0, &"pina"),
		&"letto_nino": PlaceInfo.create(&"letto_nino", Vector3(6.19, 2.9, 24.64), [&"letto"] as Array[StringName], 0.0, 24.0, &"nino"),
	}
	var counter := Vector3(7.0, 0, 25.5)
	assert_eq(PerceptionRules.house_owner_at(counter, places, true, 10.0), &"", "a negozio aperto il cliente non è in casa d'altri")
	assert_eq(PerceptionRules.house_owner_at(counter, places, true, 24.0 * 3 + 10.0), &"", "l'ora è quella del giorno")
	assert_eq(PerceptionRules.house_owner_at(counter, places, true, 23.0), &"nino", "a negozio chiuso sì")
	assert_eq(PerceptionRules.house_owner_at(Vector3(6.5, 2.9, 25.0), places, true, 10.0), &"nino", "di sopra è casa loro anche di giorno")
	assert_eq(PerceptionRules.house_owner_at(Vector3(9.0, 2.9, 28.0), places, true, 10.0), &"pina")
	# un piano senza luoghi (una cantina) resta della casa che ha sopra
	var house := {&"casa_ernesto": PlaceInfo.create(&"casa_ernesto", Vector3(0, 0, 0), [], 0.0, 24.0, &"ernesto")}
	assert_eq(PerceptionRules.house_owner_at(Vector3(1, -2.6, 0), house, true, 10.0), &"ernesto")


func test_under_the_eaves_is_not_indoors() -> void:
	# misurato nel paese: fuori dalla finestra di Giulia, sotto la gronda, 3-4 muri su 8;
	# dentro le case 5-8 (la sala dell'osteria 5)
	assert_false(PerceptionRules.is_indoor(true, 4), "sotto la gronda, muri da una parte sola")
	assert_true(PerceptionRules.is_indoor(true, 5), "una stanza grande ha muri quasi ovunque")
	assert_true(PerceptionRules.is_indoor(true, 8))
	assert_false(PerceptionRules.is_indoor(false, 8), "senza soffitto è all'aperto")


func test_awareness_round_trip() -> void:
	var a := Awareness.create(&"player")
	a.level = 0.7
	a.known_in_house = &"rosa"
	var b := Awareness.from_dict(a.to_dict())
	assert_almost(b.level, 0.7)
	assert_eq(b.known_in_house, &"rosa")


func test_witness_must_be_looking_now() -> void:
	# Chi ti ha scoperto resta "scoperto" per qualche secondo dopo che sei sparito, e
	# finché ti sente: ma per fare da testimone deve averti sotto gli occhi.
	var a := Awareness.create(AgentState.PLAYER_ID)
	a.detected = true
	assert_true(a.watching(10.0), "vista mai misurata (prove, partita caricata): vale scoperto")
	a.update(1.0, 0.0, 0.01, 10.0)
	assert_true(a.detected)
	assert_true(a.watching(10.0), "ti guarda adesso")
	# sparisci dietro un muro ma ti sente ancora: resta scoperto, non è più testimone
	a.update(0.0, 0.5, 0.001, 10.001)
	assert_true(a.detected)
	assert_true(a.watching(10.001), "un attimo fa ti vedeva ancora")
	a.update(0.0, 0.5, 0.02, 10.021)
	assert_true(a.detected, "finché ti sente sa che ci sei")
	assert_false(a.watching(10.021), "ma quello che fai adesso non lo vede")
	assert_true(a.watching(), "senza l'ora vale scoperto, come prima")
