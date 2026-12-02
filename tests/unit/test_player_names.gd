extends TestCase
## Il nome del giocatore (PlayerNames, PlayerAlias, NameTalk): a ogni presentazione il
## giocatore dice il nome che vuole, l'abitante lo chiama così; i nomi passano di bocca
## in bocca e chi se ne ritrova due se ne accorge e ne chiede conto.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var rng: RandomNumberGenerator
var knowledge: PlayerKnowledge


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 15.0
	ctx.items = ItemRegistry.new()
	ctx.player = AgentState.create(ME)
	for id: StringName in [&"piazzetta", &"osteria"]:
		ctx.places[id] = PlaceInfo.new()
	ctx.player_place = &"piazzetta"
	knowledge = PlayerKnowledge.new()
	knowledge.knows_everyone = false  # come nella partita vera


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	m.intentions = IntentionBook.new()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	return DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES, null, knowledge)


## Presenta il giocatore a `m` con il nome `name` (prima conversazione).
func _introduce(m: NpcMind, name: String) -> DialogueSession:
	var s := _start(m)
	assert_eq(s.name_question, NameTalk.ASK, "dopo la presentazione chiede il nome: " + s.npc_line)
	s.say_text("Mi chiamo %s" % name, ctx, rng)
	return s


## Due abitanti si raccontano come si chiama il forestiero (ci riprovano finché capita).
func _gossip(a: NpcMind, b: NpcMind) -> Array[Memory]:
	for i in 40:
		var told := PlayerNames.gossip(a, b, rng, ctx.total_hours())
		if not told.is_empty():
			return told
	return [] as Array[Memory]


func _kinds(s: DialogueSession) -> Array:
	return s.options().map(func(o: DialogueOption) -> int: return o.kind)


func _row(s: DialogueSession, kind: DialogueOption.Kind, name: String = "") -> DialogueOption:
	for o in s.options():
		if o.kind == kind and (name == "" or o.spoken_name == name):
			return o
	return null


# --- presentarsi -----------------------------------------------------------------

func test_after_introducing_himself_he_asks_your_name() -> void:
	var rosa := _mind("rosa")
	var s := _start(rosa)
	assert_eq(s.name_question, NameTalk.ASK)
	assert_true(s.is_asked() and s.can_type(), "il nome si scrive: il campo compare")
	assert_false(s.awaits_yes_or_no())
	assert_true(_kinds(s).has(DialogueOption.Kind.NAME_REFUSE), "si può anche non dirlo")


func test_the_name_you_give_is_how_he_calls_you() -> void:
	var rosa := _mind("rosa")
	var s := _introduce(rosa, "marco")
	assert_eq(rosa.player_alias.name, "Marco", "con la maiuscola")
	assert_eq(String(knowledge.aliases[&"rosa"]), "Marco")
	assert_true(s.npc_line.contains("Marco"), s.npc_line)
	assert_eq(s.name_question, &"", "domanda chiusa")
	var facts := s.take_facts()
	assert_true(facts.any(func(m: Memory) -> bool: return m.verb == PlayerNames.VERB_GIVEN and String(m.object) == "Marco"), "il nome detto è un fatto")
	# la volta dopo lo saluta per nome
	rosa.last_player_talk = -100.0
	var again := _start(rosa)
	assert_eq(again.name_question, &"", "non lo chiede più")
	assert_true(again.npc_line.contains("Marco"), again.npc_line)


func test_a_question_instead_of_a_name_drops_the_question() -> void:
	var rosa := _mind("rosa")
	var s := _start(rosa)
	s.say_text("ma dove sono?", ctx, rng)
	assert_eq(s.name_question, &"")
	assert_eq(rosa.player_alias.name, "")


func test_reading_a_written_name() -> void:
	assert_eq(PlayerNames.read_name("mi chiamo marco"), "Marco")
	assert_eq(PlayerNames.read_name("Sono Anna Maria, piacere"), "Anna Maria")
	assert_eq(PlayerNames.read_name("Pino."), "Pino")
	assert_eq(PlayerNames.read_name("Ciao! Io sono Luigi e tu?"), "Luigi")
	assert_eq(PlayerNames.read_name("il mio nome è Bond, James Bond"), "Bond")
	assert_eq(PlayerNames.read_name("..."), "")


func test_a_villager_name_or_a_rude_one_is_not_accepted() -> void:
	var ernesto := _mind("ernesto")
	var s := _start(ernesto)
	s.say_text("Sono Rosa", ctx, rng)
	assert_eq(s.last_situation, &"nome_gia_preso")
	assert_eq(ernesto.player_alias.name, "")
	assert_eq(s.name_question, NameTalk.ASK, "aspetta ancora il nome vero")
	s.say_text("mi chiamo stronzo", ctx, rng)
	assert_eq(s.last_situation, &"nome_volgare")
	assert_eq(ernesto.player_alias.name, "")
	s.say_text("Ugo", ctx, rng)
	assert_eq(ernesto.player_alias.name, "Ugo")


func test_refusing_leaves_you_the_stranger_and_you_can_tell_later() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	assert_true(s.choose_option(_row(s, DialogueOption.Kind.NAME_REFUSE), ctx, rng))
	assert_true(giulia.player_alias.refused)
	assert_eq(s.name_question, &"")
	assert_true(giulia.relationships[ME].suspicion > 0.0)
	s.view = DialogueSession.View.CHAT
	var offer := _row(s, DialogueOption.Kind.NAME_OFFER)
	assert_not_null(offer, "nelle chiacchiere si può dire il nome dopo")
	s.choose_option(offer, ctx, rng)
	assert_eq(s.name_question, NameTalk.ASK)
	s.say_text("Teo", ctx, rng)
	assert_eq(giulia.player_alias.name, "Teo")
	assert_false(giulia.player_alias.refused)


func test_names_already_used_are_quick_rows() -> void:
	_introduce(_mind("rosa"), "Marco")
	var s := _start(_mind("ottavio"))
	var row := _row(s, DialogueOption.Kind.NAME_SAY, "Marco")
	assert_not_null(row, "il nome già usato con Rosa è una riga pronta")
	s.choose_option(row, ctx, rng)
	assert_eq(s.mind.player_alias.name, "Marco")


# --- il paese ne parla -------------------------------------------------------------

func test_same_name_everywhere_raises_no_doubt() -> void:
	var rosa := _mind("rosa")
	var giulia := _mind("giulia")
	_introduce(rosa, "Marco")
	_introduce(giulia, "Marco")
	var told := _gossip(rosa, giulia)
	assert_false(told.is_empty(), "il nome del forestiero si racconta")
	assert_eq(giulia.player_alias.doubt, PlayerAlias.Doubt.NONE)
	assert_eq(rosa.player_alias.doubt, PlayerAlias.Doubt.NONE)
	assert_eq(PlayerNames.third_person(rosa), "Marco")


func test_two_names_compared_make_them_suspicious() -> void:
	var rosa := _mind("rosa")
	var giulia := _mind("giulia")
	_introduce(rosa, "Marco")
	_introduce(giulia, "Luigi")
	var before: float = giulia.relationships[ME].suspicion if giulia.relationships.has(ME) else 0.0
	var told := _gossip(rosa, giulia)
	assert_false(told.is_empty())
	var who_heard: NpcMind = giulia if told[0].heard_from == &"rosa" else rosa
	assert_eq(who_heard.player_alias.doubt, PlayerAlias.Doubt.NOTICED, "se ne accorge")
	assert_true(who_heard.relationships[ME].suspicion > before)
	assert_true(who_heard.memory.knows("%s|%s|%s" % [ME, PlayerNames.VERB_TWO, "Luigi e Marco" if who_heard == giulia else "Marco e Luigi"]), "e ne nasce una voce")
	assert_true(who_heard.regard_for(ME) < 0.0, "gira con due nomi: pesa sulla stima")
	assert_eq(PlayerNames.third_person(who_heard), "quello che si fa chiamare %s" % who_heard.player_alias.name)
	# nel copione della chiacchierata chi ascolta salta su
	var lines := Chatter.script(rosa, giulia, [], told, ctx, NAMES)
	assert_true(lines.any(func(r: Dictionary) -> bool: return r["situation"] == &"tra_nome_diverso"), "«Luigi? A me ha detto Marco!»")


func test_the_rumor_about_two_names_spreads_and_hurts_regard() -> void:
	var rosa := _mind("rosa")
	var giulia := _mind("giulia")
	var ottavio := _mind("ottavio")
	_introduce(rosa, "Marco")
	_introduce(giulia, "Luigi")
	_gossip(rosa, giulia)
	var knower: NpcMind = giulia if giulia.player_alias.doubt == PlayerAlias.Doubt.NOTICED else rosa
	var two: Memory = null
	for m in knower.memory.about(ME):
		if m.verb == PlayerNames.VERB_TWO:
			two = m
	assert_not_null(two)
	var heard := two.retold(knower.npc_id, 0.0, rng)
	ottavio.memory.add(heard)
	PlayerNames.on_heard(ottavio, heard, ctx.total_hours())
	assert_true(ottavio.relationships[ME].suspicion > 0.0)
	assert_true(ottavio.regard_for(ME) < 0.0)
	assert_true(MemoryText.describe(heard, NAMES).contains("Marco e Luigi") or MemoryText.describe(heard, NAMES).contains("Luigi e Marco"))


func test_a_stranger_heard_of_is_asked_if_he_is_that_one() -> void:
	var rosa := _mind("rosa")
	var ernesto := _mind("ernesto")
	_introduce(rosa, "Marco")
	_gossip(rosa, ernesto)
	assert_eq(PlayerNames.heard_names(ernesto), ["Marco"] as Array[String])
	assert_eq(PlayerNames.third_person(ernesto), "quel Marco")
	var s := _start(ernesto)
	assert_eq(s.last_situation, &"chiedi_nome_sentito")
	s.say_text("No, io sono Piero", ctx, rng)
	assert_eq(ernesto.player_alias.name, "Piero")
	assert_eq(ernesto.player_alias.doubt, PlayerAlias.Doubt.NOTICED, "se ne accorge subito")
	assert_eq(s.name_question, NameTalk.CLEAR, "e chiede spiegazioni sul momento")
	assert_true(_kinds(s).has(DialogueOption.Kind.NAME_NICKNAME))


# --- chiedere conto ---------------------------------------------------------------

## Rosa sa "Marco", Giulia "Luigi"; Giulia ha sentito di Marco e se n'è accorta.
func _caught() -> NpcMind:
	knowledge = PlayerKnowledge.new()
	knowledge.knows_everyone = false
	var rosa := _mind("rosa")
	var giulia := _mind("giulia")
	_introduce(rosa, "Marco")
	_introduce(giulia, "Luigi")
	var heard := PlayerNames.given(&"rosa", "Marco", ctx.total_hours()).retold(&"rosa", 0.0, rng)
	giulia.memory.add(heard)
	assert_true(PlayerNames.on_heard(giulia, heard, ctx.total_hours()))
	return giulia


func test_next_time_he_asks_you_to_explain() -> void:
	var giulia := _caught()
	var s := _start(giulia)
	assert_eq(s.name_question, NameTalk.CLEAR, s.npc_line)
	assert_true(s.npc_line.contains("Luigi") and s.npc_line.contains("Marco"), s.npc_line)
	assert_true(s.can_type())
	assert_not_null(_row(s, DialogueOption.Kind.NAME_SAY, "Luigi"))
	assert_not_null(_row(s, DialogueOption.Kind.NAME_SAY, "Marco"))


func test_confessing_the_other_name_changes_it_and_is_remembered() -> void:
	var giulia := _caught()
	var s := _start(giulia)
	s.choose_option(_row(s, DialogueOption.Kind.NAME_SAY, "Marco"), ctx, rng)
	assert_eq(s.last_situation, &"nome_cambiato")
	assert_eq(giulia.player_alias.name, "Marco")
	assert_eq(String(knowledge.aliases[&"giulia"]), "Marco")
	assert_eq(giulia.player_alias.doubt, PlayerAlias.Doubt.CLEARED)
	assert_true(s.take_facts().any(func(m: Memory) -> bool: return m.verb == PlayerNames.VERB_FALSE))


func test_a_nickname_works_only_with_some_rapport() -> void:
	var giulia := _caught()
	var s := _start(giulia)
	s.say_text("ma è un soprannome", ctx, rng)
	assert_eq(giulia.player_alias.doubt, PlayerAlias.Doubt.LIAR, "appena conosciuto e già sospetto: non ci crede")
	assert_eq(PlayerNames.third_person(giulia), "quello che si fa chiamare Luigi")
	var friend := _caught()
	friend.relationship_with(ME).adjust_lasting(40.0, 40.0)
	var s2 := _start(friend)
	s2.choose_option(_row(s2, DialogueOption.Kind.NAME_NICKNAME), ctx, rng)
	assert_eq(friend.player_alias.doubt, PlayerAlias.Doubt.CLEARED)


func test_yet_another_name_makes_it_worse() -> void:
	var giulia := _caught()
	var before: float = giulia.relationships[ME].suspicion
	var s := _start(giulia)
	s.say_text("Mi chiamo Gennaro", ctx, rng)
	assert_eq(s.last_situation, &"nome_ancora_altro")
	assert_eq(giulia.player_alias.doubt, PlayerAlias.Doubt.LIAR)
	assert_true(giulia.relationships[ME].suspicion > before)
	assert_eq(giulia.player_alias.name, "Luigi", "il nome che sa resta quello")


func test_a_liar_greets_you_with_a_doubt() -> void:
	var giulia := _caught()
	var s := _start(giulia)
	s.choose_option(_row(s, DialogueOption.Kind.NAME_REFUSE), ctx, rng)
	assert_eq(giulia.player_alias.doubt, PlayerAlias.Doubt.LIAR)
	giulia.last_player_talk = -100.0
	var again := _start(giulia)
	assert_eq(again.name_question, &"", "ha già chiesto: non insiste")
	assert_true(again.npc_line.contains("Luigi") and again.npc_line.contains("davvero"), "lo saluta col dubbio: " + again.npc_line)


# --- dati e salvataggio -------------------------------------------------------------

func test_a_name_heard_is_not_a_person_to_ask_about() -> void:
	var m := PlayerNames.given(&"rosa", "Marco", 1.0).retold(&"rosa", 0.0, rng)
	knowledge.hear(m)
	assert_false(knowledge.people.has(&"Marco"))
	assert_true(MemoryText.describe(m, NAMES).begins_with("il forestiero dice di chiamarsi Marco"))


func test_alias_and_names_used_survive_a_save() -> void:
	var giulia := _caught()
	var s := _start(giulia)
	s.say_text("è un soprannome", ctx, rng)
	var data: Dictionary = JSON.parse_string(JSON.stringify(MindSave.to_dict(giulia)))
	var copy := _mind("giulia")
	MindSave.load_dict(copy, data)
	assert_eq(copy.player_alias.name, "Luigi")
	assert_eq(copy.player_alias.doubt, giulia.player_alias.doubt)
	assert_eq(copy.player_alias.counted, giulia.player_alias.counted)
	var pk := PlayerKnowledge.from_dict(JSON.parse_string(JSON.stringify(knowledge.to_dict())))
	assert_eq(String(pk.aliases[&"giulia"]), "Luigi")
	var used := pk.names_used()
	used.sort()
	var expected := knowledge.names_used()
	expected.sort()
	assert_eq(used, expected)
