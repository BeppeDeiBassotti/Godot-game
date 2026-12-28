extends TestCase
## I ricordi lunghi nelle battute (OldMemories) e le battute scritte per un segreto preciso
## (SecretTalk, PhraseBook.precise).

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID

var ctx: WorldContext


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 40
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	ctx.places[&"piazza"] = PlaceInfo.new()
	ctx.player_place = &"piazza"


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 60.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazza"
	return m


func _did(m: NpcMind, verb: StringName, object: StringName, weight: float, days_ago: float, times: int = 1) -> Memory:
	var fact := Memory.new()
	fact.subject = ME
	fact.verb = verb
	fact.object = object
	fact.emotional_weight = weight
	fact.game_time = ctx.total_hours() - days_ago * 24.0
	fact.times = times
	fact.salience = MemoryStore.FORGET_THRESHOLD
	m.memory.add(fact)
	return fact


func test_only_old_facts_come_back() -> void:
	var ines := _mind("ines")
	_did(ines, &"hit", &"ines", -40.0, 1.0)
	assert_true(OldMemories.talk_fact(ines, ctx) == null)
	ines.memory.memories.clear()
	_did(ines, &"hit", &"ines", -40.0, 20.0)
	var f := OldMemories.talk_fact(ines, ctx)
	assert_eq(f.situation, &"passato_botte")
	assert_eq(f.values["quando"], "qualche settimana fa")


func test_strongest_first_and_rarely() -> void:
	var ines := _mind("ines")
	_did(ines, &"insulted", &"ines", -20.0, 10.0)
	_did(ines, &"saved", &"ines", 70.0, 30.0)
	var f := OldMemories.talk_fact(ines, ctx)
	assert_eq(f.situation, &"passato_salvato")
	ines.told_player[f.key] = ctx.day
	assert_true(OldMemories.talk_fact(ines, ctx) == null)
	ctx.day += 1
	assert_eq(OldMemories.talk_fact(ines, ctx).situation, &"passato_insulto", "il giorno dopo tocca all'altro")
	ctx.day += OldMemories.EVERY_DAYS
	assert_eq(OldMemories.talk_fact(ines, ctx).situation, &"passato_salvato", "dopo un po' torna fuori")


func test_apology_makes_it_water_under_the_bridge() -> void:
	var ines := _mind("ines")
	var insult := _did(ines, &"insulted", &"ines", -20.0, 10.0)
	insult.apologized = true
	assert_eq(OldMemories.situation(ines, insult), &"passato_perdonato")
	var shot := _did(ines, &"shot_in_village", &"piazza", -80.0, 10.0)
	shot.apologized = true
	assert_eq(OldMemories.situation(ines, shot), &"passato_spari", "uno sparo in piazza non si perdona con due parole")


func test_habit_and_facts_done_to_others() -> void:
	var ines := _mind("ines")
	assert_eq(OldMemories.situation(ines, _did(ines, &"chatted_nicely", &"ines", 6.0, 0.5, MemoryStore.HABIT_TIMES)), &"passato_abitudine")
	assert_eq(OldMemories.family_of(_did(ines, &"knocked_out", &"rosa", -70.0, 9.0), &"ines"), &"passato_botte_altri")
	assert_eq(OldMemories.family_of(_did(ines, &"insulted", &"rosa", -20.0, 9.0), &"ines"), &"", "gli insulti agli altri non se li porta dietro")


func test_who_hides_the_hurt_keeps_quiet() -> void:
	var aldo := _mind("aldo")
	_did(aldo, &"insulted", &"aldo", -30.0, 10.0)
	assert_true(OldMemories.talk_fact(aldo, ctx) == null)
	_did(aldo, &"knocked_out", &"aldo", -80.0, 10.0)
	assert_eq(OldMemories.talk_fact(aldo, ctx).situation, &"passato_botte", "un segno lo dice anche lui")


func test_the_opening_says_it() -> void:
	var ines := _mind("ines")
	_did(ines, &"saved", &"ines", 70.0, 30.0)
	var s := DialogueSession.start(ines, ctx, [ines.voice.book, BASE], MENU, ctx.rng, {})
	assert_eq(s.last_situation, &"passato_salvato", s.npc_line)
	assert_false(s.npc_line.contains("{"), s.npc_line)


func test_each_secret_has_its_own_words() -> void:
	for secret in SecretCatalog.shared().all():
		for holder in secret.holders():
			var m := _mind(String(holder))
			for situation: StringName in [&"segreto_ammette", &"segreto_nega", &"segreto_grato", &"ricatto_paga"]:
				var line := PhraseBook.pick([m.voice.book], situation, m, 10.0, ctx.rng, secret.id)
				assert_eq(line.need_id, secret.id, "%s, %s su %s" % [holder, situation, secret.id])


func test_officer_has_words_for_every_crime() -> void:
	var officer := _mind("cuccurullo")
	for secret in SecretCatalog.shared().all():
		if secret.holders().has(&"cuccurullo") or not (Justice.ARREST_HOURS.has(secret.fact_verb) or Justice.fine_for(secret.fact_verb) > 0):
			continue
		for situation: StringName in [&"denuncia_presa", &"denuncia_parole"]:
			assert_eq(PhraseBook.pick([officer.voice.book], situation, officer, 10.0, ctx.rng, secret.id).need_id, secret.id, "%s: %s" % [situation, secret.id])


func test_a_secret_line_is_not_repeated_at_once() -> void:
	var m := _mind("don_livio")
	var first := PhraseBook.pick([m.voice.book], &"segreto_nega", m, 10.0, ctx.rng, &"gemello")
	PlayerTalk.note_said(m, StringName(first.text))
	assert_true(PhraseBook.pick([m.voice.book], &"segreto_nega", m, 10.0, ctx.rng, &"gemello").text != first.text, "la stessa frase due volte")
