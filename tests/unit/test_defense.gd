extends TestCase
## L'interrogatorio (Defense, LawTalk): le linee di difesa si controllano sui fatti veri.

const P := AgentState.PLAYER_ID


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func _charge(seen := false) -> Dictionary:
	return {
		"verb": &"hit", "victim": &"don_livio", "place": &"casa_don_livio", "hour": 100.0, "seen": seen,
		"source": &"rosa", "arrest": true, "fatto": "ha picchiato Don Livio", "hours": 6.0, "fine": 0, "bail": true,
	}


func test_sightings_remember_who_saw_the_player_where() -> void:
	var trail := Sightings.new()
	trail.note(&"gigi", &"osteria", 99.9)
	trail.note(&"gigi", &"osteria", 100.1)
	trail.note(&"rosa", &"piazzetta", 103.0)
	assert_eq((trail.spans[&"gigi"] as Array).size(), 1, "due occhiate di fila sono lo stesso tratto")
	assert_eq(trail.seen_at(&"osteria", 100.0, 0.25), [&"gigi"] as Array[StringName])
	assert_eq(trail.seen_by(&"gigi", 100.0, 0.25), &"osteria")
	assert_eq(trail.seen_by(&"rosa", 100.0, 0.25), &"", "Rosa l'ha visto tre ore dopo")
	var back := Sightings.new()
	back.load_dict(JSON.parse_string(JSON.stringify(trail.to_dict())))
	assert_eq(back.seen_by(&"gigi", 100.0, 0.25), &"osteria", "si salva")


func test_an_alibi_needs_someone_who_saw_you_there() -> void:
	var trail := Sightings.new()
	var charge := _charge()
	assert_eq(Defense.alibi(trail, charge, &"osteria", &"cuccurullo")["verdict"], Defense.Verdict.FAILS, "nessuno l'ha visto lì")
	trail.note(&"gigi", &"osteria", 100.05)
	var holds := Defense.alibi(trail, charge, &"osteria", &"cuccurullo")
	assert_eq(holds["verdict"], Defense.Verdict.HOLDS)
	assert_eq(holds["by"], &"gigi", "Gigi conferma")
	# qualcuno l'ha visto sul posto a quell'ora: l'alibi lo inchioda
	trail.note(&"ettore", &"casa_don_livio", 100.0)
	var caught := Defense.alibi(trail, charge, &"osteria", &"cuccurullo")
	assert_eq(caught["verdict"], Defense.Verdict.CAUGHT)
	assert_eq(caught["by"], &"ettore")
	assert_eq(Defense.alibi(Sightings.new(), _charge(true), &"osteria", &"cuccurullo")["verdict"], Defense.Verdict.CAUGHT, "l'ha visto l'appuntato")
	var known := {&"osteria": true, &"piazzetta": true, &"casa_don_livio": true}
	var places := Defense.alibi_places(trail, charge, known)
	assert_true(places.has(&"osteria") and not places.has(&"casa_don_livio"), "mai il posto del fatto: %s" % [places])


func test_a_witness_confirms_covers_or_sinks() -> void:
	var trail := Sightings.new()
	var charge := _charge()
	var gigi := _mind(&"gigi")
	assert_eq(Defense.witness(trail, charge, gigi, &"cuccurullo")["verdict"], Defense.Verdict.FAILS, "non sa niente e non gli deve niente")
	gigi.relationship_with(P).adjust_lasting(60.0, 30.0)
	gigi.personality.morality = 40.0
	var cover := Defense.witness(trail, charge, gigi, &"cuccurullo")
	assert_true(cover["verdict"] == Defense.Verdict.HOLDS and bool(cover.get("covered", false)), "gli vuole bene: lo copre")
	gigi.personality.morality = 90.0
	assert_eq(Defense.witness(trail, charge, gigi, &"cuccurullo")["verdict"], Defense.Verdict.FAILS, "troppo onesto per mentire")
	trail.note(&"gigi", &"osteria", 100.0)
	assert_eq(Defense.witness(trail, charge, gigi, &"cuccurullo")["verdict"], Defense.Verdict.HOLDS, "l'ha visto davvero altrove")
	# chi ha visto il fatto lo affonda
	var rosa := _mind(&"rosa")
	var m := Memory.new()
	m.subject = P
	m.verb = &"hit"
	m.object = &"don_livio"
	m.game_time = 100.0
	rosa.memory.add(m)
	assert_eq(Defense.witness(Sightings.new(), charge, rosa, &"cuccurullo")["verdict"], Defense.Verdict.CAUGHT)


func test_a_search_finds_what_you_carry() -> void:
	var player := AgentState.create(P)
	var reg := ItemRegistry.new()
	assert_true(Defense.incriminating(player, _charge()) == null, "pulito")
	Inventory.transfer(reg.create(load("res://data/items/katana.tres") as ItemDefinition, &""), null, player.inventory, P, 0.0)
	assert_true(Defense.incriminating(player, _charge()) != null, "per un'aggressione, la lama in tasca")
	var theft := _charge()
	theft["verb"] = &"stole"
	assert_true(Defense.incriminating(player, theft) == null, "per un furto la lama non dice niente")


func test_self_defense_needs_the_first_blow() -> void:
	var rosa := _mind(&"rosa")
	var minds := {&"rosa": rosa}
	assert_true(Defense.attacked_first(minds, _charge()) == null)
	var m := Memory.new()
	m.subject = &"don_livio"
	m.verb = &"hit"
	m.object = P
	m.game_time = 99.8
	rosa.memory.add(m)
	assert_true(Defense.attacked_first(minds, _charge()) != null, "Rosa sa che ha cominciato lui")


func test_blame_and_bribe_depend_on_the_facts() -> void:
	var cop := _mind(&"cuccurullo")
	var charge := _charge()
	var plain := Defense.blame_chance(cop, charge, &"gigi", &"osteria")
	var there := Defense.blame_chance(cop, charge, &"gigi", &"casa_don_livio")
	assert_true(there > plain, "più credibile se l'altro era lì: %.2f > %.2f" % [there, plain])
	assert_eq(Defense.blame_chance(cop, _charge(true), &"gigi", &"casa_don_livio"), 0.0, "se ha visto lui non si dà la colpa a nessuno")
	assert_eq(Defense.bribe_cost(charge), 60, "10 euro per ogni ora di cella")
	cop.personality.morality = 90.0
	var honest := Defense.bribe_chance(cop, charge)
	cop.personality.morality = 20.0
	assert_true(Defense.bribe_chance(cop, charge) > honest, "chi è meno onesto si compra più facilmente")


func test_a_check_frees_or_marks_a_liar() -> void:
	var book := LawBook.new()
	book.start_pursuit(P, 100.0)
	book.start_check(P, true, &"gigi", 100.5, 1.0)
	assert_eq(book.pursuit, &"", "mentre verifica non lo insegue")
	assert_true(book.waiting(P, 101.0))
	assert_true(book.resolve_check(101.0).is_empty(), "non è ancora ora")
	var done := book.resolve_check(101.6)
	assert_true(bool(done["holds"]))
	assert_eq(book.settled_until(P), 100.5, "regge: i fatti fino al colloquio sono chiusi")
	assert_false(book.is_liar(P))
	book.start_check(P, false, &"", 110.0, 1.0)
	book.resolve_check(111.1)
	assert_true(book.is_liar(P), "non regge: colto a mentire")
	assert_false(book.waiting(P, 111.2), "e l'appuntato torna a cercarlo")
	var back := LawBook.new()
	back.load_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	assert_true(back.is_liar(P), "si salva")


## Il colloquio intero: l'alibi vero porta alla verifica, e chi è stato visto è colto.
func test_the_hearing_offers_lines_and_checks_them() -> void:
	var cop := _mind(&"cuccurullo")
	var book := LawBook.new()
	book.start_pursuit(P, 100.2)
	book.trail.note(&"gigi", &"osteria", 100.0)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 5
	ctx.hour = 4.5
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(P)
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.player_place = &"piazza"
	ctx.npc_places[cop.npc_id] = &"piazza"
	ctx.minds = {&"cuccurullo": cop, &"gigi": _mind(&"gigi")}
	ctx.law = book
	var charge := _charge()
	book.hearing = charge
	book.hearing.merge({"officer": cop.npc_id, "culprit": P, "asked": false, "outcome": "", "said": "", "in_cell": false, "liar": false,
		"places": [&"osteria"] as Array[StringName], "people": [&"gigi"] as Array[StringName]})
	var base: PhraseBook = load("res://data/dialogue/base_phrases.tres")
	var menu: DialogueMenu = load("res://data/dialogue/scelte_base.tres")
	var s := DialogueSession.start(cop, ctx, [base], menu, ctx.rng, {})
	assert_true(s.npc_line.contains("Don Livio"), "contesta il fatto: %s" % s.npc_line)
	var moves := s.options().map(func(o: DialogueOption) -> int: return o.move)
	for move: int in [LawTalk.Move.ACCEPT, LawTalk.Move.ALIBI, LawTalk.Move.WITNESS, LawTalk.Move.SEARCH, LawTalk.Move.SELF_DEFENSE, LawTalk.Move.BLAME, LawTalk.Move.THREATEN, LawTalk.Move.REFUSE]:
		assert_true(moves.has(move), "manca la riga %d" % move)
	assert_true(s.options().size() <= 9)
	s.choose_option(s.options().filter(func(o: DialogueOption) -> bool: return o.move == LawTalk.Move.ALIBI)[0], ctx, ctx.rng)
	assert_false(s.over, "prima chiede dove")
	var where: Array = s.options().filter(func(o: DialogueOption) -> bool: return o.place == &"osteria")
	assert_eq(where.size(), 1)
	s.choose_option(where[0], ctx, ctx.rng)
	assert_true(s.over)
	assert_eq(book.hearing["outcome"], LawTalk.RELEASED, "va a verificare")
	assert_true(bool(book.hearing["check"]["holds"]), "e Gigi confermerà")


## Un abitante che ha colto il giocatore sul fatto, dopo averlo sentito, decide dal carattere.
func test_a_villager_judges_by_character() -> void:
	var m := _mind(&"ernesto")
	m.personality.morality = 80.0
	assert_eq(AlarmRules.judge(m, true), AlarmRules.Role.WARN, "gli crede, ma l'autorità lo deve sapere")
	m.personality.morality = 30.0
	assert_eq(AlarmRules.judge(m, true), AlarmRules.Role.WATCH, "gli crede e lascia perdere")
	m.personality.courage = 80.0
	m.personality.impulsivity = 70.0
	assert_eq(AlarmRules.judge(m, false), AlarmRules.Role.CONFRONT, "non gli crede: gli va addosso")
	m.personality.courage = 20.0
	m.personality.impulsivity = 30.0
	assert_eq(AlarmRules.judge(m, false), AlarmRules.Role.FLEE, "non gli crede e ha paura: scappa")
	m.personality.courage = 55.0
	assert_eq(AlarmRules.judge(m, false), AlarmRules.Role.WARN, "non gli crede: va a chiamare l'autorità")


func test_a_villager_asks_why_before_deciding() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ernesto := _mind(&"ernesto")
	ernesto.personality.courage = 85.0
	ernesto.personality.impulsivity = 75.0
	var ctx := WorldContext.new()
	ctx.rng = rng
	ctx.day = 5
	ctx.hour = 4.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(P)
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.player_place = &"piazza"
	ctx.npc_places[&"ernesto"] = &"piazza"
	ctx.minds = {&"ernesto": ernesto}
	ctx.alarms = book
	var now := ctx.total_hours()
	var alarm := book.open(Alarm.KIND_WOUND, P, &"don_livio", ArmedRules.Threat.BLADE, Vector3.ZERO, &"piazza", now)
	book.sense(alarm, ernesto, true, 3.0, now, rng)
	var note := alarm.note_of(&"ernesto")
	note.asked = P
	var base: PhraseBook = load("res://data/dialogue/base_phrases.tres")
	var menu: DialogueMenu = load("res://data/dialogue/scelte_base.tres")
	var s := DialogueSession.start(ernesto, ctx, [base], menu, rng, {})
	assert_true(bool(s.alarm_ask.get("why", false)), "l'ha visto: chiede perché, non chi: %s" % s.npc_line)
	var moves := s.options().map(func(o: DialogueOption) -> int: return o.move)
	assert_true(moves.has(AlarmTalk.Move.SELF_DEFENSE) and moves.has(AlarmTalk.Move.ACCIDENT) and moves.has(AlarmTalk.Move.REFUSE))
	assert_false(moves.has(AlarmTalk.Move.PAY), "senza soldi non si compra nessuno")
	s.choose_option(s.options().filter(func(o: DialogueOption) -> bool: return o.move == AlarmTalk.Move.SELF_DEFENSE)[0], ctx, rng)
	assert_true(s.over and note.questioned)
	assert_eq(note.role, AlarmRules.Role.CONFRONT, "non risulta che Don Livio abbia cominciato: Ernesto gli va addosso")


## Richiesta dell'utente del 15/12/2026: senza testimoni la legittima difesa passa dal
## carisma; se l'appuntato ci crede, ora è la vittima ad aver cominciato.
func test_self_defense_without_witness_is_charisma() -> void:
	var cop := _mind(&"cuccurullo")
	var unseen := Defense.self_defense_chance(cop, _charge())
	var seen := Defense.self_defense_chance(cop, _charge(true))
	assert_true(unseen > seen and seen > 0.0, "più difficile se l'ha visto: %.2f > %.2f" % [unseen, seen])
	cop.relationship_with(P).trust = 80.0
	assert_true(Defense.self_defense_chance(cop, _charge()) > unseen, "chi si fida ci crede di più")
	var first := Defense.attacked_first_memory(_charge(), 101.0)
	assert_eq(first.subject, &"don_livio")
	assert_eq(first.object, P)
	assert_true(first.game_time < 100.0, "prima del fatto")
	assert_true(Justice.credible(first), "basta per muoversi")
	assert_false(Justice.proves(first), "ma sentito dire non basta per la cella")
	# con quel ricordo il pugno del giocatore diventa legittima difesa
	var punch := Memory.new()
	punch.subject = P
	punch.verb = &"hit"
	punch.object = &"don_livio"
	punch.game_time = 100.0
	punch.source = Memory.Source.SEEN
	cop.memory.add(punch)
	assert_false(Justice.self_defense(cop, punch))
	cop.memory.add(first)
	assert_true(Justice.self_defense(cop, punch), "si è solo difeso")


## Nel colloquio la riga senza testimone porta la percentuale; se regge si chiude con
## EXCUSED e il fatto nuovo arriva all'appuntato.
func test_believed_self_defense_turns_the_case() -> void:
	var cop := _mind(&"cuccurullo")
	cop.relationship_with(P).trust = 100.0
	var book := LawBook.new()
	book.start_pursuit(P, 100.2)
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 5
	ctx.hour = 4.5
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(P)
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.player_place = &"piazza"
	ctx.npc_places[cop.npc_id] = &"piazza"
	ctx.minds = {&"cuccurullo": cop}
	ctx.law = book
	book.hearing = _charge()
	book.hearing.merge({"officer": cop.npc_id, "culprit": P, "asked": false, "outcome": "", "said": "", "in_cell": false, "liar": false,
		"places": [] as Array[StringName], "people": [] as Array[StringName]})
	var base: PhraseBook = load("res://data/dialogue/base_phrases.tres")
	var menu: DialogueMenu = load("res://data/dialogue/scelte_base.tres")
	var s := DialogueSession.start(cop, ctx, [base], menu, ctx.rng, {})
	var all := s.options()
	Persuasion.annotate(all, s, ctx)
	var row: DialogueOption = all.filter(func(o: DialogueOption) -> bool: return o.move == LawTalk.Move.SELF_DEFENSE)[0]
	assert_true(row.chance > 0, "senza testimoni c'è la percentuale")
	var believed := Persuasion.passes(Defense.self_defense_chance(cop, book.hearing), cop.npc_id, Persuasion.Kind.DECEIVE, ctx)
	s.choose_option(row, ctx, ctx.rng)
	assert_true(s.over)
	if believed:
		assert_eq(book.hearing["outcome"], LawTalk.EXCUSED)
		assert_eq(s.last_situation, &"legge_difesa_creduta")
	else:
		assert_eq(s.last_situation, &"legge_difesa_no")
