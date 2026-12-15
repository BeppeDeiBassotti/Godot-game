extends TestCase
## Il mini-modello delle frasi (PhraseModel, ModelReader) e le frasi scritte a mano
## fuori dalla sfida (FreeTalk, PressTalk): una frase capita porta alla riga giusta dei
## menu, e minacce, accuse e parole per calmare passano dal carattere.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const MODEL: PhraseModel = preload("res://data/dialogue/modello_frasi.tres")
const HAND_SET := "res://tools/frasi/prova_a_mano.tsv"
const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"ottavio": "Ottavio", &"don_livio": "Don Livio"}

var ctx: WorldContext
var player: AgentState
var rng: RandomNumberGenerator
var lex: PhraseReader.Lexicon
var reader: ModelReader


func _init() -> void:
	ctx = WorldContext.new()
	rng = seeded_rng()
	ctx.rng = rng
	ctx.day = 3
	ctx.hour = 15.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(ME)
	ctx.player = player
	for id: StringName in [&"piazzetta", &"osteria", &"chiesa", &"miniera"]:
		ctx.places[id] = PlaceInfo.new()
	ctx.player_place = &"piazzetta"
	lex = PhraseReader.Lexicon.new()
	lex.names = NAMES
	lex.listener = &"giulia"
	lex.hour = 15.0
	reader = ModelReader.new(MODEL)


func _mind(id: String) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = 70.0
	m.goals.goals.clear()
	m.first_goals.clear()
	m.agenda.entries.clear()
	ctx.npc_places[m.npc_id] = &"piazzetta"
	return m


func _start(m: NpcMind) -> DialogueSession:
	var s := DialogueSession.start(m, ctx, [m.phrase_book, BASE], MENU, rng, NAMES)
	s.player_inventory = player.inventory
	s.reader = reader
	return s


func _hand_set() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var f := FileAccess.open(HAND_SET, FileAccess.READ)
	while f != null and not f.eof_reached():
		var parts := f.get_line().split("\t")
		if parts.size() == 3:
			rows.append(parts)
	return rows


# --- Il modello --------------------------------------------------------------------

func test_model_loads_and_matches_its_size() -> void:
	assert_true(MODEL.is_ready())
	assert_eq(MODEL.act_weights.size(), MODEL.dim * MODEL.acts.size())
	assert_true(MODEL.acts.has("trovato") and MODEL.acts.has("minaccia") and MODEL.acts.has("fuori_tema"))


func test_hash_is_the_same_as_in_the_training_script() -> void:
	# valori calcolati con fnv1a() di tools/frasi/addestra.py
	assert_eq(PhraseModel.fnv1a("w:trovato"), 1526179751)
	assert_eq(PhraseModel.fnv1a("c:^ie"), 1863659148)


func test_model_understands_phrases_it_never_saw() -> void:
	var rows := _hand_set()
	assert_true(rows.size() >= 150, "le frasi scritte a mano ci sono")
	var right := 0
	for row in rows:
		var res := MODEL.classify(ModelReader.for_model(row[2], lex))
		if String(res["act"]) == row[0]:
			right += 1
	var share := float(right) / float(rows.size())
	assert_true(share >= 0.9, "capisce il %d%% delle frasi scritte a mano" % int(share * 100.0))


func test_model_agrees_with_keywords_on_the_challenge_phrases() -> void:
	var plain := KeywordReader.new()
	lex.owner = &"don_livio"
	for text: String in [
		"L'ho trovata per terra in piazza, ieri sera.", "me l'ha regalato Rosa tre giorni fa all'osteria",
		"Me l'ha dato il parroco stamattina", "È MIO, l'ho comprato anni fa!", "Ha ragione, glielo riporto subito",
		"non sono affari suoi", "me l'ha dato mio nonno", "L'ho trovato all'osteria ieri sera, era per terra",
	]:
		var a := plain.read(text, lex)
		var b := reader.read(text, lex)
		assert_eq(b.move, a.move, text)
		assert_eq(b.place, a.place, text)
		assert_eq(b.who, a.who, text)
		assert_almost(b.hours_ago, a.hours_ago, 0.01, text)


func test_model_understands_what_keywords_miss() -> void:
	var plain := KeywordReader.new()
	var text := "ci sono inciampato sopra sul sentiero"
	assert_eq(plain.read(text, lex).move, -1, "le parole chiave non ci arrivano")
	assert_eq(reader.read(text, lex).move, Challenge.Move.FOUND)
	assert_eq(reader.read("lho trovta x terra", lex).move, Challenge.Move.FOUND, "regge gli errori di battitura")


func test_without_a_model_the_keywords_still_work() -> void:
	var bare := ModelReader.new(null)
	assert_eq(bare.read("l'ho trovato in piazza", lex).move, Challenge.Move.FOUND)
	assert_eq(bare.read("dov'è Rosa?", lex).act, PhraseActs.ASK_WHERE)
	assert_eq(bare.read("posso entrare?", lex).act, PhraseActs.ENTER)


func test_nonsense_is_off_topic_or_nothing() -> void:
	for text: String in ["patate e cipolle", "il gatto è sul tavolo", "asdfgh"]:
		var c := reader.read(text, lex)
		assert_true(c.act == &"" or c.act == PhraseActs.OFF_TOPIC, "%s: %s" % [text, c.act])
		assert_eq(c.move, -1)


func test_a_threat_needs_near_certainty() -> void:
	assert_eq(reader.read("parla o ti ammazzo", lex).act, PhraseActs.THREAT)
	assert_true(reader.read("che freddo che fa, da ammazzare", lex).act != PhraseActs.THREAT)


# --- Dalla frase alla riga ----------------------------------------------------------

func test_typed_question_goes_to_the_same_rule_as_the_menu() -> void:
	var giulia := _mind("giulia")
	ctx.npc_places[&"rosa"] = &"osteria"
	var s := _start(giulia)
	assert_true(s.say_text("sai dov'è Rosa?", ctx, rng))
	assert_eq(s.last_claim.act, PhraseActs.ASK_WHERE)
	assert_true(String(s.last_situation).begins_with("chiedi_"), String(s.last_situation))
	assert_eq(s.asked, 1, "conta come una domanda di 'Chiedi di…'")


func test_typed_opinion_place_and_small_talk() -> void:
	var s := _start(_mind("giulia"))
	s.say_text("cosa pensi di Ernesto?", ctx, rng)
	assert_eq(FreeTalk.route(s, reader.read("cosa mi dici della miniera", lex)).place, &"miniera")
	assert_eq(FreeTalk.route(s, reader.read("come stai oggi?", lex)).choice.id, &"come_va")
	assert_eq(FreeTalk.route(s, reader.read("ti racconto una barzelletta", lex)).tone, ToneTalk.JOKE)
	s.say_text("ti racconto una barzelletta", ctx, rng)
	assert_true(s.tones.has(ToneTalk.JOKE))
	assert_true(String(s.last_situation).begins_with("tono_scherzo"), String(s.last_situation))


func test_typed_goodbye_ends_the_talk() -> void:
	var s := _start(_mind("giulia"))
	s.say_text("devo andare, ciao", ctx, rng)
	assert_true(s.over)


func test_typed_rumor_is_invented_like_from_the_menu() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	s.say_text("lo sai che Ernesto va di notte alla miniera?", ctx, rng)
	assert_eq(s.last_claim.act, PhraseActs.TELL)
	assert_false(String(s.last_situation).begins_with("scritto_"), "l'ha sentita come una voce: %s" % s.last_situation)
	assert_true(s.last_situation != &"")


func test_missing_name_or_nonsense_gets_an_answer_in_character() -> void:
	var s := _start(_mind("giulia"))
	s.say_text("il gatto è sul tavolo", ctx, rng)
	assert_eq(s.last_situation, &"scritto_non_capisce")
	assert_false(s.over)
	s.say_text("dove lo trovo?", ctx, rng)
	assert_true(s.last_situation in [&"scritto_chi", &"scritto_non_capisce"], String(s.last_situation))
	assert_eq(FreeTalk.why_not(s, reader.read("posso entrare?", lex)), &"scritto_non_ora", "non siamo alla porta")


func test_cannot_type_to_someone_busy() -> void:
	var s := _start(_mind("giulia"))
	s.busy = true
	assert_false(s.can_type())
	assert_false(s.say_text("ciao", ctx, rng))


# --- Pressione ---------------------------------------------------------------------

func test_threat_scares_the_meek_and_ends_the_talk() -> void:
	var livio := _mind("don_livio")
	livio.personality.impulsivity = 10.0
	livio.personality.trust = 80.0
	var before := livio.trust_for(ME)
	var s := _start(livio)
	s.say_text("parla o ti ammazzo", ctx, rng)
	assert_eq(s.last_situation, &"minaccia_paura")
	assert_true(s.over)
	assert_true(livio.trust_for(ME) < before)
	assert_eq(livio.hostility_toward(ME), Hostility.Level.FLEEING)
	var told := false
	for m in s.pending_facts:
		told = told or m.verb == PressTalk.VERB_INTIMIDATED  # a mani vuote: una prepotenza
	assert_true(told, "e lo racconterà")
	for verb: StringName in [PressTalk.VERB_THREAT, PressTalk.VERB_INTIMIDATED]:
		assert_true(MemoryText.VERBS.has(verb) and MindMemory.JUDGED.has(verb), String(verb))
	assert_eq(Offense.GRADES[PressTalk.VERB_INTIMIDATED], Offense.Grade.NUISANCE, "non è violenza")


func test_threat_is_a_challenge_for_the_fierce() -> void:
	var ernesto := _mind("ernesto")
	ernesto.personality.impulsivity = 90.0
	ernesto.personality.trust = 10.0
	ernesto.personality.sociability = 10.0
	var s := _start(ernesto)
	s.say_text("ti spacco la faccia", ctx, rng)
	assert_eq(s.last_situation, &"minaccia_sfida")
	assert_eq(ernesto.hostility_toward(ME), Hostility.Level.HOSTILE)


func test_calm_words_lower_hostility_once() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	s.say_text("calmati, non voglio guai", ctx, rng)
	assert_eq(s.last_situation, &"calma_niente", "non c'era niente da calmare")
	var rel := giulia.relationship_with(ME)
	Hostility.raise(rel, Hostility.Level.WARNING)
	rel.trust = 100.0
	rel.affection = 100.0
	giulia.personality.sociability = 100.0
	assert_true(PressTalk.calm_chance(s, ctx) >= 0.9)
	var calmed := false
	for i in 6:
		s.pressed.clear()
		Hostility.raise(rel, Hostility.Level.WARNING)
		PressTalk.calm(s, ctx, rng)
		calmed = calmed or s.last_situation == &"calma_bene"
		if s.last_situation == &"calma_bene":
			assert_true(Hostility.rank(rel.hostility as Hostility.Level) < Hostility.rank(Hostility.Level.WARNING))
			break
	assert_true(calmed)
	PressTalk.calm(s, ctx, rng)
	assert_eq(s.last_situation, &"calma_niente", "una volta per conversazione")


func test_accusing_someone_with_a_secret_rattles_them() -> void:
	var giulia := _mind("giulia")
	assert_true(PressTalk.has_something_to_hide(giulia), "ha un segreto")
	var s := _start(giulia)
	var before := s.suspicion()
	s.say_text("stai mentendo, confessa", ctx, rng)
	assert_eq(s.last_situation, &"accusa_nega")
	assert_true(s.suspicion() > before)
	s.say_text("sei stato tu, lo so", ctx, rng)
	assert_eq(s.last_situation, &"accusa_basta")
	assert_true(s.over, "la seconda volta chiude")


func test_accusing_someone_with_nothing_to_hide_offends() -> void:
	var giulia := _mind("giulia")
	giulia.secrets.clear()
	var s := _start(giulia)
	var before := giulia.affection_for(ME)
	s.say_text("sei una ladra", ctx, rng)
	assert_eq(s.last_situation, &"accusa_offeso")
	assert_true(giulia.affection_for(ME) < before)


func test_every_new_line_has_a_fallback_and_acts_have_words() -> void:
	for id: StringName in FreeTalk.LINES:
		assert_true(String(id).begins_with("scritto_"))
	for act: String in MODEL.acts:
		assert_true(PhraseActs.MOVES.has(StringName(act)) or Claim.ACT_WORDS.has(StringName(act)), act)


# --- Quando si può scrivere, e le righe di "Cambia registro…" ------------------------

func test_typing_is_only_for_answering_a_question() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	assert_false(s.is_asked())
	assert_false(s.can_type(), "senza una domanda dell'abitante il campo non c'è")
	s.pending_invite = ctx.total_hours() + 4.0
	assert_true(s.can_type() and s.awaits_yes_or_no())
	s.pending_invite = -1.0
	s.pending_ask = &"patata"
	assert_true(s.can_type() and s.awaits_yes_or_no())
	s.pending_ask = &""
	s.challenge = {"item": null}
	assert_true(s.can_type())
	assert_false(s.awaits_yes_or_no(), "una cosa d'altri non è una domanda da sì o no")
	s.over = true
	assert_false(s.can_type())


func test_an_invitation_is_answered_in_your_own_words() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	s.pending_invite = floorf(ctx.total_hours() / 24.0) * 24.0 + 20.0
	s.say_text("che tempo fa a Milano", ctx, rng)
	assert_eq(s.last_situation, &"scritto_si_o_no")
	assert_true(s.pending_invite >= 0.0, "la domanda resta aperta")
	s.say_text("ti ammazzo", ctx, rng)
	assert_eq(s.last_situation, &"scritto_si_o_no", "con una domanda aperta non si parla d'altro")
	assert_false(s.over)
	s.say_text("volentieri, ci sarò", ctx, rng)
	assert_eq(s.last_situation, &"invito_si")
	assert_true(s.pending_invite < 0.0)
	assert_false(s.can_type())


func test_change_of_register_is_a_menu() -> void:
	var giulia := _mind("giulia")
	var s := _start(giulia)
	s.view = DialogueSession.View.CHAT
	var chat := s.options()
	assert_true(chat.size() <= DialogueSession.MAX_ROWS)
	assert_eq(chat[-1].kind, DialogueOption.Kind.BACK)
	assert_eq(chat[-2].kind, DialogueOption.Kind.OPEN_PRESS)
	s.choose_option(chat[-2], ctx, rng)
	var acts: Array = s.options().filter(func(o: DialogueOption) -> bool: return o.kind == DialogueOption.Kind.PRESS).map(func(o: DialogueOption) -> StringName: return o.act)
	assert_true(acts.has(PhraseActs.FLIRT) and acts.has(PhraseActs.ACCUSE) and acts.has(PhraseActs.THREAT))
	assert_false(acts.has(PhraseActs.CALM), "non c'è niente da calmare")
	Hostility.raise(giulia.relationship_with(ME), Hostility.Level.WARNING)
	assert_true(PressTalk.options(s).any(func(o: DialogueOption) -> bool: return o.act == PhraseActs.CALM))


## "Ti ammazzo" dalla riga di Cambia registro è una minaccia vera anche a mani vuote
## (richiesta dell'utente del 15/12/2026); "Parla, o finisce male" no.
func test_a_death_threat_is_a_real_threat_even_empty_handed() -> void:
	var gigi := _mind("gigi")
	var s := _start(gigi)
	s.view = DialogueSession.View.PRESS
	var all := s.options()
	Persuasion.annotate(all, s, ctx)
	var rows: Array = all.filter(func(o: DialogueOption) -> bool: return o.act == PhraseActs.DEATH_THREAT)
	assert_eq(rows.size(), 1)
	assert_true(String(rows[0].label).contains("ammazzo"))
	assert_true(rows[0].chance > 0, "con la percentuale di intimidire")
	s.choose_option(rows[0], ctx, rng)
	assert_true(s.over)
	var verbs := s.pending_facts.map(func(m: Memory) -> StringName: return m.verb)
	assert_true(verbs.has(PressTalk.VERB_THREAT), "minaccia vera: %s" % [verbs])
	assert_false(verbs.has(PressTalk.VERB_INTIMIDATED))


func test_register_rows_follow_the_same_rules() -> void:
	var livio := _mind("don_livio")
	livio.personality.impulsivity = 10.0
	livio.personality.trust = 80.0
	var s := _start(livio)
	s.view = DialogueSession.View.PRESS
	var threat: DialogueOption = PressTalk.options(s).filter(func(o: DialogueOption) -> bool: return o.act == PhraseActs.THREAT)[0]
	assert_true(s.choose_option(threat, ctx, rng))
	assert_eq(s.last_situation, &"minaccia_paura")
	assert_true(s.over)
	var rosa := _mind("rosa")
	rosa.relationship_with(ME).chemistry = 0.05
	var s2 := _start(rosa)
	var flirt: DialogueOption = PressTalk.options(s2).filter(func(o: DialogueOption) -> bool: return o.act == PhraseActs.FLIRT)[0]
	s2.choose_option(flirt, ctx, rng)
	assert_true(String(s2.last_situation).begins_with("flirt_"), String(s2.last_situation))
	for act: StringName in PressTalk.LABELS:
		assert_true(String(PressTalk.LABELS[act]) != "")
