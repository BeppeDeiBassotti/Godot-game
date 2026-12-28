extends TestCase
## Il copione di una chiacchierata tra abitanti (sim/dialogue/chatter.gd): mette in fila
## quello che si sono detti davvero, con il saluto che viene dal legame.

var rosa: NpcMind
var ottavio: NpcMind
var ctx: WorldContext
var rng: RandomNumberGenerator
const NAMES := {&"rosa": "Rosa", &"ottavio": "Ottavio", &"giulia": "Giulia"}


func _init() -> void:
	rng = seeded_rng()
	ctx = WorldContext.new()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 10.0
	rosa = _mind("rosa")
	ottavio = _mind("ottavio")


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	return m


func _situations(lines: Array[Dictionary]) -> Array[StringName]:
	var out: Array[StringName] = []
	for l in lines:
		out.append(l["situation"])
	return out


func _script(said: Array = [], told: Array[Memory] = []) -> Array[Dictionary]:
	return Chatter.script(rosa, ottavio, said, told, ctx, NAMES)


func test_every_line_has_a_fallback_a_listener_and_a_known_situation() -> void:
	var lines := _script()
	assert_true(lines.size() >= 3 and lines.size() <= Chatter.MAX_LINES)
	for l in lines:
		assert_true(Chatter.LINES.has(l["situation"]), String(l["situation"]))
		assert_true(String(l["fallback"]) != "")
		assert_true(l["values"].has(Challenge.LISTENER))
		assert_true(l["who"] != l["values"][Challenge.LISTENER], "nessuno parla da solo")
	assert_eq(lines[0]["who"], &"rosa", "comincia chi ha attaccato discorso")
	assert_eq(lines[1]["who"], &"ottavio")
	assert_eq(lines[0]["values"]["chi"], "Ottavio")


func test_greeting_follows_the_bond() -> void:
	assert_eq(_script()[0]["situation"], &"tra_saluto")
	rosa.relationship_with(&"ottavio").attraction = 60.0
	assert_eq(_script()[0]["situation"], &"tra_saluto_cotta")
	rosa.relationship_with(&"ottavio").add_tag(Bonds.TAG_COUPLE)
	assert_eq(_script()[0]["situation"], &"tra_saluto_coppia")
	ottavio.relationship_with(&"rosa").adjust_lasting(-80.0, 0.0)
	assert_eq(_script()[1]["situation"], &"tra_saluto_rancore", "lui ce l'ha con lei")


func test_small_talk_when_there_is_nothing_else() -> void:
	var s := _situations(_script())
	assert_true(s.has(&"tra_tempo_sereno") or s.has(&"tra_tempo_nebbia"), str(s))
	assert_true(s.has(&"tra_congedo"))
	rosa.satisfaction = 20.0
	assert_true(_situations(_script()).has(&"tra_giu"))


func test_a_rumor_is_told_with_its_memory_and_a_reaction() -> void:
	var m := Memory.new()
	m.subject = &"giulia"
	m.verb = &"debts"
	m.heard_from = &"rosa"
	m.reliability = 0.8
	var lines := _script([], [m] as Array[Memory])
	var told: Dictionary = lines[2]
	assert_eq(told["situation"], &"tra_voce")
	assert_eq(told["who"], &"rosa")
	assert_true(told["memory"] == m, "la battuta porta la voce: chi origlia la impara")
	assert_true(String(told["values"]["voce"]).contains("Giulia"))
	assert_eq(lines[3]["situation"], &"tra_voce_crede")
	assert_eq(lines[3]["who"], &"ottavio")
	m.reliability = 0.2
	assert_eq(_script([], [m] as Array[Memory])[3]["situation"], &"tra_voce_dubbio")


func test_what_they_had_in_mind_is_said_with_the_answer() -> void:
	var said := [{"who": &"ottavio", "to": &"rosa", "kind": Intention.COURT, "answer": SocialIntentions.INVITE_REFUSED, "reason": ""}]
	var s := _situations(_script(said))
	assert_eq(s[2], &"tra_corte")
	assert_eq(s[3], &"tra_invito_no")
	said = [{"who": &"rosa", "to": &"ottavio", "kind": Intention.TELL_OFF, "answer": &"", "reason": ""}]
	var lines := _script(said)
	assert_eq(lines[2]["situation"], &"tra_sfuriata")
	assert_true(String(lines[2]["values"]["motivo"]) != "")
	assert_eq(lines[3]["situation"], &"tra_sfuriata_risposta")


func test_meet_logs_who_said_what() -> void:
	var m := Memory.new()
	m.subject = &"ottavio"
	m.verb = &"insulted"
	m.object = &"rosa"
	m.emotional_weight = -80.0
	m.game_time = ctx.total_hours()
	rosa.memory.add(m)
	rosa.personality.impulsivity = 80.0
	SocialIntentions.update(rosa, ctx)
	var said: Array = []
	var kinds := SocialIntentions.meet(rosa, ottavio, ctx.total_hours(), said)
	assert_true(kinds.has(Intention.TELL_OFF))
	assert_eq(said.size(), 1)
	assert_eq(said[0]["who"], &"rosa")
	assert_eq(said[0]["kind"], Intention.TELL_OFF)
	var lines := _script(said)
	assert_true(String(lines[2]["values"]["motivo"]).contains("insultato"), String(lines[2]["values"]["motivo"]))


func test_greetings_are_once_a_day() -> void:
	var now := ctx.total_hours()
	assert_true(_situations(_script()).has(&"tra_congedo"))
	Chatter.note_spoken(rosa, ottavio, now)
	assert_eq(_script().size(), 0, "già salutati e niente di nuovo: silenzio")
	Chatter.note_spoken(rosa, ottavio, now - Chatter.AGAIN_AFTER_HOURS - 0.1)
	assert_eq(_situations(_script()), [&"tra_due_parole"] as Array[StringName], "dopo un po' due parole, senza saluto")
	Chatter.note_spoken(rosa, ottavio, now - 24.0)
	assert_true(_situations(_script()).has(&"tra_congedo"), "il giorno dopo ci si saluta di nuovo")


func test_news_is_told_even_after_the_greeting() -> void:
	Chatter.note_spoken(rosa, ottavio, ctx.total_hours())
	var s := _situations(_script([{"who": &"rosa", "kind": Intention.THANK, "answer": &"", "reason": ""}]))
	assert_eq(s, [&"tra_grazie", &"tra_grazie_risposta"] as Array[StringName])


func test_lines_said_aloud_are_remembered() -> void:
	var book := PhraseBook.new()
	for t: String in ["uno", "due", "tre"]:
		var l := DialogueLine.new()
		l.situation = &"tra_congedo"
		l.text = t
		book.lines.append(l)
	var said := {}
	for i in 3:
		said[PlayerTalk.choose_line([book] as Array[PhraseBook], &"tra_congedo", rosa, ctx.total_hours(), ctx.hour, seeded_rng(i)).text] = true
	assert_eq(said.size(), 3, "tre congedi di fila, tre frasi diverse")
