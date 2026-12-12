extends TestCase
## La percentuale di riuscita (Persuasion, scheda 18 sezione 6).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID

var ctx: WorldContext
var rng: RandomNumberGenerator


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	ctx.places[&"piazzetta"] = PlaceInfo.create(&"piazzetta", Vector3.ZERO)
	ctx.player_place = &"piazzetta"


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, {}, null, PlayerKnowledge.new())


func test_threshold_is_stable_and_changes_with_day_person_and_kind() -> void:
	var a := Persuasion.threshold(7, &"rosa", Persuasion.Kind.DECEIVE, 3)
	assert_almost(Persuasion.threshold(7, &"rosa", Persuasion.Kind.DECEIVE, 3), a, 0.0001, "stesso giorno, stessa soglia")
	var different := 0
	for other: float in [
			Persuasion.threshold(7, &"rosa", Persuasion.Kind.DECEIVE, 4),
			Persuasion.threshold(7, &"ernesto", Persuasion.Kind.DECEIVE, 3),
			Persuasion.threshold(7, &"rosa", Persuasion.Kind.CONVINCE, 3),
			Persuasion.threshold(8, &"rosa", Persuasion.Kind.DECEIVE, 3)]:
		if not is_equal_approx(other, a):
			different += 1
	assert_true(different >= 3, "giorno, persona, tipo e partita la cambiano")


func test_frequency_follows_the_percentage() -> void:
	# su tanti giorni e tanti abitanti, il 70% riesce circa 7 volte su 10
	for chance: float in [0.2, 0.5, 0.7, 0.9]:
		var ok := 0
		var total := 0
		for day in 200:
			for id: StringName in [&"rosa", &"ernesto", &"giulia", &"aldo", &"pina"]:
				ctx.day = day
				total += 1
				if Persuasion.passes(chance, id, Persuasion.Kind.CONVINCE, ctx):
					ok += 1
		assert_almost(float(ok) / total, chance, 0.06, "probabilità %.1f: riuscite %d su %d" % [chance, ok, total])
	ctx.day = 3


func test_never_sure_never_impossible() -> void:
	assert_eq(Persuasion.shown(0.0), 5)
	assert_eq(Persuasion.shown(1.0), 95)
	assert_eq(Persuasion.shown(0.62), 60)
	assert_eq(Persuasion.shown(0.63), 65)
	assert_eq(Persuasion.band(30), -1)
	assert_eq(Persuasion.band(50), 0)
	assert_eq(Persuasion.band(65), 1)
	var failed := 0
	var passed := 0
	for day in 400:
		ctx.day = day
		if not Persuasion.passes(1.0, &"rosa", Persuasion.Kind.CONVINCE, ctx):
			failed += 1
		if Persuasion.passes(0.0, &"rosa", Persuasion.Kind.CONVINCE, ctx):
			passed += 1
	ctx.day = 3
	assert_true(failed > 0 and failed < 60, "anche il sicuro ogni tanto va storto: %d" % failed)
	assert_true(passed > 0 and passed < 60, "anche l'impossibile ogni tanto riesce: %d" % passed)


func test_same_day_same_answer_and_facts_change_it() -> void:
	var rosa := _mind("rosa")
	rosa.relationship_with(ME).add_suspicion(30.0)
	var s := _start(rosa)
	var before := PressTalk.calm_chance(s, ctx)
	var first := Persuasion.passes(before, rosa.npc_id, Persuasion.Kind.CONVINCE, ctx)
	for i in 10:
		assert_eq(Persuasion.passes(before, rosa.npc_id, Persuasion.Kind.CONVINCE, ctx), first, "riprovare non cambia niente")
	# più stima: la probabilità sale
	rosa.relationship_with(ME).adjust_lasting(40.0, 40.0)
	assert_true(PressTalk.calm_chance(_start(rosa), ctx) > before)


func test_threat_shows_the_number_it_uses() -> void:
	# chi ha poco fegato si spaventa più facilmente di chi ne ha tanto
	var timid := _mind("giulia")
	timid.personality.impulsivity = 10.0
	timid.personality.trust = 80.0
	var bold := _mind("ernesto")
	bold.personality.impulsivity = 90.0
	bold.personality.trust = 10.0
	var s_timid := _start(timid)
	var s_bold := _start(bold)
	assert_true(Persuasion.threat_chance(s_timid, ctx) > Persuasion.threat_chance(s_bold, ctx) + 0.3)
	# la riga porta lo stesso numero
	s_timid.view = DialogueSession.View.PRESS
	var options := PressTalk.options(s_timid)
	Persuasion.annotate(options, s_timid, ctx)
	var seen := false
	for o in options:
		if o.act == PhraseActs.THREAT:
			seen = true
			assert_eq(o.chance, Persuasion.shown(Persuasion.threat_chance(s_timid, ctx)))
			assert_eq(o.chance_kind, Persuasion.Kind.INTIMIDATE)
			assert_true(Persuasion.hint(o).begins_with("Intimidire: %d%%" % o.chance))
		elif o.act == PhraseActs.FLIRT or o.act == PhraseActs.ACCUSE:
			assert_eq(o.chance, -1, "non è una prova")
	assert_true(seen)


func test_threat_outcome_follows_the_threshold() -> void:
	# su tanti giorni, il timido scappa quasi sempre e il duro quasi mai
	var fled := {"giulia": 0, "ernesto": 0}
	for day in 60:
		ctx.day = 100 + day
		for id: String in fled:
			var m := _mind(id)
			m.personality.impulsivity = 10.0 if id == "giulia" else 90.0
			m.personality.trust = 80.0 if id == "giulia" else 10.0
			m.personality.courage = 10.0 if id == "giulia" else 90.0
			var s := _start(m)
			var expected := Persuasion.passes(Persuasion.threat_chance(s, ctx), m.npc_id, Persuasion.Kind.INTIMIDATE, ctx)
			PressTalk.threaten(s, ctx, rng)
			assert_eq(m.hostility_toward(ME) == Hostility.Level.FLEEING, expected, "l'esito è quello della soglia")
			assert_true(s.over)
			if expected:
				fled[id] += 1
	ctx.day = 3
	assert_true(fled["giulia"] > 40, "il timido si spaventa quasi sempre: %s" % fled)
	assert_true(fled["ernesto"] < 15, "il duro quasi mai: %s" % fled)


func test_lie_number_ignores_what_the_player_cannot_know() -> void:
	var rosa := _mind("rosa")
	var item := ItemInstance.new()
	item.owner_id = &"ernesto"
	item.uid = 77
	var open := Persuasion.lie_chance(rosa, item, Challenge.Move.FOUND)
	assert_true(open > 0.2)
	# Rosa l'ha visto rubare: il numero a schermo non cambia, ma lei non ci crede mai
	var saw := Memory.new()
	saw.subject = ME
	saw.verb = &"stole_from"
	saw.object = &"ernesto"
	rosa.memory.add(saw)
	assert_almost(Persuasion.lie_chance(rosa, item, Challenge.Move.FOUND), open)
	assert_almost(Challenge.credibility(rosa, ME, item, Challenge.Move.FOUND), 0.0)


func test_deny_depends_on_whose_word_weighs_more() -> void:
	var rosa := _mind("rosa")
	var m := Memory.new()
	m.subject = ME
	m.verb = &"stole_from"
	m.object = &"ernesto"
	m.source = Memory.Source.HEARD
	m.heard_from = &"giulia"
	var even := Persuasion.deny_chance(rosa, m)
	rosa.relationship_with(&"giulia").adjust_lasting(0.0, 60.0)
	assert_true(Persuasion.deny_chance(rosa, m) < even, "si fida di chi gliel'ha detto")
	rosa.relationship_with(ME).adjust_lasting(0.0, 80.0)
	assert_true(Persuasion.deny_chance(rosa, m) > even, "si fida di più di te")


func _wrong(m: NpcMind, verb: StringName, weight: float) -> Memory:
	var w := Memory.new()
	w.subject = ME
	w.verb = verb
	w.object = m.npc_id
	w.emotional_weight = weight
	m.memory.add(w)
	return w


func test_grants_is_sure_at_the_ends_and_follows_the_threshold_between() -> void:
	assert_true(Persuasion.grants(1.0, &"rosa", ctx), "un sì sicuro")
	assert_false(Persuasion.grants(0.0, &"rosa", ctx), "un no sicuro")
	assert_eq(Persuasion.grants(0.5, &"rosa", ctx), Persuasion.passes(0.5, &"rosa", Persuasion.Kind.CONVINCE, ctx))
	assert_eq(Persuasion.shown_sure(0.0), 0)
	assert_eq(Persuasion.shown_sure(1.3), 100)
	assert_eq(Persuasion.shown_sure(0.52), Persuasion.shown(0.52))


func test_apology_weighs_the_wrong_and_a_grave_one_is_a_sure_no() -> void:
	var m := _mind("ernesto")
	var light := Persuasion.apology_chance(m, _wrong(m, &"insulted", -15.0))
	var heavy := Persuasion.apology_chance(m, _wrong(m, &"insulted", -45.0))
	assert_true(light > heavy and heavy > 0.0, "più pesa meno le accetta: %.2f, %.2f" % [light, heavy])
	assert_eq(Persuasion.apology_chance(m, _wrong(m, &"stole_from", -60.0)), 0.0, "un torto grave non si scusa a parole")


func test_apology_row_shows_the_number_it_uses() -> void:
	var m := _mind("ernesto")
	var w := _wrong(m, &"insulted", -40.0)
	var s := _start(m)
	var seen := false
	var options := s.options()
	Persuasion.annotate(options, s, ctx)
	for o in options:
		if o.kind == DialogueOption.Kind.APOLOGIZE:
			seen = true
			assert_eq(o.chance, Persuasion.shown_sure(Persuasion.apology_chance(m, w)))
			assert_eq(o.chance_kind, int(Persuasion.Kind.CONVINCE))
	assert_true(seen, "la riga delle scuse c'è")


func test_enter_follows_esteem_and_hostility_shuts_the_door() -> void:
	var m := _mind("rosa")
	var cold := Persuasion.enter_chance(m, 10.0)
	m.relationship_with(ME).adjust_lasting(30.0, 30.0)
	var warm := Persuasion.enter_chance(m, 10.0)
	assert_true(warm > cold, "chi ti stima apre più volentieri: %.2f -> %.2f" % [cold, warm])
	assert_true(Persuasion.enter_chance(m, 23.5) < warm, "di notte meno")
	m.relationship_with(ME).hostility = Hostility.Level.HOSTILE
	assert_eq(Persuasion.enter_chance(m, 10.0), 0.0, "chi ce l'ha con te non apre")
