extends TestCase
## Le missioni con i finali (QuestEnding, docs/sistemi/missioni.md): i dati stanno in
## piedi (abitanti, segreti, indizi, scene e finali che esistono davvero), le righe dei
## finali compaiono solo quando valgono le condizioni e solo con l'abitante giusto, una
## missione si chiude da sola quando una scena scritta a mano finisce in un certo modo,
## il finale si salva, e le conseguenze sono richieste che le porte delle scene sanno
## eseguire.

const BASE: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
const MENU: DialogueMenu = preload("res://data/dialogue/scelte_base.tres")
const INK_DIR := "res://data/dialogue/ink/"
const P := AgentState.PLAYER_ID
const CARDS := &"carte_del_giovedi"
## Le missioni sui segreti del paese (oltre ai porcini, che è a consegna).
const WITH_ENDINGS: Array[StringName] = [&"posta_di_toni", &"lettera_della_maestra", &"carte_del_giovedi", &"cose_sparite", &"il_cuoco"]
## Oltre queste parole una battuta non sta comoda nella finestra.
const MAX_WORDS := 75

var ctx: WorldContext
var player: AgentState
var knowledge: PlayerKnowledge
var minds: Dictionary = {}


func _init() -> void:
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 3
	ctx.hour = 10.0
	ctx.items = ItemRegistry.new()
	player = AgentState.create(P)
	ctx.player = player
	ctx.quests = QuestLog.new()
	ctx.quest_defs = QuestRules.load_all()
	ctx.secrets = SecretBook.new()
	ctx.scenes = SceneBook.new()
	knowledge = PlayerKnowledge.new()
	knowledge.catalog = SecretCatalog.shared()


func _mind(id: StringName) -> NpcMind:
	if not minds.has(id):
		var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		m.voice = null
		minds[id] = m
		knowledge.meet(id, 0.0)
	return minds[id]


func _talk(id: StringName) -> DialogueSession:
	var mind := _mind(id)
	var s := DialogueSession.start(mind, ctx, [mind.phrase_book, BASE], MENU, ctx.rng, {}, null, knowledge)
	s.name_question = &""
	return s


func _rows(s: DialogueSession, kind: DialogueOption.Kind) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for o in s.options():
		if o.kind == kind:
			out.append(o)
	return out


func _ending_row(s: DialogueSession, ending_id: StringName) -> DialogueOption:
	for o in _rows(s, DialogueOption.Kind.QUEST_END):
		if o.answer == ending_id:
			return o
	return null


## Il giocatore sa per certo del mazzo segnato (due indizi che insieme bastano).
func _know_the_deck() -> void:
	knowledge.find_clue(&"mazzo_segnato", 1.0)
	knowledge.find_clue(&"lente_in_tasca", 1.0)


## Le scene in Ink: id -> finali, e tutti i segni che lasciano.
func _ink() -> Dictionary:
	var endings := {}
	var flags: Array[String] = []
	for file in DirAccess.get_files_at(INK_DIR):
		if not file.ends_with(".ink"):
			continue
		var text := FileAccess.get_file_as_string(INK_DIR + file)
		var found: Array[String] = [String(SceneBook.LEFT_HALFWAY)]
		for part in text.split("#finale ").slice(1):
			found.append(part.split(" ")[0].strip_edges())
		for part in text.split("#segno ").slice(1):
			flags.append(part.split(" ")[0].strip_edges())
		endings[file.trim_suffix(".ink")] = found
	return {"endings": endings, "flags": flags}


func _check_gates(gates: Array[SceneGate], where: String, ink: Dictionary) -> void:
	var catalog := SecretCatalog.shared()
	var clues := {}
	for s in catalog.all():
		clues[Clue.confessed_id(s.id)] = true
		for c in s.clues:
			clues[c.id] = true
	for g in gates:
		assert_not_null(g, where)
		if g == null:
			continue
		if not g.any_of.is_empty():
			_check_gates(g.any_of, where, ink)
			continue
		match g.kind:
			SceneGate.SECRET, SceneGate.DENOUNCED:
				assert_not_null(catalog.find(g.key), "%s: il segreto '%s' non esiste" % [where, g.key])
			SceneGate.CLUE:
				assert_true(clues.has(g.key), "%s: l'indizio '%s' non esiste" % [where, g.key])
			SceneGate.ITEM:
				assert_not_null(ItemDefinition.find(g.key), "%s: l'oggetto '%s' non esiste" % [where, g.key])
			SceneGate.FLAG:
				assert_true((ink["flags"] as Array).has(String(g.key)), "%s: nessuna scena lascia il segno '%s'" % [where, g.key])
			SceneGate.ENDING:
				var pair := String(g.key).split(":")
				assert_true((ink["endings"] as Dictionary).has(pair[0]), "%s: la scena '%s' non esiste" % [where, pair[0]])
				assert_true(((ink["endings"] as Dictionary).get(pair[0], []) as Array).has(pair[1]), "%s: la scena '%s' non finisce con '%s'" % [where, pair[0], pair[1]])
			_:
				assert_true(false, "%s: condizione '%s' non prevista nelle missioni" % [where, g.kind])


func _check_effect(e: SceneEffect, where: String) -> void:
	assert_not_null(e, where)
	if e == null:
		return
	assert_true(SceneEffect.KINDS.has(e.kind), "%s: effetto sconosciuto '%s'" % [where, e.kind])
	for who: StringName in [e.subject, e.object]:
		if who != &"":
			assert_true(ResourceLoader.exists("res://data/npcs/%s.tres" % who), "%s: l'abitante '%s' non esiste" % [where, who])
	match e.kind:
		SceneEffect.GIVE:
			assert_not_null(ItemDefinition.find(e.key), "%s: l'oggetto '%s' non esiste" % [where, e.key])
		SceneEffect.REVEAL, SceneEffect.PACT:
			assert_not_null(SecretCatalog.shared().find(e.key), "%s: il segreto '%s' non esiste" % [where, e.key])
		SceneEffect.REMEMBER, SceneEffect.FACT:
			assert_true(MemoryText.VERBS.has(e.key), "%s: il verbo '%s' non ha una frase" % [where, e.key])
		SceneEffect.CLUE:
			assert_true(String(e.key).contains("@"), "%s: indizio '%s'" % [where, e.key])
		SceneEffect.LATER:
			_check_effect(e.later, where + " (dopo)")
	if e.kind == SceneEffect.REVEAL or e.kind == SceneEffect.FACT:
		for word in e.text.split(" ", false):
			assert_true(word == "paese" or word == "presenti" or ResourceLoader.exists("res://data/npcs/%s.tres" % word), "%s: '%s' non è un abitante" % [where, word])


func test_the_quests_are_sound_data() -> void:
	var ink := _ink()
	for id in WITH_ENDINGS:
		var def: QuestDefinition = ctx.quest_defs.get(id)
		assert_not_null(def, "data/missioni/%s.tres" % id)
		if def == null:
			continue
		assert_true(ResourceLoader.exists("res://data/npcs/%s.tres" % def.giver), "%s: chi la dà esiste" % id)
		assert_true(def.after == &"" or ctx.quest_defs.has(def.after), "%s: la missione di prima esiste" % id)
		assert_true(def.endings.size() >= 3, "%s: almeno tre modi di finirla" % id)
		assert_eq(def.objectives.back().kind, QuestObjective.Kind.DECIDE, "%s: l'ultimo passo è la scelta" % id)
		for moment: String in ["offerta", "accettata", "rifiutata", "promemoria"]:
			assert_true(String(def.lines.get(moment, "")) != "", "%s: la battuta '%s'" % [id, moment])
			assert_true(String(def.lines.get(moment, "")).split(" ", false).size() <= MAX_WORDS, "%s: '%s' è troppo lunga" % [id, moment])
		_check_gates(def.offer_when, "%s, proposta" % id, ink)
		for o in def.objectives:
			assert_true(o.text != "", "%s: un passo senza testo" % id)
			if o.kind == QuestObjective.Kind.WHEN:
				assert_false(o.when.is_empty(), "%s, passo %s: senza condizioni sarebbe sempre fatto" % [id, o.id])
				_check_gates(o.when, "%s, passo %s" % [id, o.id], ink)
		var seen := {}
		var by_talking := 0
		for e in def.endings:
			var where := "%s, finale %s" % [id, e.id]
			assert_false(seen.has(e.id), where + ": id doppio")
			seen[e.id] = true
			assert_true(e.title != "" and e.epilogue != "", where + ": titolo ed epilogo per il menu")
			assert_false(e.when.is_empty(), where + ": senza condizioni si chiuderebbe subito")
			assert_false(e.effects.is_empty(), where + ": deve lasciare qualcosa nel paese")
			_check_gates(e.when, where, ink)
			for fx in e.effects:
				_check_effect(fx, where)
			if e.npc != &"":
				by_talking += 1
				assert_true(ResourceLoader.exists("res://data/npcs/%s.tres" % e.npc), where + ": l'abitante esiste")
				assert_true(e.label != "" and e.line != "", where + ": la riga e la risposta")
				assert_true(e.line.split(" ", false).size() <= MAX_WORDS, where + ": la risposta è troppo lunga")
				assert_eq(e.line.count("<<"), e.line.count(">>"), where + ": parentesi")
		assert_true(by_talking >= 1, "%s: almeno un finale si sceglie parlando" % id)


func test_offered_by_the_giver_in_order() -> void:
	var toni := _mind(&"toni")
	toni.relationship_with(P).affection = 40.0
	var asks := _rows(_talk(&"toni"), DialogueOption.Kind.QUEST_ASK)
	assert_eq(asks.size(), 1, "una proposta alla volta")
	assert_eq(asks[0].quest.id, &"porcini_toni", "prima i porcini")
	ctx.quests.start(&"porcini_toni", 1.0)
	assert_true(_rows(_talk(&"toni"), DialogueOption.Kind.QUEST_ASK).is_empty(), "la posta aspetta che i porcini siano finiti")
	ctx.quests.finish(&"porcini_toni", 2.0)
	asks = _rows(_talk(&"toni"), DialogueOption.Kind.QUEST_ASK)
	assert_eq(asks.size(), 1)
	assert_eq(asks[0].quest.id, &"posta_di_toni", "poi la posta")
	assert_eq(asks[0].label, "Aspetti qualcuno, Tóni?")


func test_not_offered_when_the_scene_already_settled_it() -> void:
	var chiara := _mind(&"chiara")
	chiara.relationship_with(P).affection = 30.0
	assert_eq(_rows(_talk(&"chiara"), DialogueOption.Kind.QUEST_ASK).size(), 1, "Chiara chiede della lettera")
	ctx.scenes.played[&"la_posta_di_oggi"] = {"ending": &"torino", "day": 2, "path": []}
	assert_true(_rows(_talk(&"chiara"), DialogueOption.Kind.QUEST_ASK).is_empty(), "se la lettera l'ha già avuta non te lo chiede")


## Nessuna missione viene proposta quando un suo finale automatico vale già: si
## chiuderebbe appena usciti dal dialogo, con il premio, senza aver fatto niente.
func test_never_offered_with_an_automatic_ending_already_open() -> void:
	var tried := 0
	for id in WITH_ENDINGS:
		var def: QuestDefinition = ctx.quest_defs[id]
		for e in def.endings:
			if e.npc != &"":
				continue
			ctx.quests = QuestLog.new()
			if def.after != &"":
				ctx.quests.start(def.after, 0.0)
				ctx.quests.finish(def.after, 0.0)
			ctx.secrets = SecretBook.new()
			ctx.scenes = SceneBook.new()
			_mind(def.giver).relationship_with(P).affection = 40.0
			var before := _rows(_talk(def.giver), DialogueOption.Kind.QUEST_ASK)
			assert_true(before.size() == 1 and before[0].quest.id == id, "%s: prima viene proposta" % id)
			for g in e.when:
				match g.kind:
					SceneGate.ENDING:
						var parts := String(g.key).split(":")
						ctx.scenes.played[StringName(parts[0])] = {"ending": StringName(parts[1]), "day": 2, "path": []}
					SceneGate.DENOUNCED:
						ctx.secrets.fire(StringName(g.key), SecretTalk.DENOUNCED)
					SceneGate.FLAG:
						ctx.scenes.flags.append(StringName(g.key))
			var values := QuestFacts.collect(_mind(def.giver), ctx, knowledge, player)
			assert_true(e.is_open(values), "%s/%s: il test sa far valere il finale" % [id, e.id])
			for o in _rows(_talk(def.giver), DialogueOption.Kind.QUEST_ASK):
				assert_true(o.quest.id != id, "%s: non va proposta se «%s» vale già" % [id, e.id])
			tried += 1
	assert_true(tried >= 9, "provati tutti i finali automatici (%d)" % tried)
	ctx.quests = QuestLog.new()
	ctx.secrets = SecretBook.new()
	ctx.scenes = SceneBook.new()


func test_ending_rows_need_knowledge_and_the_right_person() -> void:
	_mind(&"gigi").relationship_with(P).affection = 30.0
	var s := _talk(&"gigi")
	s.choose_option(_rows(s, DialogueOption.Kind.QUEST_ASK)[0], ctx, ctx.rng)
	assert_true(s.npc_line.contains("dottore"), "spiega: " + s.npc_line)
	s.choose_option(_rows(s, DialogueOption.Kind.QUEST_YES)[0], ctx, ctx.rng)
	assert_true(ctx.quests.is_active(CARDS))
	assert_true(_rows(_talk(&"gigi"), DialogueOption.Kind.QUEST_END).is_empty(), "senza sapere niente non c'è niente da dire")
	assert_eq(_rows(_talk(&"gigi"), DialogueOption.Kind.QUEST_TURN_IN).size(), 1, "ma ci si torna sopra")
	assert_true(_rows(_talk(&"ettore"), DialogueOption.Kind.QUEST_END).is_empty())
	var rows := QuestRules.progress(ctx.quest_defs[CARDS], ctx.quests, player, knowledge, null, 0.0, QuestFacts.collect(null, ctx, knowledge, player))
	assert_false(bool(rows[0]["done"]), "il primo passo è da fare")
	_know_the_deck()
	rows = QuestRules.progress(ctx.quest_defs[CARDS], ctx.quests, player, knowledge, null, 0.0, QuestFacts.collect(null, ctx, knowledge, player))
	assert_true(bool(rows[0]["done"]), "saputo del mazzo, il primo passo è fatto")
	assert_false(bool(rows[1]["done"]), "dell'incasso non sa ancora")
	assert_false(bool(rows[2]["done"]), "la scelta non è mai fatta da sola")
	assert_not_null(_ending_row(_talk(&"gigi"), &"detto_a_gigi"), "a Gigi lo può dire")
	var doctor := _talk(&"ettore")
	assert_not_null(_ending_row(doctor, &"terapia"), "al dottore può proporre di rimediare")
	assert_not_null(_ending_row(doctor, &"soci"), "o di fare a metà")
	assert_true(_rows(_talk(&"rosa"), DialogueOption.Kind.QUEST_END).is_empty(), "a Rosa niente: dell'incasso non sa")
	assert_true(_rows(_talk(&"ines"), DialogueOption.Kind.QUEST_END).is_empty(), "e chi non c'entra non ha righe")


func test_choosing_an_ending_closes_the_quest() -> void:
	ctx.quests.start(CARDS, 1.0)
	_know_the_deck()
	var heard: Array = []
	ctx.quests.ended.connect(func(quest: StringName, how: StringName, npc: StringName) -> void: heard.append([quest, how, npc]))
	var s := _talk(&"ettore")
	s.choose_option(_ending_row(s, &"terapia"), ctx, ctx.rng)
	assert_true(s.npc_line.contains("terapia"), "il dottore risponde: " + s.npc_line)
	assert_true(ctx.quests.is_done(CARDS))
	assert_eq(ctx.quests.ending_of(CARDS), &"terapia")
	assert_eq(heard, [[CARDS, &"terapia", &"ettore"]], "il paese viene avvisato, una volta")
	assert_true(_rows(_talk(&"ettore"), DialogueOption.Kind.QUEST_END).is_empty(), "chiusa: le righe spariscono")
	assert_true(_rows(_talk(&"gigi"), DialogueOption.Kind.QUEST_END).is_empty(), "anche dagli altri")
	assert_true(_rows(_talk(&"gigi"), DialogueOption.Kind.QUEST_TURN_IN).is_empty())


func test_a_scene_ending_closes_it_by_itself() -> void:
	var def: QuestDefinition = ctx.quest_defs[&"posta_di_toni"]
	assert_true(null == QuestRules.auto_ending(def, QuestFacts.collect(null, ctx, knowledge, player)), "all'inizio niente")
	ctx.scenes.played[&"tre_anni_di_posta"] = {"ending": &"non_te_lo_dico", "day": 3, "path": []}
	var how := QuestRules.auto_ending(def, QuestFacts.collect(null, ctx, knowledge, player))
	assert_not_null(how)
	assert_eq(how.id, &"postino_muto")


func test_a_denounce_closes_the_mine_quest() -> void:
	var def: QuestDefinition = ctx.quest_defs[&"il_cuoco"]
	ctx.secrets.fire(&"roba_a_bill", SecretTalk.DENOUNCED)
	assert_eq(QuestRules.auto_ending(def, QuestFacts.collect(null, ctx, knowledge, player)).id, &"il_vecchio", "solo Ernesto")
	ctx.secrets.fire(&"miniera", SecretTalk.DENOUNCED)
	assert_eq(QuestRules.auto_ending(def, QuestFacts.collect(null, ctx, knowledge, player)).id, &"verbale", "tutti e tre: viene prima")


func test_the_ending_is_saved() -> void:
	var book := QuestLog.new()
	book.start(CARDS, 5.0)
	book.finish(CARDS, 9.0, &"soci", &"ettore")
	var back := QuestLog.new()
	back.load_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	assert_true(back.is_done(CARDS))
	assert_eq(back.ending_of(CARDS), &"soci")
	assert_true(back.describe().contains("soci"), back.describe())
	var old := QuestLog.new()
	old.load_dict({"porcini_toni": {"state": "DONE", "taken": 1.0, "done": 2.0}})
	assert_eq(old.ending_of(&"porcini_toni"), &"", "un salvataggio di prima dei finali si carica")


## Ogni conseguenza che non ha bisogno del paese (soldi, oggetti, stima, indizi) riesce
## con le menti vere; il resto torna indietro per le porte del paese, non fallito.
func test_the_effects_can_be_carried_out() -> void:
	for file in DirAccess.get_files_at("res://data/npcs/"):
		if file.trim_suffix(".remap").ends_with(".tres"):
			_mind(StringName(file.trim_suffix(".remap").trim_suffix(".tres")))
	for id in WITH_ENDINGS:
		var def: QuestDefinition = ctx.quest_defs[id]
		for e in def.endings:
			var mind := _mind(e.npc if e.npc != &"" else def.giver)
			for q in SceneApply.apply(e.requests(), mind, knowledge, player, ctx.items, 10.0, 3, minds):
				assert_false(bool(q.get("failed", false)), "%s, finale %s: '%s %s' non riesce" % [id, e.id, q.get("kind", ""), q.get("key", "")])
				assert_true(SceneApply.FOR_THE_WORLD.has(StringName(q.get("kind", ""))), "%s, finale %s: resta '%s'" % [id, e.id, q.get("kind", "")])


## Nel gioco nessuno dà un catalogo a mano a PlayerKnowledge: i gradi dei segreti devono
## esserci lo stesso (prima mancavano, e le condizioni "segreto … >= 2" non valevano mai).
func test_secret_levels_without_a_catalog_set_by_hand() -> void:
	var plain := PlayerKnowledge.new()
	plain.find_clue(&"mazzo_segnato", 1.0)
	plain.find_clue(&"lente_in_tasca", 1.0)
	var values := QuestFacts.collect(null, ctx, plain, player)
	assert_true(int((values.get(SceneGate.SECRET, {}) as Dictionary).get(&"carte_segnate", 0)) >= int(SecretRules.Level.KNOWS), "per le missioni")
	var in_talk := SceneFacts.collect(_mind(&"ettore"), ctx, plain, player)
	assert_true(int((in_talk.get(SceneGate.SECRET, {}) as Dictionary).get(&"carte_segnate", 0)) >= int(SecretRules.Level.KNOWS), "anche per le scene scritte a mano")
