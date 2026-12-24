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


## Un contesto di dialogo con il libro della legge (come WorldState.make_context).
func _hearing_ctx(book: LawBook, cop: NpcMind, seen: bool, arrest: bool) -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 17.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(P)
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.player_place = &"piazza"
	ctx.npc_places[cop.npc_id] = &"piazza"
	ctx.law = book
	book.hearing = {"officer": cop.npc_id, "culprit": P, "fatto": "hai fatto male a Ginevra", "seen": seen, "arrest": arrest, "asked": false, "outcome": "", "said": ""}
	return ctx


func _law_move(s: DialogueSession, move: int) -> DialogueOption:
	for o in s.options():
		if o.kind == DialogueOption.Kind.LAW and o.move == move:
			return o
	return null


## Prima della multa o della cella l'appuntato contesta il fatto e lascia rispondere: solo
## le righe del colloquio, finché non si risponde; l'esito resta scritto per il suo corpo (NpcLaw).
func test_the_officer_hears_the_player_first() -> void:
	var cop := _cop()
	var book := LawBook.new()
	book.start_pursuit(P, 16.9)
	assert_true(book.needs_hearing(P))
	var ctx := _hearing_ctx(book, cop, false, false)
	var base: PhraseBook = load("res://data/dialogue/base_phrases.tres")
	var menu: DialogueMenu = load("res://data/dialogue/scelte_base.tres")
	var s := DialogueSession.start(cop, ctx, [base], menu, ctx.rng, {})
	assert_true(s.npc_line.contains("Ginevra"), "contesta il fatto: %s" % s.npc_line)
	assert_true(bool(book.hearing["asked"]))
	var opts := s.options()
	assert_eq(opts.size(), 4, "accettare, farsi perquisire, minacciare, rifiutarsi (senza posti né persone da nominare)")
	assert_true(opts.all(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.LAW))
	s.choose_option(_law_move(s, LawTalk.Move.REFUSE), ctx, ctx.rng)
	assert_eq(book.hearing["outcome"], LawTalk.REFUSED)
	assert_true(s.over)
	book.close_hearing(17.0)
	assert_false(book.needs_hearing(P), "per lo stesso inseguimento un colloquio solo")
	assert_true(book.hearing.is_empty())
	book.start_pursuit(P, 30.0)
	assert_true(book.needs_hearing(P), "un inseguimento nuovo, un colloquio nuovo")


func _open_talk(ctx: WorldContext, cop: NpcMind) -> DialogueSession:
	return DialogueSession.start(cop, ctx, [load("res://data/dialogue/base_phrases.tres")], load("res://data/dialogue/scelte_base.tres"), ctx.rng, {})


func _moves(s: DialogueSession) -> Array:
	return s.options().map(func(o: DialogueOption) -> int: return o.move)


const LAST_WORD := [LawTalk.Move.SURRENDER, LawTalk.Move.FLEE, LawTalk.Move.FIGHT]


## Regola dell'utente del 24/12/2026: quando l'appuntato vuole arrestarlo e non c'è più
## niente da dire, il colloquio finisce sempre con la scelta: farsi arrestare oppure no.
func test_an_arrest_always_ends_with_the_last_word() -> void:
	var outcomes := {LawTalk.Move.SURRENDER: LawTalk.ACCEPTED, LawTalk.Move.FLEE: LawTalk.REFUSED, LawTalk.Move.FIGHT: LawTalk.RESISTED}
	for last: int in outcomes:
		var cop := _cop()
		var book := LawBook.new()
		var ctx := _hearing_ctx(book, cop, true, true)
		book.hearing["proven"] = true
		var s := _open_talk(ctx, cop)
		s.choose_option(_law_move(s, LawTalk.Move.ACCEPT), ctx, ctx.rng)
		assert_false(s.over, "non si chiude da solo")
		assert_eq(String(book.hearing["outcome"]), "", "l'appuntato aspetta la scelta")
		assert_eq(_moves(s), LAST_WORD)
		s.choose_option(_law_move(s, last), ctx, ctx.rng)
		assert_true(s.over)
		assert_eq(book.hearing["outcome"], outcomes[last])
		assert_eq(book.hearing["verdict"], LawTalk.ACCEPTED, "quello che ha ammesso resta")


## Ogni strada che porta in cella passa dall'ultima parola: rifiutarsi, una difesa che non
## regge, una bugia; chi ha già mentito ci arriva subito.
func test_every_road_to_the_cell_reaches_the_last_word() -> void:
	for move: int in [LawTalk.Move.REFUSE, LawTalk.Move.SELF_DEFENSE, LawTalk.Move.THREATEN]:
		var cop := _cop()
		cop.personality.courage = 100.0
		cop.relationship_with(P).trust = -100.0
		var book := LawBook.new()
		var ctx := _hearing_ctx(book, cop, true, true)
		book.hearing.merge({"proven": true, "verb": Assault.VERB_HIT, "victim": &"rosa", "hour": 16.0})
		var s := _open_talk(ctx, cop)
		s.choose_option(_law_move(s, move), ctx, ctx.rng)
		if String(book.hearing["outcome"]) == LawTalk.EXCUSED:
			continue  # quel giorno gli ha creduto: niente arresto
		assert_eq(_moves(s), LAST_WORD, "mossa %d" % move)
	var cop_again := _cop()
	var lied := LawBook.new()
	var ctx_again := _hearing_ctx(lied, cop_again, false, true)
	lied.hearing["liar"] = true
	assert_eq(_moves(_open_talk(ctx_again, cop_again)), LAST_WORD, "a chi ha già mentito non resta altro")


## Dove non c'è un arresto non c'è l'ultima parola: senza prove finisce in diffida, una
## multa si paga, in cella ci si è già. Chi la multa non può pagarla invece ci va.
func test_no_last_word_without_an_arrest() -> void:
	var player := AgentState.create(P)
	player.money = 30
	var arrest := {"arrest": true, "proven": false}
	assert_false(LawTalk.will_arrest(arrest, LawTalk.NOT_BELIEVED, player), "senza prove: diffida")
	assert_true(LawTalk.will_arrest(arrest, LawTalk.ACCEPTED, player), "se confessa sì")
	assert_true(LawTalk.will_arrest(arrest, LawTalk.LIED, player), "colto a mentire sì")
	assert_false(LawTalk.will_arrest({"arrest": true, "proven": true, "in_cell": true}, LawTalk.LIED, player))
	assert_false(LawTalk.will_arrest({"arrest": false, "fine": 25}, LawTalk.ACCEPTED, player), "la paga")
	assert_true(LawTalk.will_arrest({"arrest": false, "fine": 25}, LawTalk.LIED, player), "cresciuta non la paga più")
	assert_true(LawTalk.will_arrest({"arrest": false, "fine": 50}, LawTalk.ACCEPTED, player), "non ha i soldi")


## Spiegarsi riesce più facilmente se l'appuntato l'ha solo sentito dire, quasi mai se
## l'ha visto lui o se è una cosa da cella.
func test_explaining_is_easier_against_hearsay() -> void:
	var cop := _cop()
	var s := DialogueSession.new()
	s.mind = cop
	s.law_ask = {"seen": false, "arrest": false}
	var hearsay := LawTalk.explain_chance(s)
	s.law_ask = {"seen": true, "arrest": false}
	var seen := LawTalk.explain_chance(s)
	s.law_ask = {"seen": false, "arrest": true}
	var grave := LawTalk.explain_chance(s)
	assert_true(hearsay > grave and grave > seen, "sentito dire %.2f, grave %.2f, visto %.2f" % [hearsay, grave, seen])
	assert_true(hearsay >= 0.4, "contro un sentito dire c'è una possibilità vera: %.2f" % hearsay)


## Una cosa sentita ore dopo tiene l'ora del fatto e anche quella in cui la si è saputa.
func test_a_heard_fact_keeps_when_it_was_heard() -> void:
	var cop := _cop()
	var gigi := NpcMind.from_definition(load("res://data/npcs/gigi.tres"))
	var m := _knows(gigi, &"hurt_animal", &"ottavio", 10.25)
	var told := m.retold(&"gigi", 0.0, seeded_rng(), 16.6)
	cop.memory.add(told)
	var own := cop.memory.find_by_key(m.key())
	assert_eq(own.game_time, 10.25, "il fatto è delle 10:15")
	assert_eq(own.learned(), 16.6, "saputo alle 16:40")
	assert_eq(m.learned(), 10.25, "chi c'era l'ha saputo sul momento")
	assert_eq(Memory.from_dict(own.to_dict()).learned_time, 16.6, "si salva")
