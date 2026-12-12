extends TestCase
## L'allarme di paese (scheda 26): ognuno sa quello che sa, decide la sua parte dal
## carattere, grida, e chi sente il grido viene a sapere e decide a sua volta. Qualcuno
## va sempre dall'appuntato.

const PLAYER := AgentState.PLAYER_ID


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func _minds(ids: Array) -> Dictionary:
	var out := {}
	for id: StringName in ids:
		out[id] = _mind(id)
	return out


## Fa girare il libro per `seconds` secondi veri a passi di 0,1.
func _run(book: AlarmBook, minds: Dictionary, positions: Dictionary, rng: RandomNumberGenerator, from: float, seconds: float) -> float:
	var now := from
	for i in int(seconds * 10.0):
		now += AlarmRules.hours(0.1)
		book.step(now, minds, positions, rng)
	return now


func _saw(mind: NpcMind, verb: StringName, victim: StringName, now: float) -> void:
	var m := Memory.new()
	m.id = StringName("%s_%s" % [verb, mind.npc_id])
	m.subject = PLAYER
	m.verb = verb
	m.object = victim
	m.game_time = now
	m.emotional_weight = -70.0
	mind.memory.add(m)


func test_note_roles_by_character() -> void:
	var rng := seeded_rng()
	var seen := AlarmNote.new()
	seen.source = AlarmNote.Source.SAW
	seen.culprit = PLAYER
	seen.threat = ArmedRules.Threat.GUN
	var sit := {"authority": &"cuccurullo", "distance": 10.0, "now": 1.0}
	var gigi := _mind(&"gigi")
	assert_eq(AlarmRules.choose(gigi, seen, Alarm.KIND_SHOT, sit, rng), AlarmRules.Role.FLEE, "il codardo che vede sparare scappa")
	var heard := AlarmNote.new()
	heard.shots = 1
	var ernesto := _mind(&"ernesto")
	assert_eq(AlarmRules.choose(ernesto, heard, Alarm.KIND_SHOT, sit, rng), AlarmRules.Role.CHECK, "chi ha fegato e ha solo sentito va a vedere")
	assert_eq(AlarmRules.choose(gigi, heard, Alarm.KIND_SHOT, sit, rng), AlarmRules.Role.FLEE, "il codardo che sente sparare si chiude in casa")
	var cop := _mind(&"cuccurullo")
	assert_eq(AlarmRules.choose(cop, heard, Alarm.KIND_SHOT, sit, rng), AlarmRules.Role.CHECK, "l'appuntato che sente va a vedere")
	assert_eq(AlarmRules.choose(cop, seen, Alarm.KIND_SHOT, sit, rng), AlarmRules.Role.CONFRONT, "l'appuntato che sa chi è lo affronta")
	# la lama fa meno paura del fucile: chi ha fegato affronta, a meno che tocchi a lui correre
	var blade := AlarmNote.new()
	blade.source = AlarmNote.Source.SAW
	blade.culprit = PLAYER
	blade.threat = ArmedRules.Threat.BLADE
	blade.warner = &"rosa"
	blade.warner_hour = 1.0
	assert_eq(AlarmRules.choose(ernesto, blade, Alarm.KIND_WOUND, sit, rng), AlarmRules.Role.CONFRONT, "contro una lama, con uno già in corsa per la caserma, Ernesto affronta")
	var child := _mind(&"michele")
	assert_eq(AlarmRules.choose(child, heard, Alarm.KIND_SHOT, sit, rng), AlarmRules.Role.FLEE, "un bambino scappa")


func test_seen_shot_someone_always_warns_the_officer() -> void:
	for seed_value: int in [1, 2, 3, 4, 5, 6]:
		var rng := seeded_rng(seed_value)
		var minds := _minds([&"gigi", &"ettore", &"rosa", &"cuccurullo"])
		var positions := {&"gigi": Vector3(5, 0, 0), &"ettore": Vector3(8, 0, 0), &"rosa": Vector3(0, 0, 6), &"cuccurullo": Vector3(200, 0, 0)}
		var book := AlarmBook.new()
		var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"giulia", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazza", 10.0)
		for id: StringName in [&"gigi", &"ettore", &"rosa"]:
			_saw(minds[id], &"nearly_killed", &"giulia", 10.0)
			book.sense(alarm, minds[id], true, 6.0, 10.0, rng)
		var now := _run(book, minds, positions, rng, 10.0, 40.0)
		var warners := 0
		for id: StringName in alarm.notes:
			if (alarm.notes[id] as AlarmNote).role == AlarmRules.Role.WARN:
				warners += 1
		assert_eq(warners, 1, "seme %d: uno solo corre dall'appuntato (anche se sono tutti paurosi)" % seed_value)
		assert_true(Terror.is_terrified(minds[&"gigi"], now) or alarm.note_of(&"gigi").role == AlarmRules.Role.WARN, "Gigi scappa terrorizzato, o corre lui")


func test_shout_passes_knowledge_and_role() -> void:
	var rng := seeded_rng()
	var minds := _minds([&"rosa", &"ernesto", &"cuccurullo"])
	# Rosa vede; Ernesto è dietro l'angolo a portata di voce; l'appuntato è lontano
	var positions := {&"rosa": Vector3.ZERO, &"ernesto": Vector3(20, 0, 0), &"cuccurullo": Vector3(300, 0, 0)}
	var book := AlarmBook.new()
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"giulia", ArmedRules.Threat.BLADE, Vector3.ZERO, &"piazza", 10.0)
	_saw(minds[&"rosa"], &"hit", &"giulia", 10.0)
	book.sense(alarm, minds[&"rosa"], true, 4.0, 10.0, rng)
	_run(book, minds, positions, rng, 10.0, 8.0)
	var e := alarm.note_of(&"ernesto")
	assert_not_null(e, "Ernesto ha sentito il grido")
	assert_eq(e.source, AlarmNote.Source.TOLD)
	assert_eq(e.culprit, PLAYER, "sa chi è stato perché gliel'hanno gridato")
	assert_eq(e.victim, &"giulia")
	assert_true(minds[&"ernesto"].memory.about(PLAYER).size() > 0, "e gli resta il ricordo, di seconda mano")
	var kinds: Array = book.drain().map(func(ev: Dictionary) -> StringName: return ev["kind"])
	assert_true(kinds.has(&"aggressione_vista") and kinds.has(&"grida") and kinds.has(&"grido_sentito"), "tutto finisce nel registro: %s" % [kinds])
	# i due non corrono tutti e due in caserma
	var warners := 0
	for id: StringName in alarm.notes:
		if (alarm.notes[id] as AlarmNote).role == AlarmRules.Role.WARN:
			warners += 1
	assert_eq(warners, 1, "uno va dall'appuntato, l'altro fa altro")


func test_telling_the_officer_closes_the_errand() -> void:
	var rng := seeded_rng()
	var minds := _minds([&"rosa", &"cuccurullo"])
	var positions := {&"rosa": Vector3.ZERO, &"cuccurullo": Vector3(300, 0, 0)}
	var book := AlarmBook.new()
	var alarm := book.open(Alarm.KIND_SHOT, PLAYER, &"", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazza", 10.0)
	_saw(minds[&"rosa"], Gunfire.VERB_VILLAGE, &"", 10.0)
	book.sense(alarm, minds[&"rosa"], true, 4.0, 10.0, rng)
	var now := _run(book, minds, positions, rng, 10.0, 30.0)
	assert_eq(book.role_of(&"rosa"), AlarmRules.Role.WARN, "Rosa, l'unica che sa, corre in caserma (subito o ripensandoci)")
	assert_eq(book.errand_of(&"rosa"), alarm)
	var facts := book.tell(alarm, minds[&"rosa"], minds[&"cuccurullo"], now, rng)
	assert_true(alarm.is_warned())
	assert_false(facts.is_empty(), "l'appuntato adesso ha il fatto in testa")
	assert_true(Justice.case_for(minds[&"cuccurullo"], PLAYER, -1.0, {}).size() > 0, "e ne fa un caso")
	now = _run(book, minds, positions, rng, now, 5.0)
	assert_eq(book.role_of(&"cuccurullo"), AlarmRules.Role.CONFRONT, "l'appuntato parte per affrontarlo")
	assert_true(book.role_of(&"rosa") != AlarmRules.Role.WARN, "Rosa ha finito la sua corsa")


func test_arriving_verdicts() -> void:
	assert_eq(AlarmRules.verdict(Alarm.KIND_SHOT, {"who": &""}), &"niente")
	assert_eq(AlarmRules.verdict(Alarm.KIND_SHOT, {"who": PLAYER}), &"calmo", "senza arma: hai visto qualcosa?")
	assert_eq(AlarmRules.verdict(Alarm.KIND_SHOT, {"who": PLAYER, "gun": true}), &"teso", "col fucile in mano: domanda tesa")
	assert_eq(AlarmRules.verdict(Alarm.KIND_WOUND, {"who": PLAYER, "gun": true, "victim_down": true}), &"colto", "fucile in mano e uno a terra: è stato lui")
	var rng := seeded_rng()
	var ernesto := _mind(&"ernesto")
	var book := AlarmBook.new()
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"giulia", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazza", 10.0)
	book.sense(alarm, ernesto, false, 40.0, 10.0, rng)
	assert_false(alarm.note_of(&"ernesto").knows_who(), "ha solo sentito: non sa chi")
	assert_eq(book.arrived(alarm, ernesto, {"who": PLAYER, "gun": true, "victim_down": true}, 10.1, rng), &"colto")
	assert_eq(alarm.note_of(&"ernesto").culprit, PLAYER)
	assert_eq(alarm.note_of(&"ernesto").victim, &"giulia")


func test_survives_save() -> void:
	var rng := seeded_rng()
	var rosa := _mind(&"rosa")
	var book := AlarmBook.new()
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"giulia", ArmedRules.Threat.BLADE, Vector3(1, 2, 3), &"piazza", 10.0)
	book.sense(alarm, rosa, true, 4.0, 10.0, rng)
	_run(book, {&"rosa": rosa}, {&"rosa": Vector3.ZERO}, rng, 10.0, 5.0)
	var back := AlarmBook.from_dict(JSON.parse_string(JSON.stringify(SaveCodec.plain(book.to_dict()))))
	assert_eq(back.alarms.size(), 1)
	var a := back.alarms[0]
	assert_eq(a.kind, Alarm.KIND_WOUND)
	assert_eq(a.victim, &"giulia")
	assert_almost(a.pos.y, 2.0)
	assert_eq(a.note_of(&"rosa").source, AlarmNote.Source.SAW)
	assert_eq(a.note_of(&"rosa").role, alarm.note_of(&"rosa").role)
	assert_eq(a.note_of(&"rosa").culprit, PLAYER)
