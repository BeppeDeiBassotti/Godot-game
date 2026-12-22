extends TestCase
## Le stanze (sim/world/room_info.gd, room_map.gd) e chi ci può stare
## (sim/property/room_rules.gd): scheda 20.

const ERNESTO: NpcDefinition = preload("res://data/npcs/ernesto.tres")
const ROSA: NpcDefinition = preload("res://data/npcs/rosa.tres")
const P := AgentState.PLAYER_ID
const A := RoomInfo.Access
const V := RoomRules.Verdict
const E := RoomRules.Event

## Mezzogiorno e le due di notte del secondo giorno (ore di gioco totali).
const NOON := 36.0
const NIGHT := 26.0


## Una casa di prova a due piani, larga 6 e profonda 7, con l'orto di fianco.
func _house() -> RoomMap:
	var m := RoomMap.new()
	m.add(RoomInfo.create(&"e_cucina", &"casa_ernesto", &"cucina", A.GUESTS, AABB(Vector3(-3, 0, -3.5), Vector3(6, 2.6, 7)), &"ernesto", &"casa_ernesto"))
	m.add(RoomInfo.create(&"e_cantina", &"casa_ernesto", &"cantina", A.FORBIDDEN, AABB(Vector3(-3, 0, -3.5), Vector3(1.2, 2.0, 3)), &"ernesto", &"casa_ernesto"))
	m.add(RoomInfo.create(&"e_camera", &"casa_ernesto", &"camera", A.PRIVATE, AABB(Vector3(-3, 2.8, -3.5), Vector3(6, 2.2, 7)), &"ernesto", &"casa_ernesto"))
	m.add(RoomInfo.create(&"e_bagno", &"casa_ernesto", &"bagno", A.PRIVATE, AABB(Vector3(1.5, 2.8, 1.5), Vector3(1.5, 2.2, 2)), &"ernesto", &"casa_ernesto"))
	m.add(RoomInfo.create(&"e_orto", &"casa_ernesto", &"orto", A.OPEN, AABB(Vector3(3, -0.5, -3), Vector3(4, 3, 5)), &"ernesto", &"casa_ernesto"))
	return m


func _home() -> Household:
	var h := Household.create(&"casa_ernesto", &"ernesto", Household.KeyHabit.ALWAYS_LOCKED, &"cassapanca")
	h.add_member(&"ines")
	return h


func _shop() -> RoomInfo:
	var r := RoomInfo.create(&"negozio_sala", &"negozio", &"bottega", A.PUBLIC, AABB(Vector3(-3, 0, -3), Vector3(6, 2.6, 6)), &"pina", &"negozio")
	r.open_hour = 7.5
	r.close_hour = 19.5
	return r


# --- la pianta -------------------------------------------------------------

func test_room_from_position() -> void:
	var m := _house()
	assert_eq(m.room_at(Vector3(1, 0, 0)).id, &"e_cucina")
	assert_eq(m.room_at(Vector3(1, 2.8, 0)).id, &"e_camera", "al piano di sopra")
	assert_eq(m.room_at(Vector3(5, 0, 0)).id, &"e_orto")
	assert_true(m.room_at(Vector3(20, 0, 0)) == null, "per strada non c'è nessuna stanza")


func test_smaller_room_wins_inside_a_bigger_one() -> void:
	var m := _house()
	assert_eq(m.room_at(Vector3(2, 2.8, 2)).id, &"e_bagno", "il bagno dentro la camera")
	assert_eq(m.room_at(Vector3(-2.5, 0, -2)).id, &"e_cantina", "il sottoscala dentro la cucina")


func test_rooms_follow_the_building() -> void:
	var m := _house()
	# la casa a (40, 0, 10), girata di un quarto di giro
	var where := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(40, 0, 10))
	m.set_frame(&"casa_ernesto", where)
	assert_true(m.room_at(Vector3(1, 0, 0)) == null, "lì adesso non c'è più")
	assert_eq(m.room_at(where * Vector3(1, 0, 0)).id, &"e_cucina")
	assert_eq(m.room_at(where * Vector3(5, 0, 0)).id, &"e_orto")
	assert_true(m.center_of(&"e_cucina").distance_to(Vector3(40, 0, 10)) < 0.01, "il centro della cucina nel mondo")


func test_data_round_trip_and_check() -> void:
	var m := _house()
	(m.room(&"e_camera") as RoomInfo).keepers = [&"ines"] as Array[StringName]
	(m.room(&"e_camera") as RoomInfo).label = "camera di Ernesto e Ines"
	var text := JSON.stringify(m.to_data())
	var n := RoomMap.new()
	assert_eq(n.load_data(JSON.parse_string(text)), 5)
	var c: RoomInfo = n.room(&"e_camera")
	assert_eq(c.access, A.PRIVATE)
	assert_eq(c.keepers, [&"ines"] as Array[StringName])
	assert_eq(c.title(), "camera di Ernesto e Ines")
	assert_true(c.box.is_equal_approx(AABB(Vector3(-3, 2.8, -3.5), Vector3(6, 2.2, 7))))
	assert_true((n.room(&"e_orto") as RoomInfo).outdoor)
	assert_eq(n.rooms_of_house(&"casa_ernesto").size(), 5)
	assert_eq(n.check().size(), 0, "la casa di prova non ha difetti: %s" % [n.check()])


func test_check_finds_generator_mistakes() -> void:
	var m := _house()
	# una stanza che ne taglia un'altra a metà, e una riservata senza padrone
	m.add(RoomInfo.create(&"e_tinello", &"casa_ernesto", &"tinello", A.GUESTS, AABB(Vector3(0, 0, -5), Vector3(5, 2.6, 4)), &"ernesto"))
	m.add(RoomInfo.create(&"x_camera", &"casa_x", &"camera", A.PRIVATE, AABB(Vector3.ZERO, Vector3.ONE)))
	var problems := "\n".join(m.check())
	assert_true(problems.contains("si sovrappongono"), problems)
	assert_true(problems.contains("x_camera: riservata ma senza padrone"), problems)


func test_newer_format_is_not_read() -> void:
	var m := RoomMap.new()
	assert_eq(m.load_data({"format": RoomMap.FORMAT + 1, "rooms": [{"id": "a"}]}), 0)


# --- cosa vuol dire "in casa" ----------------------------------------------

func test_only_between_the_walls_is_in_the_house() -> void:
	var m := _house()
	assert_true(RoomRules.is_in_house(m.room(&"e_cucina"), NOON))
	assert_false(RoomRules.is_in_house(m.room(&"e_orto"), NOON), "l'orto non è casa (utente, 05/12)")
	assert_false(RoomRules.is_in_house(m.room(&"e_orto"), NIGHT), "nemmeno di notte")
	assert_false(RoomRules.is_in_house(null, NOON))
	assert_eq(RoomRules.verdict(NpcMind.from_definition(ERNESTO), P, m.room(&"e_orto"), NIGHT), V.FREE)


func test_shop_is_public_when_open_and_private_when_shut() -> void:
	var shop := _shop()
	var pina := NpcMind.from_definition(ROSA)  # una mente qualsiasi fa da padrona
	assert_eq(RoomRules.verdict(pina, P, shop, NOON), V.FREE)
	assert_false(RoomRules.is_in_house(shop, NOON))
	assert_eq(RoomRules.verdict(pina, P, shop, NIGHT), V.INTRUDER, "di notte è chiuso")
	assert_eq(RoomRules.verdict(pina, P, shop, NOON, null, false), V.INTRUDER, "in orario ma senza nessuno al banco")
	assert_true(RoomRules.is_in_house(shop, NIGHT))
	shop.owner_id = &""
	assert_eq(RoomRules.verdict(pina, P, shop, NIGHT), V.FREE, "un posto di nessuno resta di tutti")


# --- chi può stare dove ----------------------------------------------------

func test_stranger_guest_and_friend_in_the_kitchen() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	var kitchen: RoomInfo = m.room(&"e_cucina")
	assert_eq(RoomRules.verdict(e, P, kitchen, NOON), V.INTRUDER)
	VisitRules.invite(e, P, NOON)
	assert_eq(RoomRules.verdict(e, P, kitchen, NOON + 1.0), V.GUEST)
	assert_eq(RoomRules.verdict(e, P, kitchen, NOON + VisitRules.GUEST_HOURS + 1.0), V.INTRUDER, "l'invito è scaduto")
	e.relationship_with(P).trust = VisitRules.WELCOME_TRUST
	assert_eq(RoomRules.verdict(e, P, kitchen, NOON + 6.0), V.WELCOME, "di casa per fiducia")


func test_guest_in_the_bedroom_is_out_of_bounds() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	VisitRules.invite(e, P, NOON)
	var bedroom: RoomInfo = m.room(&"e_camera")
	assert_eq(RoomRules.verdict(e, P, bedroom, NOON), V.OUT_OF_BOUNDS)
	e.relationship_with(P).trust = RoomRules.PRIVATE_GUEST_TRUST
	assert_eq(RoomRules.verdict(e, P, bedroom, NOON), V.GUEST, "un ospite fidato può")
	e.guests.clear()
	assert_eq(RoomRules.verdict(e, P, bedroom, NOON), V.INTRUDER, "senza invito no")
	e.relationship_with(P).trust = RoomRules.PRIVATE_TRUST
	assert_eq(RoomRules.verdict(e, P, bedroom, NOON), V.WELCOME)


func test_at_night_the_kitchen_counts_as_private() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	VisitRules.invite(e, P, NIGHT - 1.0)
	var kitchen: RoomInfo = m.room(&"e_cucina")
	assert_eq(RoomRules.effective_access(kitchen, NIGHT), A.PRIVATE)
	assert_eq(RoomRules.verdict(e, P, kitchen, NIGHT), V.GUEST, "invitato di sera, in cucina resta un ospite")
	assert_eq(RoomRules.verdict(e, P, m.room(&"e_camera"), NIGHT), V.OUT_OF_BOUNDS, "in camera no")
	assert_true(RoomRules.is_serious(V.INTRUDER, kitchen, NIGHT))
	assert_false(RoomRules.is_serious(V.INTRUDER, kitchen, NOON))


func test_family_is_at_home_everywhere_but_the_forbidden_room() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	var home := _home()
	assert_eq(RoomRules.verdict(e, &"ines", m.room(&"e_camera"), NIGHT, home), V.WELCOME)
	assert_eq(RoomRules.verdict(e, &"ines", m.room(&"e_cantina"), NOON, home), V.FORBIDDEN, "in cantina nemmeno la moglie")
	assert_eq(RoomRules.verdict(e, &"ernesto", m.room(&"e_cantina"), NOON, home), V.WELCOME)
	(m.room(&"e_cantina") as RoomInfo).keepers = [&"don_livio"] as Array[StringName]
	assert_eq(RoomRules.verdict(e, &"don_livio", m.room(&"e_cantina"), NOON, home), V.WELCOME, "chi ha il permesso")
	e.relationship_with(P).trust = 100.0
	assert_eq(RoomRules.verdict(e, P, m.room(&"e_cantina"), NOON, home), V.FORBIDDEN, "la fiducia non basta")


func test_someone_he_is_angry_with_is_never_welcome() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	VisitRules.invite(e, P, NOON)
	Hostility.raise(e.relationship_with(P), Hostility.Level.WARNING)
	assert_eq(RoomRules.verdict(e, P, m.room(&"e_cucina"), NOON), V.INTRUDER)


func test_it_works_between_villagers_too() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	assert_eq(RoomRules.verdict(e, &"bill", m.room(&"e_cucina"), NOON, _home()), V.INTRUDER)


func test_opening_furniture_needs_more_trust_than_standing_there() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	var home := _home()
	VisitRules.invite(e, P, NOON)
	assert_false(RoomRules.may_open(e, P, m.room(&"e_cucina"), NOON, home), "ospite sì, ma la credenza no")
	e.relationship_with(P).trust = RoomRules.OPEN_GUESTS_TRUST
	assert_true(RoomRules.may_open(e, P, m.room(&"e_cucina"), NOON, home))
	assert_false(RoomRules.may_open(e, P, m.room(&"e_camera"), NOON, home), "il comodino vuole di più")
	assert_true(RoomRules.may_open(e, &"ines", m.room(&"e_camera"), NOON, home), "chi è di casa apre")
	assert_false(RoomRules.may_open(e, &"ines", m.room(&"e_cantina"), NOON, home))


# --- cosa fa il padrone ----------------------------------------------------

## Fa passare `hours` ore a passi di un secondo vero e raccoglie gli eventi.
func _watch(e: NpcMind, w: RoomWatch, room: RoomInfo, from: float, hours: float, seen := true, alert := 1.0) -> Array:
	var out: Array = []
	var dt := 1.0 / 150.0
	var t := from
	while t < from + hours:
		var v := RoomRules.verdict(e, P, room, t)
		var ev := RoomRules.step(e, P, w, v, room, seen, dt, t, alert)
		if ev != E.NONE:
			out.append(ev)
		t += dt
	return out


func test_guest_out_of_bounds_is_sent_back_step_by_step() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	VisitRules.invite(e, P, NOON)
	var w := RoomWatch.new()
	var events := _watch(e, w, m.room(&"e_camera"), NOON, 1.0)
	assert_eq(events, [E.REDIRECT, E.ASK, E.ORDER_OUT, E.OFFENSE], "ogni gradino una volta, in ordine")
	assert_eq(w.stage, RoomRules.Stage.OFFENDED)
	assert_eq(w.room_id, &"e_camera")
	assert_true(e.relationship_with(P).suspicion > 0.0, "chiedere lascia un sospetto")
	assert_eq(e.hostility_toward(P), Hostility.Level.SUSPICIOUS, "ti tiene d'occhio, niente di più: il resto lo fa l'intrusione")


func test_leaving_when_told_avoids_the_offense() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	VisitRules.invite(e, P, NOON)
	var w := RoomWatch.new()
	var at := RoomRules.thresholds(V.OUT_OF_BOUNDS, m.room(&"e_camera"), NOON, RoomRules.patience(e, P))
	var events := _watch(e, w, m.room(&"e_camera"), NOON, at[1] + 0.01)
	assert_eq(events, [E.REDIRECT, E.ASK])
	# torna in cucina: lì è un ospite, il conto cala
	events = _watch(e, w, m.room(&"e_cucina"), NOON + 0.2, 0.5)
	assert_eq(events, [])
	assert_almost(w.hours, 0.0, 0.001)
	assert_eq(e.hostility_toward(P), Hostility.Level.NONE)
	# dopo qualche ora senza rivederlo fuori posto si riparte da capo
	RoomRules.step(e, P, w, V.GUEST, m.room(&"e_cucina"), true, 0.01, NOON + 0.2 + RoomRules.FORGET_HOURS + 0.1)
	assert_eq(w.stage, RoomRules.Stage.NONE)


func test_unseen_nothing_happens() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	var w := RoomWatch.new()
	assert_eq(_watch(e, w, m.room(&"e_camera"), NOON, 1.0, false), [], "se non ti vede non succede niente")
	assert_eq(_watch(e, w, m.room(&"e_cantina"), NOON, 1.0, false), [])


func test_intruder_is_asked_first_by_day_and_thrown_out_at_night() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	var w := RoomWatch.new()
	var by_day := _watch(e, w, m.room(&"e_cucina"), NOON, 1.0)
	assert_eq(by_day, [E.ASK, E.ORDER_OUT, E.OFFENSE], "di giorno prima chiede: c'è modo di spiegarsi")
	assert_eq(RoomRules.situation(E.ASK, V.INTRUDER), &"intruso")
	var e2 := NpcMind.from_definition(ERNESTO)
	var by_night := _watch(e2, RoomWatch.new(), m.room(&"e_cucina"), NIGHT, 1.0)
	assert_eq(by_night, [E.ORDER_OUT, E.OFFENSE], "di notte niente domande")


func test_forbidden_room_is_an_offense_at_first_sight() -> void:
	var m := _house()
	var e := NpcMind.from_definition(ERNESTO)
	VisitRules.invite(e, P, NOON)
	var w := RoomWatch.new()
	var v := RoomRules.verdict(e, P, m.room(&"e_cantina"), NOON)
	assert_eq(RoomRules.step(e, P, w, v, m.room(&"e_cantina"), true, 1.0 / 150.0, NOON), E.OFFENSE)
	assert_eq(RoomRules.situation(E.OFFENSE, v), &"stanza_proibita")
	assert_eq(RoomRules.offense_verb(v), RoomRules.VERB_FORBIDDEN)
	assert_true(RoomRules.anger_extra(v, m.room(&"e_cantina"), NOON) > RoomRules.anger_extra(V.INTRUDER, m.room(&"e_camera"), NOON))
	assert_true(RoomRules.anger_extra(V.INTRUDER, m.room(&"e_camera"), NOON) > RoomRules.anger_extra(V.INTRUDER, m.room(&"e_cucina"), NOON))


func test_patience_depends_on_character_regard_history_and_alert() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	var rosa := NpcMind.from_definition(ROSA)
	assert_true(RoomRules.patience(rosa, P) > RoomRules.patience(ernesto, P), "Rosa aspetta più di Ernesto")
	var base := RoomRules.patience(ernesto, P)
	ernesto.relationship_with(P).intrusions = 1
	assert_almost(RoomRules.patience(ernesto, P), base * RoomRules.REPEAT_PATIENCE, 0.001, "con un recidivo si fa in fretta")
	assert_almost(RoomRules.patience(ernesto, P, 0.5), base * RoomRules.REPEAT_PATIENCE * 0.5, 0.001, "in allerta ancora meno")
	# con meno pazienza l'intrusione scatta prima
	var m := _house()
	var calm := RoomRules.thresholds(V.OUT_OF_BOUNDS, m.room(&"e_camera"), NOON, 1.0)
	var tense := RoomRules.thresholds(V.OUT_OF_BOUNDS, m.room(&"e_camera"), NOON, 0.4)
	assert_true(tense[3] < calm[3])


func test_every_event_has_a_fallback_line() -> void:
	for ev: int in [E.REDIRECT, E.ASK, E.ORDER_OUT, E.OFFENSE]:
		for v: int in [V.OUT_OF_BOUNDS, V.INTRUDER, V.FORBIDDEN]:
			var id := RoomRules.situation(ev as RoomRules.Event, v as RoomRules.Verdict)
			assert_true(RoomRules.fallback_line(id) != "", "manca la battuta di ripiego per %s" % id)


func test_watch_round_trip() -> void:
	var w := RoomWatch.new()
	w.room_id = &"e_camera"
	w.hours = 0.12
	w.stage = RoomRules.Stage.ASKED
	w.seen_hour = 36.5
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.to_dict()))
	assert_eq(d["stage"], "ASKED", "lo stadio si salva per nome")
	var x := RoomWatch.from_dict(d)
	assert_eq(x.room_id, &"e_camera")
	assert_eq(x.stage, RoomRules.Stage.ASKED)
	assert_almost(x.hours, 0.12)
	assert_almost(x.seen_hour, 36.5)
	assert_eq(RoomWatch.from_dict({}).stage, RoomRules.Stage.NONE, "un salvataggio vecchio")


func test_describe_for_debug() -> void:
	var m := _house()
	var text := RoomRules.describe(m.room(&"e_cucina"), V.GUEST, NOON)
	assert_true(text.contains("cucina") and text.contains("ospite"), text)
	assert_eq(RoomRules.describe(null, V.FREE, NOON), "all'aperto")


## Il file vero scritto da genera_paese.py: si legge, non ha difetti e dice le cose
## decise nella scheda 20 (la cantina di Ernesto solo sua, la camera di Michele).
func test_real_rooms_file_loads_clean() -> void:
	var f := FileAccess.open("res://data/terreno/stanze.json", FileAccess.READ)
	assert_not_null(f, "manca data/terreno/stanze.json")
	var d: Variant = JSON.parse_string(f.get_as_text())
	assert_true(d is Dictionary, "stanze.json non è un oggetto JSON")
	var m := RoomMap.new()
	assert_true(m.load_data(d) > 30, "troppe poche stanze")
	assert_eq(Array(m.check()), [], "difetti in stanze.json")
	var cantina := m.room(&"casa_ernesto_cantina")
	assert_eq(cantina.access, A.FORBIDDEN)
	assert_true(cantina.keepers.has(&"ernesto"))
	var michele := m.room(&"casa_ernesto_retro")
	assert_eq(michele.label, "camera di Michele")
	assert_true(michele.keepers.has(&"michele"))
	assert_eq(m.room(&"osteria_latrina").access, A.PUBLIC)
	assert_eq(m.room(&"casa_ottavio_latrina").access, A.PUBLIC, "la latrina sta fuori dai muri: non è entrare in casa")
	assert_eq(m.room(&"chiesa_navata").owner_id, &"", "la chiesa non è casa di nessuno")
	assert_eq(m.room(&"casa_giocatore_davanti").owner_id, P)
	assert_eq(m.room(&"municipio_archivio").access, A.PRIVATE)
	assert_eq(m.room(&"municipio_aula").access, A.PUBLIC)
	assert_eq(m.room(&"municipio_cucina").place_id, &"casa_aldo", "di sopra è casa di Aldo")
	# senza trasformazioni le coordinate sono quelle della casa: in cucina e in camera
	assert_eq(m.room_at(Vector3(1.0, 0.0, 2.0)) != null, true)
	for r: RoomInfo in m.rooms_of(&"casa_rosa"):
		assert_eq(r.place_id, &"casa_rosa")
		assert_true(r.storey == 0 or r.storey == 1, "%s: piano strano" % r.id)


## Il cliente che dalla bottega aperta si infila nel retro è fuori posto, non un ladro
## entrato di nascosto; a bottega chiusa, di sopra, o con chi ce l'ha con lui, sì.
func test_customer_strays_into_the_back() -> void:
	var rosa := NpcMind.from_definition(ROSA)
	var back := RoomInfo.create(&"negozio_dietro", &"negozio", &"retro", A.PRIVATE, AABB(Vector3.ZERO, Vector3.ONE), &"rosa", &"negozio")
	assert_eq(RoomRules.from_counter(rosa, P, V.INTRUDER, back, true), V.OUT_OF_BOUNDS)
	assert_eq(RoomRules.from_counter(rosa, P, V.INTRUDER, back, false), V.INTRUDER, "a bottega chiusa")
	assert_eq(RoomRules.from_counter(rosa, P, V.WELCOME, back, true), V.WELCOME)
	back.storey = 1
	assert_eq(RoomRules.from_counter(rosa, P, V.INTRUDER, back, true), V.INTRUDER, "di sopra è casa")
	back.storey = 0
	Hostility.raise(rosa.relationship_with(P), Hostility.Level.HOSTILE)
	assert_eq(RoomRules.from_counter(rosa, P, V.INTRUDER, back, true), V.INTRUDER, "con chi ce l'ha già con lui")


## Chi è stato avvertito e resta è un intruso anche se era un ospite.
func test_warned_guest_becomes_an_intruder() -> void:
	var ernesto := NpcMind.from_definition(ERNESTO)
	ernesto.guests[P] = NOON + 2.0
	assert_eq(VisitRules.on_intruder(ernesto, P, NOON), VisitRules.Intrusion.GUEST)
	assert_eq(VisitRules.on_intruder(ernesto, P, NOON, RoomRules.ANGER_GUESTS, true), VisitRules.Intrusion.ALARMED)
	assert_eq(ernesto.relationship_with(P).intrusions, 1)


func test_room_watch_is_saved_with_awareness() -> void:
	var aw := Awareness.create(P)
	aw.room_watch.room_id = &"casa_ernesto_dietro"
	aw.room_watch.hours = 0.15
	aw.room_watch.stage = RoomRules.Stage.ORDERED
	aw.room_watch.seen_hour = NOON
	var back := Awareness.from_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(aw.to_dict()))))
	assert_eq(back.room_watch.room_id, &"casa_ernesto_dietro")
	assert_eq(back.room_watch.stage, RoomRules.Stage.ORDERED as int)
	assert_almost(back.room_watch.hours, 0.15, 0.001)
	assert_eq(Awareness.from_dict({"target": "player"}).room_watch.stage, 0, "un salvataggio vecchio si carica")


func test_new_room_facts_are_graded() -> void:
	assert_eq(Offense.GRADES[RoomRules.VERB_SNOOPED], Offense.Grade.ODD)
	assert_eq(Offense.GRADES[RoomRules.VERB_FORBIDDEN], Offense.Grade.NUISANCE)
