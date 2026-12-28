extends TestCase
## L'allarme di paese (scheda 26): ognuno sa quello che sa, decide la sua parte dal
## carattere, grida, e chi sente il grido viene a sapere e decide a sua volta. Qualcuno
## va sempre dall'appuntato.

const PLAYER := AgentState.PLAYER_ID
const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")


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


## Un contesto di dialogo con il libro degli allarmi (come WorldState.make_context).
func _talk_ctx(book: AlarmBook, rng: RandomNumberGenerator, armed: bool) -> WorldContext:
	var ctx := WorldContext.new()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(PLAYER)
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.player_place = &"piazza"
	ctx.alarms = book
	if armed:
		var gun := ctx.items.create(ItemDefinition.find(&"fucile"), PLAYER)
		Inventory.transfer(gun, null, ctx.player.inventory, PLAYER, 0.0)
		ctx.player.equip(gun, AgentState.SLOT_MAIN)
	return ctx


func _asked(book: AlarmBook, mind: NpcMind, rng: RandomNumberGenerator, armed: bool) -> Alarm:
	var alarm := book.open(Alarm.KIND_SHOT, PLAYER, &"", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazza", 10.0)
	book.sense(alarm, mind, false, 40.0, 10.0, rng)
	book.arrived(alarm, mind, {"who": PLAYER, "gun": armed}, 10.01, rng)
	return alarm


func _session(mind: NpcMind, ctx: WorldContext, rng: RandomNumberGenerator) -> DialogueSession:
	ctx.npc_places[mind.npc_id] = &"piazza"
	return DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, rng, {})


func _move(s: DialogueSession, move: int) -> DialogueOption:
	for o in s.options():
		if o.kind == DialogueOption.Kind.ALARM and o.move == move:
			return o
	return null


func test_one_asks_the_others_watch() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ernesto := _mind(&"ernesto")
	var rosa := _mind(&"rosa")
	var cop := _mind(&"cuccurullo")
	var alarm := _asked(book, ernesto, rng, false)
	assert_eq(alarm.asker, &"ernesto", "il primo che arriva chiede")
	book.sense(alarm, rosa, false, 40.0, 10.0, rng)
	assert_eq(book.arrived(alarm, rosa, {"who": PLAYER}, 10.02, rng), &"guarda", "il secondo sta a guardare")
	assert_eq(alarm.note_of(&"rosa").asked, &"")
	book.sense(alarm, cop, false, 40.0, 10.0, rng)
	assert_eq(book.arrived(alarm, cop, {"who": PLAYER}, 10.03, rng), &"calmo", "l'appuntato chiede sempre, per conto suo")
	assert_eq(alarm.note_of(&"cuccurullo").asked, PLAYER)


func test_the_question_opens_the_dialogue() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ernesto := _mind(&"ernesto")
	var alarm := _asked(book, ernesto, rng, false)
	var ctx := _talk_ctx(book, rng, false)
	var s := _session(ernesto, ctx, rng)
	assert_false(s.alarm_ask.is_empty(), "prima di tutto chiede conto dello sparo")
	assert_true(s.npc_line != "", "e lo dice")
	assert_eq(s.options().size(), 4, "si può solo rispondere")
	assert_true(_move(s, AlarmTalk.Move.DENY) != null)
	# confessare: adesso sa chi è stato, se lo ricorda e il discorso finisce
	s.choose_option(_move(s, AlarmTalk.Move.CONFESS), ctx, rng)
	var note := alarm.note_of(&"ernesto")
	assert_eq(note.culprit, PLAYER)
	assert_true(note.answered)
	assert_true(s.over)
	assert_eq(alarm.asker, &"", "un altro può chiedere")
	assert_true(s.pending_facts.any(func(m: Memory) -> bool: return m.subject == PLAYER and m.verb == Gunfire.VERB_VILLAGE), "e nasce il fatto (lo porta fuori la finestra)")
	assert_true(AlarmTalk.pending(ernesto, ctx) == null, "non lo chiede due volte")


func test_denying_is_harder_with_a_gun_in_hand() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ernesto := _mind(&"ernesto")
	_asked(book, ernesto, rng, false)
	var calm_ctx := _talk_ctx(book, rng, false)
	var calm := AlarmTalk.deny_chance(_session(ernesto, calm_ctx, rng))
	var book2 := AlarmBook.new()
	var ernesto2 := _mind(&"ernesto")
	var alarm := _asked(book2, ernesto2, rng, true)
	var ctx := _talk_ctx(book2, rng, true)
	var s := _session(ernesto2, ctx, rng)
	assert_true(bool(s.alarm_ask["tense"]))
	assert_true(AlarmTalk.deny_chance(s) < calm - 0.2, "con il fucile in mano negare convince molto meno")
	# negare: o gli crede (scagionato) o no (con l'arma in mano: è stato lui)
	s.choose_option(_move(s, AlarmTalk.Move.DENY), ctx, rng)
	var note := alarm.note_of(&"ernesto")
	assert_true(note.answered)
	assert_true((note.cleared == PLAYER) != (note.culprit == PLAYER), "creduto oppure accusato, non tutte e due")


func test_a_threat_can_silence() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var gigi := _mind(&"gigi")
	var alarm := _asked(book, gigi, rng, true)
	var note := alarm.note_of(&"gigi")
	note.culprit = PLAYER
	note.silenced = true
	var sit := {"authority": &"cuccurullo", "distance": 5.0, "now": 10.0}
	assert_eq(AlarmRules.choose(gigi, note, Alarm.KIND_SHOT, sit, rng), AlarmRules.Role.FLEE, "chi è stato zittito se ne va e basta")
	assert_eq(AlarmRules.errand_fitness(gigi, note), -INF, "e non corre dall'appuntato")
	var rosa := _mind(&"rosa")
	book.sense(alarm, rosa, false, 40.0, 10.0, rng)
	note.shout_at = 10.0
	_run(book, {&"gigi": gigi, &"rosa": rosa}, {&"gigi": Vector3.ZERO, &"rosa": Vector3(5, 0, 0)}, rng, 10.0, 5.0)
	assert_false(alarm.note_of(&"rosa").knows_who(), "e non lo dice a nessuno")


func test_a_cleared_name_is_passed_on() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ernesto := _mind(&"ernesto")
	var rosa := _mind(&"rosa")
	var alarm := _asked(book, ernesto, rng, false)
	book.sense(alarm, rosa, false, 40.0, 10.0, rng)
	alarm.note_of(&"ernesto").cleared = PLAYER
	book.answered(alarm, &"ernesto", "non sono stato io", "gli crede", 10.02, rng)
	_run(book, {&"ernesto": ernesto, &"rosa": rosa}, {&"ernesto": Vector3.ZERO, &"rosa": Vector3(5, 0, 0)}, rng, 10.02, 5.0)
	assert_eq(alarm.note_of(&"rosa").cleared, PLAYER, "chi gli ha creduto lo dice agli altri")
	assert_eq(book.arrived(alarm, rosa, {"who": PLAYER}, 10.1, rng), &"scagionato", "e loro non glielo richiedono")


func test_running_off_armed_is_a_confession() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ernesto := _mind(&"ernesto")
	var alarm := _asked(book, ernesto, rng, true)
	assert_true(book.ran_off(alarm, &"ernesto", PLAYER, true, 10.02, rng))
	assert_eq(alarm.note_of(&"ernesto").culprit, PLAYER)
	var book2 := AlarmBook.new()
	var rosa := _mind(&"rosa")
	var alarm2 := _asked(book2, rosa, rng, false)
	assert_false(book2.ran_off(alarm2, &"rosa", PLAYER, false, 10.02, rng))
	assert_false(alarm2.note_of(&"rosa").knows_who(), "senza arma resta solo il dubbio")


## Preso a pugni all'osteria senza altri testimoni: la vittima stessa va a denunciare,
## anche se lì per lì è finita a terra (ci va appena si rialza).
func test_a_beaten_villager_reports_it_himself() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"gigi", &"cuccurullo"])
	var positions := {&"gigi": Vector3.ZERO, &"cuccurullo": Vector3(200, 0, 0)}
	var gigi: NpcMind = minds[&"gigi"]
	_saw(gigi, &"hit", &"gigi", 10.0)
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"gigi", ArmedRules.Threat.NONE, Vector3.ZERO, &"osteria", 10.0)
	book.sense(alarm, gigi, true, 0.0, 10.0, rng)
	var now := _run(book, minds, positions, rng, 10.0, 30.0)
	assert_eq(book.role_of(&"gigi"), AlarmRules.Role.WARN, "nessun altro lo sa: ci va lui")
	book.tell(alarm, gigi, minds[&"cuccurullo"], now, rng)
	assert_true(alarm.warned_by == &"gigi")
	assert_true((minds[&"cuccurullo"] as NpcMind).memory.about(PLAYER).any(func(m: Memory) -> bool: return m.verb == &"hit"), "l'appuntato adesso lo sa")
	var case := Justice.case_for(minds[&"cuccurullo"], PLAYER, 0.0, {})
	assert_true(int(case["sanction"]) != Justice.Sanction.NONE, "e ha un caso contro di lui: multa o cella")


## Dal rapporto delle prove del 13/12/2026: chi scappa per un fucile gridava "Al ladro!".
## Regola dell'utente (13/12/2026): l'aggressivo ricambia, il timido scappa, oppure va a
## denunciare. Chi sta menando non corre in caserma; chi scappa ci va quando ha smesso di
## scappare; chi ha risposto con le mani ci va solo se le ha prese di brutto.
func test_a_punched_villager_reports_only_when_free() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"gigi", &"cuccurullo"])
	var positions := {&"gigi": Vector3.ZERO, &"cuccurullo": Vector3(200, 0, 0)}
	var gigi: NpcMind = minds[&"gigi"]
	var rel := gigi.relationship_with(PLAYER)
	# scappa: finché la fuga è fresca niente caserma
	Hostility.raise(rel, Hostility.Level.FLEEING)
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"gigi", ArmedRules.Threat.NONE, Vector3.ZERO, &"osteria", 10.0)
	book.sense(alarm, gigi, true, 0.0, 10.0, rng)
	var now := _run(book, minds, positions, rng, 10.0, 30.0)
	assert_true(book.role_of(&"gigi") != AlarmRules.Role.WARN, "sta ancora scappando")
	rel.hostility_hours_left -= Assault.FLEE_FRESH_HOURS + 0.01
	now = _run(book, minds, positions, rng, now, 30.0)
	assert_eq(book.role_of(&"gigi"), AlarmRules.Role.WARN, "passata la fuga va a denunciare")
	# ricambia: i conti li regola lui, e non denuncia nemmeno dopo
	var book2 := AlarmBook.new()
	var minds2 := _minds([&"ernesto", &"cuccurullo"])
	var ernesto: NpcMind = minds2[&"ernesto"]
	var rel2 := ernesto.relationship_with(PLAYER)
	Hostility.raise(rel2, Hostility.Level.ATTACKING)
	var alarm2 := book2.open(Alarm.KIND_WOUND, PLAYER, &"ernesto", ArmedRules.Threat.NONE, Vector3.ZERO, &"piazzetta", 10.0)
	book2.sense(alarm2, ernesto, true, 0.0, 10.0, rng)
	var pos2 := {&"ernesto": Vector3.ZERO, &"cuccurullo": Vector3(200, 0, 0)}
	now = _run(book2, minds2, pos2, rng, 10.0, 30.0)
	assert_true(alarm2.note_of(&"ernesto").fought and book2.role_of(&"ernesto") != AlarmRules.Role.WARN, "sta menando")
	Hostility.clear(rel2)
	now = _run(book2, minds2, pos2, rng, now, 30.0)
	assert_true(book2.role_of(&"ernesto") != AlarmRules.Role.WARN, "ha ricambiato: non va dall'appuntato")
	ernesto.agent.condition.health = 30.0
	now = _run(book2, minds2, pos2, rng, now, 30.0)
	assert_eq(book2.role_of(&"ernesto"), AlarmRules.Role.WARN, "le ha prese di brutto: ci va")


## Una bestia con un nome ammazzata davanti a qualcuno: chi ha visto corre dall'autorità,
## nessuno scappa terrorizzato (a meno che non sia stata una fucilata).
func test_a_named_animal_killed_is_reported() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"rosa", &"gigi", &"cuccurullo"])
	var positions := {&"rosa": Vector3.ZERO, &"gigi": Vector3(3, 0, 0), &"cuccurullo": Vector3(200, 0, 0)}
	var alarm := book.open(Alarm.KIND_ANIMAL, PLAYER, &"ottavio", ArmedRules.Threat.BLADE, Vector3.ZERO, &"piazzetta", 10.0)
	alarm.animal = &"cane_ottavio"
	assert_true(alarm.is_minor(), "con una lama: grave, ma non è il terrore in paese")
	for id: StringName in [&"rosa", &"gigi"]:
		_saw(minds[id], &"killed_animal", &"ottavio", 10.0)
		book.sense(alarm, minds[id], true, 3.0, 10.0, rng)
	var now := _run(book, minds, positions, rng, 10.0, 30.0)
	var roles := [book.role_of(&"rosa"), book.role_of(&"gigi")]
	assert_true(roles.has(AlarmRules.Role.WARN), "uno dei due va dall'appuntato: %s" % [roles])
	assert_false(roles.has(AlarmRules.Role.FLEE), "nessuno scappa terrorizzato per un cane")
	var runner: StringName = &"rosa" if book.role_of(&"rosa") == AlarmRules.Role.WARN else &"gigi"
	book.tell(alarm, minds[runner], minds[&"cuccurullo"], now, rng)
	assert_true((minds[&"cuccurullo"] as NpcMind).memory.about(PLAYER).any(func(m: Memory) -> bool: return m.verb == &"killed_animal"), "l'appuntato sa della bestia")
	# un morto dopo non perde la vittima per un cane
	alarm.worsen(Alarm.KIND_DEATH, &"giulia", ArmedRules.Threat.BLADE)
	alarm.worsen(Alarm.KIND_ANIMAL, &"ottavio", ArmedRules.Threat.BLADE)
	assert_eq(alarm.victim, &"giulia")
	assert_eq(Alarm.from_dict(alarm.to_dict()).animal, &"cane_ottavio", "la bestia si salva")
	# una bestia solo ferita, anche da uno col fucile in mano: si denuncia, non si scappa
	var hurt := Alarm.new()
	hurt.kind = Alarm.KIND_ANIMAL
	hurt.threat = ArmedRules.Threat.GUN
	assert_false(hurt.is_minor())
	hurt.animal_hurt_only = true
	assert_true(hurt.is_minor())
	assert_true(Alarm.from_dict(hurt.to_dict()).animal_hurt_only)


## Affrontare in proporzione: contro un'arma da fuoco a distanza, per una scazzottata lo
## caccia, contro una lama gli va addosso; arrivato, la parte con le gambe è finita.
func test_confronting_is_proportionate() -> void:
	assert_eq(AlarmRules.confront_mode(false, true), AlarmRules.MODE_STANDOFF)
	assert_eq(AlarmRules.confront_mode(true, true), AlarmRules.MODE_STANDOFF)
	assert_eq(AlarmRules.confront_mode(true, false), AlarmRules.MODE_CHASE)
	assert_eq(AlarmRules.confront_mode(false, false), AlarmRules.MODE_ATTACK)
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var ernesto := _mind(&"ernesto")
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"giulia", ArmedRules.Threat.BLADE, Vector3.ZERO, &"piazzetta", 10.0)
	book.sense(alarm, ernesto, true, 5.0, 10.0, rng)
	alarm.note_of(&"ernesto").role = AlarmRules.Role.CONFRONT
	assert_eq(book.errand_of(&"ernesto"), alarm, "affrontare è una parte da fare con le gambe")
	book.confronted(alarm, &"ernesto", AlarmRules.MODE_ATTACK, 10.01)
	assert_eq(book.errand_of(&"ernesto"), null)
	assert_true(book.drain().any(func(e: Dictionary) -> bool: return e["kind"] == &"affronta"), "finisce nel registro")
	# chi è venuto ad affrontarlo per una cosa fatta a Giulia mena a mani nude
	assert_true(book.bare_handed(&"ernesto", PLAYER), "pugni contro la lama, non l'accetta")
	assert_false(book.bare_handed(&"ernesto", &"gigi"), "solo contro il colpevole")
	assert_true(AlarmNote.from_dict(alarm.note_of(&"ernesto").to_dict()).confronted, "si salva")
	# chi le ha prese lui si difende come decide Assault; chi non l'ha trovato non mena
	var giulia := _mind(&"giulia")
	book.sense(alarm, giulia, true, 0.0, 10.0, rng)
	alarm.note_of(&"giulia").confronted = true
	assert_false(book.bare_handed(&"giulia", PLAYER), "la vittima si difende con quello che ha")
	var ottavio := _mind(&"ottavio")
	book.sense(alarm, ottavio, true, 20.0, 10.0, rng)
	alarm.note_of(&"ottavio").role = AlarmRules.Role.CONFRONT
	book.confronted(alarm, &"ottavio", &"", 10.02)
	assert_false(book.bare_handed(&"ottavio", PLAYER), "non l'ha trovato: niente rissa")


## La lama resta in tasca anche se la rissa comincia prima di arrivargli davanti, o dopo
## averlo tenuto d'occhio da lontano perché aveva il fucile in mano.
func test_who_confronts_is_bare_handed_on_the_way_and_from_a_distance() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"giulia", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazzetta", 10.0)
	book.sense(alarm, _mind(&"ottavio"), true, 10.0, 10.0, rng)
	var note := alarm.note_of(&"ottavio")
	note.role = AlarmRules.Role.WATCH
	assert_false(book.bare_handed(&"ottavio", PLAYER), "chi guarda e basta non c'entra")
	note.role = AlarmRules.Role.CONFRONT
	assert_true(book.bare_handed(&"ottavio", PLAYER), "per strada")
	book.confronted(alarm, &"ottavio", AlarmRules.MODE_STANDOFF, 10.02)
	assert_eq(note.role, AlarmRules.Role.WATCH)
	assert_true(book.bare_handed(&"ottavio", PLAYER), "a distanza")


## Il giocatore ferma chi corre dall'appuntato: una volta sola, può minacciarlo o
## lasciarlo andare; lasciato andare riprende la corsa.
func test_the_messenger_can_be_stopped_once() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var rosa := _mind(&"rosa")
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"giulia", ArmedRules.Threat.BLADE, Vector3.ZERO, &"piazzetta", 10.0)
	book.sense(alarm, rosa, true, 5.0, 10.0, rng)
	var note := alarm.note_of(&"rosa")
	note.role = AlarmRules.Role.WARN
	var ctx := _talk_ctx(book, rng, false)
	assert_eq(AlarmTalk.stoppable(rosa, ctx), alarm)
	var s := _session(rosa, ctx, rng)
	assert_true(bool(s.alarm_ask.get("stop", false)) and s.npc_line != "", "fermata, gli dice la sua")
	assert_eq(s.options().size(), 2, "minacciarla o lasciarla andare")
	s.choose_option(_move(s, AlarmTalk.Move.REFUSE), ctx, rng)
	assert_true(s.over and not note.silenced)
	assert_true(AlarmTalk.stoppable(rosa, ctx) == null, "non la si ferma due volte")
	assert_true(book.drain().any(func(e: Dictionary) -> bool: return e["kind"] == &"messaggero_fermato"))


## L'appuntato sul posto raccoglie le versioni di chi ha vicino; chi è stato zittito tace.
func test_the_officer_collects_versions() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"rosa", &"gigi", &"cuccurullo"])
	var alarm := book.open(Alarm.KIND_SHOT, PLAYER, &"giulia", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazzetta", 10.0)
	book.sense(alarm, minds[&"cuccurullo"], false, 30.0, 10.0, rng)
	book.sense(alarm, minds[&"gigi"], true, 5.0, 10.0, rng)
	_saw(minds[&"gigi"], Gunfire.VERB_VILLAGE, &"giulia", 10.0)
	alarm.note_of(&"gigi").silenced = true
	var far := {&"rosa": Vector3(80, 0, 0), &"gigi": Vector3(3, 0, 0), &"cuccurullo": Vector3.ZERO}
	_run(book, minds, far, rng, 10.0, 3.0)
	assert_false(alarm.note_of(&"cuccurullo").knows_who(), "chi è stato zittito non gli dice niente")
	alarm.note_of(&"gigi").silenced = false
	_run(book, minds, far, rng, 10.01, 3.0)
	assert_true(alarm.note_of(&"cuccurullo").knows_who(), "sentito Gigi, adesso sa chi è stato")
	assert_true(alarm.is_warned())
	assert_true((minds[&"cuccurullo"] as NpcMind).memory.about(PLAYER).any(func(m: Memory) -> bool: return m.verb == Gunfire.VERB_VILLAGE), "con il ricordo")
	assert_true(book.drain().any(func(e: Dictionary) -> bool: return e["kind"] == &"versione"))


## Chi dorme e viene svegliato di soprassalto lascia il letto e per un po' non ci torna.
func test_a_sleeper_can_be_woken() -> void:
	var rng := seeded_rng()
	var gigi := _mind(&"gigi")
	var ctx := WorldContext.new()
	ctx.rng = rng
	ctx.hour = 3.0
	assert_false(gigi.wake(ctx, 1.0), "chi è sveglio non si sveglia")
	gigi.awake_until = ctx.total_hours() + 1.0
	var chosen := gigi.choose_action(ctx)
	assert_true(chosen == null or chosen.animation != &"dormire", "alle tre di notte, appena svegliato, non si rimette a dormire")
	assert_eq(MindSave.to_dict(gigi).get("awake_until"), gigi.awake_until)


## Il dopo: chi ha saputo di uno sparo resta in guardia per ore (porta a chiave), anche
## dopo che l'emergenza si è chiusa; per una scazzottata no. Si salva.
func test_the_village_stays_on_guard_afterwards() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"rosa", &"cuccurullo"])
	var rosa: NpcMind = minds[&"rosa"]
	rosa.household = Household.new()
	var positions := {&"rosa": Vector3.ZERO, &"cuccurullo": Vector3(200, 0, 0)}
	var alarm := book.open(Alarm.KIND_SHOT, PLAYER, &"", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazzetta", 10.0)
	book.sense(alarm, rosa, false, 20.0, 10.0, rng)
	_run(book, minds, positions, rng, 10.0, 5.0)
	assert_true(book.on_guard(&"rosa", 10.1) and rosa.household.is_cautious(), "in guardia, porta a chiave")
	book.step(10.0 + AlarmBook.EXPIRE_HOURS + 1.0, minds, positions, rng)
	assert_true(book.alarms.is_empty() and book.on_guard(&"rosa", 20.0), "l'emergenza è chiusa, la guardia no")
	assert_true(AlarmBook.from_dict(book.to_dict()).on_guard(&"rosa", 20.0), "si salva")
	book.step(40.0, minds, positions, rng)
	assert_false(book.on_guard(&"rosa", 40.0), "dopo un giorno passa")
	assert_eq(AlarmRules.guard_hours(Alarm.KIND_WOUND, true), 0.0, "una scazzottata non mette in guardia nessuno")


func test_fear_of_a_weapon_is_not_a_theft() -> void:
	var giulia := _mind(&"giulia")
	assert_eq(ArmedRules.situation_for(giulia, PLAYER, Hostility.Level.FLEEING), &"", "senza un motivo d'armi resta com'era")
	_saw(giulia, ArmedRules.VERB, &"", 10.0)
	assert_eq(ArmedRules.situation_for(giulia, PLAYER, Hostility.Level.FLEEING), &"arma_fuga")
	assert_eq(ArmedRules.situation_for(giulia, PLAYER, Hostility.Level.HOSTILE), &"arma_ostile")
	_saw(giulia, &"stole_from", &"giulia", 10.1)
	assert_eq(ArmedRules.situation_for(giulia, PLAYER, Hostility.Level.FLEEING), &"", "se gli ha anche rubato, il ladro resta ladro")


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


## Il dopo, seconda parte: finché resta in guardia chi non sa chi è stato ne parla con il
## giocatore e con gli altri, e col buio esce meno volentieri; chi sa che è stato lui no.
func test_afterwards_the_village_talks_about_it() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"rosa", &"ernesto", &"cuccurullo"])
	var rosa: NpcMind = minds[&"rosa"]
	var ernesto: NpcMind = minds[&"ernesto"]
	var positions := {&"rosa": Vector3.ZERO, &"ernesto": Vector3(5, 0, 0), &"cuccurullo": Vector3(200, 0, 0)}
	var ctx := _talk_ctx(book, rng, false)
	var t0 := ctx.total_hours()
	var alarm := book.open(Alarm.KIND_SHOT, PLAYER, &"", ArmedRules.Threat.GUN, Vector3.ZERO, &"piazzetta", t0)
	book.sense(alarm, rosa, false, 20.0, t0, rng)
	_run(book, minds, positions, rng, t0, 3.0)
	ctx.hour = 15.0
	var now := ctx.total_hours()
	assert_eq(AlarmAftermath.record(book, &"rosa", now).get("kind"), Alarm.KIND_SHOT)
	var fact := AlarmAftermath.talk_fact(rosa, ctx)
	assert_true(fact != null and fact.situation == &"dopo_non_si_sa", "chi non sa chi è stato lo racconta al giocatore")
	assert_eq(fact.values["quando"], "oggi")
	assert_true(WorldTalk.collect(rosa, ctx).any(func(f: TalkFact) -> bool: return f.kind == &"allarme"))
	assert_true(AlarmAftermath.talk_fact(ernesto, ctx) == null, "chi non ne sa niente non ne parla")
	# tra abitanti: al posto del tempo che fa
	var script := Chatter.script(rosa, ernesto, [], [] as Array[Memory], ctx)
	assert_true(script.any(func(r: Dictionary) -> bool: return r["situation"] == &"tra_allarme"), "ne parla con gli altri")
	# col buio fuori casa vale meno, di giorno e in casa no
	assert_eq(AlarmAftermath.night_factor(rosa, ctx, false, now), 1.0)
	ctx.hour = 21.0
	assert_eq(AlarmAftermath.night_factor(rosa, ctx, false, ctx.total_hours()), AlarmAftermath.NIGHT_OUT)
	assert_eq(AlarmAftermath.night_factor(rosa, ctx, true, ctx.total_hours()), 1.0)
	assert_eq(AlarmAftermath.night_factor(ernesto, ctx, false, ctx.total_hours()), 1.0)
	# se sa che è stato il giocatore non glielo racconta come una novità
	_saw(rosa, Gunfire.VERB_VILLAGE, &"", t0)
	assert_true(AlarmAftermath.talk_fact(rosa, ctx) == null, "a chi è stato non lo racconta")
	# si salva, e passa con la guardia
	assert_eq(AlarmBook.from_dict(book.to_dict()).after[&"rosa"]["kind"], Alarm.KIND_SHOT)
	book.step(now + 30.0, minds, positions, rng)
	assert_true(book.after.is_empty(), "finita la guardia non se lo porta più dietro")


## Dalla prova "porta sfondata" (13/12/2026): Ernesto passava di lì, ha sentito, ha
## sfondato la porta e rimesso in piedi Don Livio prima che qualcuno gridasse. Ora la
## vittima gli dice chi è stato, e la cosa arriva all'autorità.
func test_the_rescuer_learns_who_did_it() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"don_livio", &"ernesto", &"cuccurullo"])
	var positions := {&"don_livio": Vector3.ZERO, &"ernesto": Vector3(1, 0, 0), &"cuccurullo": Vector3(200, 0, 0)}
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"don_livio", ArmedRules.Threat.BLADE, Vector3.ZERO, &"casa_don_livio", 10.0)
	book.sense(alarm, minds[&"don_livio"], true, 0.0, 10.0, rng)
	assert_false(book.told_by_victim(&"nessuno", minds[&"ernesto"], 10.1, rng), "per uno che nessuno ha colpito non c'è niente da dire")
	assert_true(book.told_by_victim(&"don_livio", minds[&"ernesto"], 10.1, rng))
	var note := alarm.note_of(&"ernesto")
	assert_true(note != null and note.culprit == PLAYER, "Ernesto adesso sa chi è stato")
	_run(book, minds, positions, rng, 10.1, 60.0)
	assert_true(book.informed_of(&"don_livio").has(&"ernesto"))
	assert_true(alarm.notes.values().any(func(n: AlarmNote) -> bool: return n.role == AlarmRules.Role.WARN), "qualcuno corre dall'autorità")


## Dalla prova "porta sfondata" (13/12/2026): Ernesto ha visto e grida chi è stato prima
## di averne il ricordo. L'appuntato che lo sente sa il nome e ha anche il fatto, così ha
## un caso e lo cerca.
func test_the_officer_gets_the_fact_even_from_a_hasty_shout() -> void:
	var rng := seeded_rng()
	var book := AlarmBook.new()
	var minds := _minds([&"ernesto", &"cuccurullo"])
	var positions := {&"ernesto": Vector3.ZERO, &"cuccurullo": Vector3(6, 0, 0)}
	var alarm := book.open(Alarm.KIND_WOUND, PLAYER, &"don_livio", ArmedRules.Threat.BLADE, Vector3.ZERO, &"casa_don_livio", 10.0)
	book.sense(alarm, minds[&"ernesto"], true, 0.0, 10.0, rng)
	_run(book, minds, positions, rng, 10.0, 30.0)
	var officer: NpcMind = minds[&"cuccurullo"]
	assert_true(alarm.note_of(&"cuccurullo") != null and alarm.note_of(&"cuccurullo").culprit == PLAYER, "l'appuntato ha sentito chi è stato")
	assert_true(officer.memory.about(PLAYER).any(func(m: Memory) -> bool: return m.verb == &"hit"), "e ne ha il fatto")
	var case := Justice.case_for(officer, PLAYER, 0.0, {})
	assert_true(int(case["sanction"]) != Justice.Sanction.NONE, "quindi ha un caso e lo cerca")
