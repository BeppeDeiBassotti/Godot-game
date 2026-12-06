extends TestCase
## Dialoghi per argomenti: livelli di sincerità, botta e risposta, memoria di
## cosa è stato detto, sblocchi, rifiuti, bugie, sospetto, opinioni e voci.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const NPCS := [&"ernesto", &"rosa", &"giulia", &"don_livio", &"ottavio", &"ines", &"michele", &"gigi", &"pina", &"nino", &"aldo", &"chiara", &"ettore", &"toni", &"cuccurullo", &"bill"]

var mind: NpcMind
var ctx: WorldContext
var books: Array[PhraseBook] = []
var know: PlayerKnowledge
var names := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia", &"don_livio": "Don", &"ottavio": "Ottavio"}


func _init() -> void:
	_use(&"ernesto")


func _use(npc: StringName) -> void:
	mind = NpcMind.from_definition(load("res://data/npcs/%s.tres" % npc))
	mind.voice = null  # qui si prova la logica, non la voce (test_voices.gd)
	mind.satisfaction = 70.0
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0
	books = [mind.phrase_book, BASE]
	know = PlayerKnowledge.new()


func _start() -> DialogueSession:
	return DialogueSession.start(mind, ctx, books, MENU, ctx.rng, names, load("res://data/dialogue/argomenti/%s.tres" % mind.npc_id), know)


func _topic(s: DialogueSession, id: StringName) -> DialogueTopic:
	return s.topics.find(id)


func _set_rapport(trust: float, affection: float = 0.0) -> void:
	var r := mind.relationship_with(AgentState.PLAYER_ID)
	r.trust = trust
	r.affection = affection
	r.suspicion = 0.0


func _option_ids(s: DialogueSession) -> Array[StringName]:
	var ids: Array[StringName] = []
	for o in s.options():
		if o.topic != null:
			ids.append(o.topic.id)
	return ids


func test_every_npc_has_topics_that_load() -> void:
	for npc: StringName in NPCS:
		var book: TopicBook = load("res://data/dialogue/argomenti/%s.tres" % npc)
		assert_not_null(book, "argomenti di %s" % npc)
		assert_true(book.topics.size() >= 4, "%s ha pochi argomenti" % npc)
		for t in book.topics:
			assert_true(t.question != "", "%s: domanda vuota" % t.id)
			assert_true(t.answer_surface != "" or t.answer_half != "" or t.answer_truth != "", "%s: nessuna risposta" % t.id)
			if t.parent_id != &"":
				assert_not_null(book.find(t.parent_id), "%s: padre %s inesistente" % [t.id, t.parent_id])


func test_every_unlock_can_be_learned_somewhere() -> void:
	# Ogni conoscenza richiesta da un argomento si impara da qualche parte
	# (un altro argomento o un oggetto raccolto): niente porte senza chiave.
	var taught := {}
	for npc: StringName in NPCS:
		var book: TopicBook = load("res://data/dialogue/argomenti/%s.tres" % npc)
		for t in book.topics:
			for id in t.teaches_surface + t.teaches_half + t.teaches_truth + t.lie_teaches:
				taught[id] = true
	for npc: StringName in NPCS:
		var book: TopicBook = load("res://data/dialogue/argomenti/%s.tres" % npc)
		for t in book.topics:
			for id in t.requires_knowledge:
				var is_item := String(id).begins_with("oggetto_")
				if is_item:
					assert_true(ResourceLoader.exists("res://data/items/%s.tres" % String(id).trim_prefix("oggetto_")), "%s: oggetto %s inesistente" % [t.id, id])
				else:
					assert_true(taught.has(id), "%s richiede %s, che nessuno insegna" % [t.id, id])


func test_answer_depth_follows_rapport() -> void:
	var s := _start()
	var t := _topic(s, &"e_legno")
	_set_rapport(0.0)
	assert_eq(s.ask_topic(t, ctx, ctx.rng), PlayerTalk.fill(t.answer_surface, mind, 10.0), "a uno sconosciuto la superficie")
	_set_rapport(30.0)
	s.ask_topic(t, ctx, ctx.rng)
	assert_eq(mind.topic_state(&"e_legno")["level"], 2, "con più intesa si apre")


func test_followup_appears_only_after_parent() -> void:
	var s := _start()
	assert_false(_option_ids(s).has(&"e_miniera_oggi"), "il seguito non c'è prima della domanda")
	s.ask_topic(_topic(s, &"e_miniera"), ctx, ctx.rng)
	assert_eq(s.view, DialogueSession.View.FOLLOWUP, "dopo la risposta, botta e risposta")
	assert_true(_option_ids(s).has(&"e_miniera_oggi"), "compare il seguito")


func test_repeating_gets_already_told_then_anger() -> void:
	var s := _start()
	var t := _topic(s, &"e_legno")
	_set_rapport(0.0)
	s.ask_topic(t, ctx, ctx.rng)
	var aff := mind.affection_for(AgentState.PLAYER_ID)
	var again := s.ask_topic(t, ctx, ctx.rng)
	assert_true(again.contains(t.answer_surface), "ripete quello che ha detto: %s" % again)
	s.ask_topic(t, ctx, ctx.rng)
	assert_true(mind.affection_for(AgentState.PLAYER_ID) < aff, "insistere lo spazientisce")
	for i in 3:
		s.ask_topic(t, ctx, ctx.rng)
	assert_true(s.over, "alla fine chiude la conversazione")


func test_topic_disappears_when_everything_is_said() -> void:
	var s := _start()
	_set_rapport(30.0)
	s.ask_topic(_topic(s, &"e_legno"), ctx, ctx.rng)
	s.view = DialogueSession.View.ROOT
	assert_false(_option_ids(s).has(&"e_legno"), "ha detto tutto: l'argomento sparisce")


func test_refusal_when_no_level_reached() -> void:
	var s := _start()
	var t := _topic(s, &"e_michele_notte")
	mind.topic_state(&"e_michele")["level"] = 1
	_set_rapport(0.0)
	var text := s.ask_topic(t, ctx, ctx.rng)
	assert_eq(text, LineGrammar.register(t.refusal, false), "a uno sconosciuto delle notti del figlio non dice niente")
	assert_eq(mind.topic_state(&"e_michele_notte")["level"], 0)


func test_knowledge_unlocks_topics_across_npcs() -> void:
	var s := _start()
	assert_false(_option_ids(s).has(&"e_notte"), "senza sapere niente non si può chiedere")
	# Rosa racconta che Ernesto esce di notte...
	_use(&"rosa")
	var k := PlayerKnowledge.new()
	know = k
	_set_rapport(20.0)
	var sr := _start()
	sr.ask_topic(_topic(sr, &"r_paese"), ctx, ctx.rng)
	assert_true(k.knows(&"ernesto_visto_notte"), "imparato da Rosa")
	# ...e con Ernesto compare la domanda nuova.
	_use(&"ernesto")
	know = k
	var se := _start()
	se.view = DialogueSession.View.ROOT
	assert_true(_option_ids(se).has(&"e_notte"), "sbloccato con Ernesto")


func test_found_item_unlocks_topic() -> void:
	_use(&"rosa")
	assert_false(_option_ids(_start()).has(&"r_vendere"))
	know.found_item(&"offerta_societa", 10.0)
	assert_true(_option_ids(_start()).has(&"r_vendere"), "le carte trovate aprono un argomento")


func test_found_clue_unlocks_topic() -> void:
	assert_false(_option_ids(_start()).has(&"e_grappa"), "senza indizi della grappa la domanda non c'è")
	know.find_clue(&"alambicco", 10.0, SecretRules.HOW_SEEN)
	assert_true(_option_ids(_start()).has(&"e_grappa"), "l'alambicco visto in cantina apre la domanda")


func test_truth_exposes_secret_and_teaches() -> void:
	var s := _start()
	mind.personality.morality = 100.0  # non mente
	var sec := mind.secret(&"non_sa_leggere")
	assert_eq(SecretRules.level(know, sec), SecretRules.Level.NONE)
	_set_rapport(100.0, 100.0)
	for i in 5:
		s.ask_topic(_topic(s, &"leggimi_la_bacheca"), ctx, ctx.rng)
		if mind.topic_state(&"leggimi_la_bacheca")["level"] == 3:
			break
	var st := mind.topic_state(&"leggimi_la_bacheca")
	assert_eq(st["level"], 3, "con piena fiducia arriva alla verità")
	assert_true(know.has_clue(&"leggimi_la_bacheca@non_sa_leggere"), "la mezza verità è l'indizio scritto per quell'argomento")
	if not bool(st["lied"]):
		assert_true(know.knows(&"ernesto_non_legge"), "il giocatore lo sa")
		assert_eq(SecretRules.level(know, sec), SecretRules.Level.KNOWS, "gliel'ha detto lui: adesso lo sa")
		assert_true(SecretRules.exposure(sec, {&"ernesto": mind}, SecretRules.level(know, sec)) > SecretRules.exposure(sec, {&"ernesto": mind}), "il segreto è più esposto")


func test_npc_can_lie_and_lie_is_consistent() -> void:
	mind.personality.morality = 0.0
	mind.relationship_with(AgentState.PLAYER_ID).suspicion = 60.0
	var lied := false
	for seed_value in 20:
		_use(&"ernesto")
		mind.personality.morality = 0.0
		var s := _start()
		var t := _topic(s, &"leggimi_la_bacheca")
		_set_rapport(100.0, 100.0)
		ctx.rng.seed = seed_value
		s.ask_topic(t, ctx, ctx.rng)
		if bool(mind.topic_state(&"leggimi_la_bacheca")["lied"]):
			lied = true
			assert_true(know.knows(&"ernesto_dice_letto"), "il giocatore si porta a casa la bugia")
			var again := s.ask_topic(t, ctx, ctx.rng)
			assert_true(again.contains(t.lie), "ripete la stessa bugia: %s" % again)
			break
	assert_true(lied, "un NPC senza scrupoli prima o poi mente")


func test_lie_can_be_confronted() -> void:
	know.learn(&"ernesto_dice_biella", &"ernesto", 1.0)
	var s := _start()
	assert_false(_option_ids(s).has(&"e_biella"), "senza la verità non si può smascherare")
	know.learn(&"grappa_di_ernesto_voce", &"toni", 2.0)
	assert_true(_option_ids(s).has(&"e_biella"), "con la verità da un altro sì")
	s.ask_topic(_topic(s, &"e_biella"), ctx, ctx.rng)
	assert_true(know.knows(&"ernesto_fa_grappa"), "ammette")


func test_questions_near_secret_raise_suspicion_and_are_remembered() -> void:
	var s := _start()
	s.take_facts()
	s.ask_topic(_topic(s, &"e_miniera"), ctx, ctx.rng)
	assert_true(s.suspicion() > 0.0, "domande sulla miniera: sospetto")
	var verbs: Array[StringName] = []
	for f in s.take_facts():
		verbs.append(f.verb)
	assert_true(verbs.has(&"asked_about"), "ricorda che il forestiero ha fatto domande")


func test_suspicion_fades_with_time() -> void:
	var r := mind.relationship_with(AgentState.PLAYER_ID)
	r.suspicion = 20.0
	r.drift_to_baseline(5.0)
	assert_true(r.suspicion < 20.0, "il sospetto cala col tempo")


func test_opinion_follows_real_relationship() -> void:
	var s := _start()
	mind.relationship_with(&"rosa").affection = -60.0
	mind.relationship_with(&"rosa").trust = 0.0
	var rng := seeded_rng()
	for i in 10:
		var line := PhraseBook.pick(books, &"opinione", mind, 10.0, rng, &"", &"rosa")
		assert_true(line.max_about_affection <= -10.0 or line.about_id == &"rosa", "opinione fuori tono: %s" % line.text)
	var text := s.opinion_of(&"rosa", ctx, ctx.rng)
	assert_true(text.contains("Rosa") or text != "", "parla di Rosa: %s" % text)


func test_npc_refuses_opinions_to_distrusted_player() -> void:
	var s := _start()
	_set_rapport(-50.0)
	var text := s.opinion_of(&"rosa", ctx, ctx.rng)
	var found := false
	for line in BASE.lines:
		found = found or (line.situation == &"opinione_rifiuto" and LineGrammar.register(line.text, false) == text)
	assert_true(found, "non parla degli altri: %s" % text)


func test_heard_rumor_can_be_retold_to_another_npc() -> void:
	var m := Memory.new()
	m.subject = &"rosa"
	m.verb = &"went_to"
	m.object = &"bosco"
	m.emotional_weight = 30.0
	mind.memory.add(m)
	_set_rapport(0.0, 100.0)
	var s := _start()
	for i in 5:
		s._used.clear()
		s._told.clear()
		s.choose(MENU.choices[2], ctx, ctx.rng)  # novità
		if know.rumors.knows(m.key()):
			break
	assert_true(know.rumors.knows(m.key()), "il giocatore si ricorda la voce")
	var k := know
	_use(&"giulia")
	var sg := DialogueSession.start(mind, ctx, books, MENU, ctx.rng, names, null, k)
	var tellable := false
	for o in sg.options():
		tellable = tellable or o.kind == DialogueOption.Kind.OPEN_TELL
	assert_true(tellable, "con Giulia si può raccontare")


func test_invented_rumor_about_listener_backfires() -> void:
	var s := _start()
	var tpl: RumorTemplate = MENU.invented_rumors[1]  # rubare
	var before := mind.affection_for(AgentState.PLAYER_ID)
	s.hear_rumor(s.invent(&"ernesto", tpl), ctx, ctx.rng)
	assert_true(mind.affection_for(AgentState.PLAYER_ID) < before - 10.0, "inventare cose su di lui, a lui: si arrabbia")
	assert_true(mind.relationship_with(AgentState.PLAYER_ID).has_tag(&"lied_about_me"))


func test_invented_rumor_that_is_true_makes_npc_suspicious() -> void:
	var s := _start()
	var tpl: RumorTemplate = MENU.invented_rumors[0]  # di notte alla miniera
	assert_true(tpl.true_for.has(&"ernesto"))
	s.hear_rumor(s.invent(&"ernesto", tpl), ctx, ctx.rng)
	assert_true(s.suspicion() >= 20.0, "come fa a saperlo?")


func test_false_rumor_reaching_subject_hurts_origin() -> void:
	# Il giocatore inventa una voce su Ernesto e la racconta a Rosa;
	# Rosa la racconta a Ernesto, che se la prende col giocatore.
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	rosa.relationship_with(AgentState.PLAYER_ID).trust = 100.0
	var sr := DialogueSession.start(rosa, ctx, books, MENU, ctx.rng, names, null, know)
	var fake := sr.invent(&"ernesto", MENU.invented_rumors[1])
	var believed := false
	for i in 10:
		sr.hear_rumor(fake, ctx, ctx.rng)
		if rosa.memory.knows(fake.key()):
			believed = true
			break
	assert_true(believed, "Rosa ci crede")
	var heard := rosa.memory.find_by_key(fake.key())
	assert_eq(heard.origin, AgentState.PLAYER_ID, "si sa chi l'ha messa in giro")
	var before := mind.affection_for(AgentState.PLAYER_ID)
	var retold := heard.retold(&"rosa", 0.0, ctx.rng)
	assert_true(RumorExchange.react_to_rumor_about_self(mind, retold), "Ernesto sa che è falsa")
	assert_true(mind.affection_for(AgentState.PLAYER_ID) < before, "e se la prende col giocatore")


func test_options_fit_number_keys() -> void:
	know.find_clue(&"alambicco", 1.0)
	know.find_clue(&"cristallo_azzurro", 1.0)
	know.learn(&"ernesto_dice_cantina", &"ernesto", 1.0)
	know.learn(&"ernesto_visto_notte", &"rosa", 1.0)
	var s := _start()
	assert_true(s.options().size() <= 9, "al massimo 9 righe")
	for v: int in DialogueSession.View.values():
		s.view = v as DialogueSession.View
		s._followup = _topic(s, &"e_miniera")
		s._invent_person = &"rosa"
		assert_true(s.options().size() <= 9, "vista %d: al massimo 9 righe" % v)


func test_first_question_near_secret_always_gets_an_answer() -> void:
	for seed_value in 15:
		_use(&"ernesto")
		var s := _start()
		_set_rapport(30.0)
		ctx.rng.seed = seed_value
		s.ask_topic(_topic(s, &"e_miniera"), ctx, ctx.rng)
		assert_true(int(mind.topic_state(&"e_miniera")["level"]) >= 1, "la prima volta risponde almeno in superficie (seme %d)" % seed_value)


func test_answer_about_someone_elses_secret_is_testimony() -> void:
	# Rosa non è dentro la miniera: quello che ha visto (le cartoline da Lugano) è la sua testimonianza.
	_use(&"rosa")
	_set_rapport(40.0)
	var s := _start()
	assert_true(mind.secret(&"miniera") == null, "la miniera non è un segreto di Rosa")
	s.ask_topic(_topic(s, &"r_sindaco"), ctx, ctx.rng)
	assert_true(know.knows(&"aldo_cartoline_lugano"))
	assert_true(know.has_clue(&"rosa@miniera"), "l'indizio scritto per Rosa")
	assert_eq(mind.relationship_with(AgentState.PLAYER_ID).suspicion, 0.0, "senza sensibilità non si insospettisce")


func test_every_told_clue_has_its_topic() -> void:
	# Gli indizi "detto da lui" dei segreti (tools/segreti/) puntano a un argomento del
	# padrone, sullo stesso segreto, con almeno una mezza verità che li faccia scattare.
	for s: Secret in SecretCatalog.shared().all():
		for c in s.clues:
			if c.kind != Clue.Kind.TOLD:
				continue
			var book: TopicBook = load("res://data/dialogue/argomenti/%s.tres" % s.owner_id)
			var t := book.find(c.ref)
			assert_not_null(t, "%s: manca l'argomento %s di %s" % [c.id, c.ref, s.owner_id])
			if t != null:
				assert_eq(t.secret_id, s.id, "%s: l'argomento parla di un altro segreto" % c.id)
				assert_true(t.answer_half != "" or t.answer_truth != "", "%s: niente mezza verità" % c.id)


func test_topics_name_only_real_secrets_and_clues() -> void:
	var cat := SecretCatalog.shared()
	for npc: StringName in NPCS:
		var book: TopicBook = load("res://data/dialogue/argomenti/%s.tres" % npc)
		for t in book.topics:
			if t.secret_id != &"":
				assert_not_null(cat.find(t.secret_id), "%s: segreto %s inesistente" % [t.id, t.secret_id])
			for c in t.requires_any_clue:
				assert_true(cat.clues.has(c), "%s: indizio %s inesistente" % [t.id, c])
