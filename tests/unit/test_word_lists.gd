extends TestCase
## Le parole che fanno scattare parolacce, insulti e insulti pesanti (WordLists, il file
## data/dialogue/parole.tres e la pagina «Parole» dell'editor dei dialoghi).

const WordsPage := preload("res://addons/editor_dialoghi/words_page.gd")


func _lists(swears: Array, insults: Array, vulgar: Array) -> WordLists:
	var w := WordLists.new()
	w.swears = WordLists.clean(swears)
	w.insults = WordLists.clean(insults)
	w.vulgar = WordLists.clean(vulgar)
	return w


func test_il_file_di_dati_ha_le_parole_di_serie() -> void:
	WordLists.use(null)
	var w := WordLists.current()
	assert_true(w.swears.has("mannaggia"))
	assert_true(w.insults.has("cretino"))
	assert_true(w.vulgar.has("stronz"))
	assert_eq(load(WordLists.PATH) is WordLists, true, "parole.tres si carica")


func test_una_parola_nuova_negli_elenchi_vale_subito() -> void:
	var lex := PhraseReader.Lexicon.new()
	var r := KeywordReader.new()
	assert_true(r.read("sei un babbeo", lex).act != PhraseActs.INSULT)
	WordLists.use(_lists(["perdinci"], ["babbeo"], ["babbeo"]))
	assert_eq(r.read("sei un babbeo", lex).act, PhraseActs.INSULT)
	assert_eq(r.read("perdinci che freddo", lex).act, PhraseActs.SWEAR)
	assert_true(CrudeTalk.is_vulgar("babbeo!"))
	assert_false(CrudeTalk.is_vulgar("stronzo"), "tolta dall'elenco, non è più volgare")
	WordLists.use(null)


func test_parola_intera_con_lo_spazio() -> void:
	var words := WordLists.clean([" porco ", "stronz"])
	assert_eq(WordLists.find_in(KeywordReader.normalise("porco cane"), words), "porco")
	assert_eq(WordLists.find_in(KeywordReader.normalise("un porcospino"), words), "")
	assert_eq(WordLists.find_in(KeywordReader.normalise("che stronzata"), words), "stronz")


func test_pulizia_minuscole_accenti_doppie_e_righe_vuote() -> void:
	var words := WordLists.clean(["Perché", "", "  ", "perche", "CAZZO", " porca "])
	assert_eq(words, ["perche", "cazzo", " porca "] as Array[String])


func test_la_pagina_mostra_gli_spazi_come_trattini_bassi_e_torna_uguale() -> void:
	var shown: PackedStringArray = WordsPage._shown([" porco ", "stronz", "porca "])
	assert_eq(Array(shown), ["_porco_", "stronz", "porca_"])
	assert_eq(WordsPage._stored(shown), [" porco ", "stronz", "porca "])
	assert_eq(WordsPage._stored(PackedStringArray(["_", "", "ciao"])), ["ciao"])


## {dopo_dove} e {dopo_ora}: il prossimo impegno di oggi, in ogni frase.
func test_il_rimando_dice_dove_sara_dopo() -> void:
	var mind := NpcMind.from_definition(load("res://data/npcs/bill.tres"))
	mind.agenda.entries.clear()
	mind._now = 10.0
	assert_eq(ActionTalk.later_values(mind)["dopo_dove"], ActionTalk.LATER_NOWHERE, "niente impegni: dalle mie parti")
	var e := mind.agenda.add(&"prova", "Prova", [], 18.0, 1.0)
	e["place"] = "osteria"
	var v := ActionTalk.later_values(mind)
	assert_eq(v["dopo_dove"], "all'osteria")
	assert_eq(v["dopo_ora"], "18:00")
	e["covert"] = "osteria"
	assert_eq(ActionTalk.later_values(mind)["dopo_dove"], ActionTalk.LATER_NOWHERE, "un impegno di nascosto non si dice")
	e.erase("covert")
	e["place"] = String(mind.home_place)
	assert_eq(ActionTalk.later_values(mind)["dopo_dove"], "a casa")
	mind.voice = null  # la voce di Bill cambierebbe le parole: qui conta il segnaposto
	var line := LineGrammar.render("Dopo mi trovi {dopo_dove}, verso le {dopo_ora}. Ciao {chi}.", mind, seeded_rng(), &"rosa")
	assert_eq(line, "Dopo mi trovi a casa, verso le 18:00. Ciao {chi}.", "vale anche tra abitanti, e gli altri segnaposto restano")
