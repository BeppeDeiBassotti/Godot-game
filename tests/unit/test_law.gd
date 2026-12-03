extends TestCase
## La legge (scheda 15, sim/law/): l'appuntato sa solo quello che sa la sua mente; per
## chi fa del male a una persona c'è la cella (il doppio se è un bambino, niente
## cauzione per chi ammazza), per bravate e furti la multa; i conti pagati non tornano,
## chi evade li riapre; lo stato si salva.

const P := AgentState.PLAYER_ID
const AGES := {&"rosa": 52, &"nino": 9, &"cuccurullo": 31, &"michele": 11}


func _cop() -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/cuccurullo.tres"))
	m.voice = null
	return m


func _knows(mind: NpcMind, verb: StringName, object: StringName, at: float, subject: StringName = P, heard := false, reliability := 1.0) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = -40.0
	m.game_time = at
	if heard:
		m.source = Memory.Source.HEARD
		m.reliability = reliability
	mind.memory.add(m)
	return m


func test_the_appuntato_is_the_law() -> void:
	var cop := _cop()
	var mayor := NpcMind.from_definition(load("res://data/npcs/aldo.tres"))
	var minds := {&"aldo": mayor, &"cuccurullo": cop}
	assert_eq(Justice.officer(minds), &"cuccurullo")
	assert_eq(LawRules.authority(minds), &"cuccurullo", "le denunce dei morti vanno a lui, prima che al sindaco")
	assert_eq(Justice.officer({&"aldo": mayor}), &"", "il sindaco non arresta nessuno")
	assert_eq(cop.first_name(), "Cuccurullo")
	var d: NpcDefinition = load("res://data/npcs/cuccurullo.tres")
	var ids := d.starting_items.map(func(i: ItemDefinition) -> StringName: return i.id)
	assert_true(ids.has(&"chiave_cella"), "ha la chiave della cella")
	assert_true(ids.has(&"sigaretta") and ids.has(&"cocaina"), "sigarette in tasca, e due dosi dai reperti")
	assert_true(d.personality.likes.has(&"cocaina"), "la cocaina è tra i suoi gusti (chi ne fa uso non giudica)")


func test_the_cell_has_a_lock_and_a_place() -> void:
	var lock: LockDefinition = load("res://data/locks/cella.tres")
	assert_eq(lock.owner_id, &"cuccurullo")
	assert_eq(lock.place_id, &"caserma", "dalla parte dell'ufficio la serratura si gira a mano")
	assert_false(lock.starts_locked, "la cella non è mai stata usata: aperta")
	var text := FileAccess.get_file_as_string("res://world/paese.tscn")
	var at := text.find('[node name="cella_caserma" type="AnimatableBody3D" parent="Porte"]')
	assert_true(at >= 0 and text.substr(at, 400).contains('lock_id = &"cella"'), "la porta della cella ha la serratura")
	assert_true(text.contains('place_id = &"cella"'), "il luogo della cella")


func test_hurting_a_person_means_the_cell() -> void:
	var cop := _cop()
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.0)
	var c := Justice.case_for(cop, P, -INF, AGES)
	assert_eq(c["sanction"], Justice.Sanction.ARREST)
	assert_eq(c["hours"], 6.0)
	assert_eq(c["bail"], Justice.BAIL_PER_HOUR, "per due botte si esce pagando")


func test_a_child_doubles_the_hours_and_no_bail() -> void:
	var cop := _cop()
	_knows(cop, Assault.VERB_HIT, &"nino", 10.0)
	var c := Justice.case_for(cop, P, -INF, AGES)
	assert_eq(c["hours"], 12.0, "il doppio")
	assert_eq(c["bail"], 0, "e niente cauzione")


func test_killing_has_no_bail() -> void:
	var cop := _cop()
	_knows(cop, Mortality.VERB_KILLED, &"rosa", 10.0)
	var c := Justice.case_for(cop, P, -INF, AGES)
	assert_eq(c["hours"], 72.0)
	assert_eq(c["bail"], 0)


func test_theft_and_pranks_are_fines() -> void:
	var cop := _cop()
	_knows(cop, &"stole_from", &"rosa", 10.0)
	_knows(cop, &"entered_home", &"rosa", 11.0)
	var c := Justice.case_for(cop, P, -INF, AGES)
	assert_eq(c["sanction"], Justice.Sanction.FINE)
	assert_eq(c["fine"], 35, "furto 25 + bravata 10")
	assert_eq(c["worst"].verb, &"stole_from", "il fatto peggiore è il furto")
	_knows(cop, &"killed_animal", &"ottavio", 12.0)
	assert_eq(Justice.case_for(cop, P, -INF, AGES)["fine"], 115, "una bestia ammazzata è una multa salata, non la cella")


func test_oddities_and_weak_rumours_are_nothing() -> void:
	var cop := _cop()
	_knows(cop, Offense.VERB_MOVED, &"rosa", 10.0)
	assert_eq(Justice.case_for(cop, P, -INF, AGES)["sanction"], Justice.Sanction.NONE, "spostare una sedia non è un reato")
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.0, P, true, 0.3)
	assert_eq(Justice.case_for(cop, P, -INF, AGES)["sanction"], Justice.Sanction.NONE, "una voce poco credibile non basta")
	var cop2 := _cop()
	_knows(cop2, Assault.VERB_HIT, &"rosa", 10.0, P, true, 0.8)
	assert_eq(Justice.case_for(cop2, P, -INF, AGES)["sanction"], Justice.Sanction.ARREST, "una voce credibile sì")


func test_paid_facts_do_not_come_back_but_new_ones_do() -> void:
	var cop := _cop()
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.0)
	assert_eq(Justice.case_for(cop, P, 12.0, AGES)["sanction"], Justice.Sanction.NONE, "già pagato")
	_knows(cop, Assault.VERB_HIT, &"rosa", 20.0)  # l'ha rifatto: lo stesso fatto, più tardi
	assert_eq(Justice.case_for(cop, P, 12.0, AGES)["sanction"], Justice.Sanction.ARREST, "conta l'ultima volta")


func test_he_chases_the_worst_case_first() -> void:
	var cop := _cop()
	var book := LawBook.new()
	var alive := {P: true, &"rosa": true, &"nino": true}
	_knows(cop, &"stole_from", &"rosa", 10.0, &"rosa")
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.0)
	assert_eq(Justice.next_culprit(cop, book, alive, AGES, 11.0), P, "prima chi mena, poi chi ruba")
	book.jail(P, 11.0, 6.0, 15)
	assert_eq(Justice.next_culprit(cop, book, alive, AGES, 11.0), &"rosa", "chi è in cella non si insegue")
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.0, &"nino")
	book.start_pursuit(&"rosa", 11.0)
	book.give_up(11.0, 4.0)
	assert_eq(Justice.next_culprit(cop, book, alive, AGES, 12.0), &"", "un bambino non si arresta; con Rosa riprova più tardi")
	assert_eq(Justice.next_culprit(cop, book, alive, AGES, 16.0), &"rosa")


func test_the_cell_and_the_escape() -> void:
	var book := LawBook.new()
	book.settle(P, 5.0)
	book.jail(P, 10.0, 6.0, 15)
	assert_true(book.is_jailed(P))
	assert_eq(book.settled_until(P), 10.0, "i fatti fino all'arresto sono pagati")
	assert_eq(book.bail_for(P, 12.0), 60, "quattro ore che restano, 15 euro l'una")
	assert_true(book.due(15.0).is_empty())
	assert_eq(book.due(16.0), [P] as Array[StringName])
	book.escape(P)
	assert_false(book.is_jailed(P))
	assert_eq(book.settled_until(P), 5.0, "chi evade riapre i conti")
	assert_eq(Offense.GRADES[Justice.VERB_ESCAPED], Offense.Grade.NUISANCE)
	assert_eq(Offense.VERB_LABELS[Justice.VERB_ESCAPED], "un evaso")
	assert_true(Justice.ARREST_HOURS.has(Justice.VERB_ESCAPED), "e l'evasione vale qualche ora in più")


func test_the_law_is_saved() -> void:
	var book := LawBook.new()
	book.start_pursuit(&"rosa", 3.0)
	book.settle(P, 2.0)
	book.jail(&"gigi", 4.0, 10.0, 0)
	book.retry_at[&"ottavio"] = 9.0
	var back := LawBook.new()
	back.load_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	assert_eq(back.pursuit, &"rosa")
	assert_eq(back.settled_until(P), 2.0)
	assert_true(back.is_jailed(&"gigi"))
	assert_eq(back.hours_left(&"gigi", 6.0), 8.0)
	assert_eq(back.bail_for(&"gigi", 6.0), 0, "senza cauzione resta senza")
	assert_true(back.waiting(&"ottavio", 8.0))
	back.escape(&"gigi")
	assert_eq(back.settled_until(&"gigi"), -INF, "prima non aveva mai pagato niente")
	assert_eq(LawBook.new().describe(0.0), "tutto tranquillo")


func test_a_suspicion_is_not_a_fine() -> void:
	var cop := _cop()
	_knows(cop, &"missing_item", &"rosa", 10.0)
	assert_eq(Justice.case_for(cop, P, -INF, AGES)["sanction"], Justice.Sanction.NONE, "\"in giro c'era lui\" non è un furto provato")


func test_self_defense_is_not_a_crime() -> void:
	var cop := _cop()
	_knows(cop, Assault.VERB_HIT, P, 10.0, &"rosa")  # Rosa lo picchia per prima
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.2)      # lui risponde
	assert_eq(Justice.case_for(cop, P, -INF, AGES)["sanction"], Justice.Sanction.NONE, "si è difeso")
	assert_eq(Justice.case_for(cop, &"rosa", -INF, AGES)["sanction"], Justice.Sanction.ARREST, "in cella ci va chi ha cominciato")
	_knows(cop, Mortality.VERB_KILLED, &"rosa", 10.3)
	assert_eq(Justice.case_for(cop, P, -INF, AGES)["hours"], 72.0, "ammazzarla non è più difendersi")


func test_who_started_survives_repeated_blows() -> void:
	var cop := _cop()
	_knows(cop, Assault.VERB_HIT, P, 10.0, &"rosa")
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.2)
	_knows(cop, Assault.VERB_HIT, P, 10.4, &"rosa")  # la rissa va avanti
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.5)
	var m := cop.memory.find_by_key("%s|%s|rosa" % [P, Assault.VERB_HIT])
	assert_eq(m.game_time, 10.5, "conta l'ultima volta")
	assert_eq(m.started(), 10.2, "ma si ricorda la prima")
	assert_eq(Justice.case_for(cop, P, -INF, AGES)["sanction"], Justice.Sanction.NONE, "ha cominciato Rosa")
	var back := Memory.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	assert_eq(back.started(), 10.2, "la prima volta si salva")


func test_a_more_reliable_copy_keeps_the_latest_time() -> void:
	var cop := _cop()
	_knows(cop, Assault.VERB_HIT, &"rosa", 12.0, P, true, 0.6)
	_knows(cop, Assault.VERB_HIT, &"rosa", 10.0)  # l'ha visto lui, ma era la volta prima
	var m := cop.memory.find_by_key("%s|%s|rosa" % [P, Assault.VERB_HIT])
	assert_eq(m.source, Memory.Source.SEEN, "tiene la versione più affidabile")
	assert_eq(m.game_time, 12.0, "con l'ora dell'ultima volta")
	assert_eq(m.started(), 10.0)


func test_a_forced_cell_lock_gets_repaired() -> void:
	var locks := LockRegistry.new()
	locks.register(load("res://data/locks/cella.tres"))
	locks.break_lock(Justice.CELL_LOCK)
	assert_false(locks.set_locked(Justice.CELL_LOCK, true), "forzata non si chiude")
	locks.repair(Justice.CELL_LOCK)
	assert_true(locks.set_locked(Justice.CELL_LOCK, true), "aggiustata sì")
	assert_false(locks.is_broken(Justice.CELL_LOCK))
