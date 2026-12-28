extends "res://tests/test_case.gd"
## Le voci degli abitanti (D1): LineGrammar e i frasari in data/dialogue/voci/.

const NPCS: Array[StringName] = [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio", &"ines", &"michele", &"gigi", &"pina", &"nino", &"aldo", &"chiara", &"ettore", &"toni", &"cuccurullo", &"bill"]
## Segnaposto che PlayerTalk.fill riempie sempre nel dialogo.
const ALWAYS := ["saluto", "npc", "azione", "sto"]
## Segnaposto che arrivano in ogni battuta, di qualunque situazione (LineGrammar.render).
const EVERYWHERE := ["dopo_dove", "dopo_ora"]
## Situazioni del frasario comune e quelle senza tabella LINES, con i loro segnaposto.
const OTHERS := {
	"saluto": [], "chiacchiera": [], "lamentela": [], "occupato": [], "come_va": [], "cosa_fai": [],
	"voce": ["voce"], "niente_voci": [], "confidenza": [], "offeso": [], "congedo": [], "rifiuto": [],
	"gia_detto": [], "cambia_discorso": [], "insistenza": [], "basta": [], "voce_nuova": ["persona"],
	"voce_gia_nota": [], "non_ci_credo": ["persona"], "voce_falsa_su_di_me": [], "voce_vera_su_di_me": [],
	"opinione": ["persona"], "opinione_rifiuto": [], "opinione_se_stesso": [],
	"insospettito": [], "furto_sospetto": [], "furto_avvertimento": [], "furto_ostile": [], "furto_fuga": [],
	"oggetto_sparito": ["oggetto"], "oggetto_sparito_sospetto": ["oggetto", "chi"], "bloccato": [],
	"evento_lite": ["chi"], "evento_giro": [], "evento_pace": ["chi"], "evento_castagnata": [],
	"evento_ginevra": [], "evento_ginevra_torna": [], "evento_bianchina": [], "evento_bianchina_torna": [],
	# legami tra abitanti (Bonds)
	"mondo_legame_coppia": ["chi"], "mondo_legame_cotta": ["chi"], "voce_piaccio": ["persona"],
	# tra abitanti, ad alta voce (Chatter): {chi} = chi ascolta
	"tra_saluto": ["chi"], "tra_saluto_amico": ["chi"], "tra_saluto_rancore": ["chi"], "tra_saluto_coppia": ["chi"],
	"tra_saluto_cotta": ["chi"], "tra_voce": ["chi", "voce"], "tra_voce_crede": ["chi"], "tra_voce_dubbio": ["chi"],
	"tra_grazie": ["chi", "motivo"], "tra_grazie_risposta": ["chi"], "tra_sfuriata": ["chi", "motivo"],
	"tra_sfuriata_risposta": ["chi"], "tra_pace": ["chi"], "tra_pace_risposta": ["chi"], "tra_invito": ["chi"],
	"tra_corte": ["chi"], "tra_invito_si": ["chi"], "tra_invito_no": ["chi"], "tra_impegno": ["chi", "impegno"],
	"tra_tempo_nebbia": ["chi"], "tra_tempo_sereno": ["chi"], "tra_giu": ["chi"], "tra_congedo": ["chi"], "tra_due_parole": ["chi"],
	# la sfida sugli oggetti degli altri (Challenge.LINES)
	"sfida_chiede": ["oggetto", "padrone"], "sfida_chiede_mio": ["oggetto", "padrone"],
	"sfida_insiste": [], "sfida_indaga": [], "sfida_lascia": [], "sfida_crede": [],
	"sfida_crede_mio": ["oggetto"], "sfida_non_crede": [], "sfida_minaccia": [],
	"sfida_al_padrone": ["padrone"], "sfida_restituito": [], "sfida_riporti": ["padrone"],
	"sfida_dico_rifiuto": [], "sfida_dico_trovato": [], "sfida_dico_dato": ["padrone"],
	"sfida_dico_mio": [], "sfida_dico_rendo": [],
	# domande, oggetti mostrati, toni e chiusure (D3: AskAbout, ShowItem, ToneTalk, TalkEnd)
	"chiedi_rifiuto": [], "chiedi_basta": [], "chiedi_dove_qui": ["chi"], "chiedi_dove_casa": ["chi"],
	"chiedi_dove_posto": ["chi", "luogo"], "chiedi_dove_boh": ["chi"], "chiedi_dove_rancore": [], "chiedi_dove_tace": [],
	"chiedi_legame_coppia": ["chi"], "chiedi_legame_cotta": ["chi"], "chiedi_legame_ex": ["chi"],
	"chiedi_legame_rivale": ["chi"], "chiedi_legame_amico": ["chi"], "chiedi_legame_rancore": ["chi", "motivo"],
	"chiedi_legame_tace": ["chi"], "chiedi_legame_niente": ["chi"], "chiedi_posto_paura": ["luogo"],
	"chiedi_posto_piace": ["luogo"], "chiedi_posto_nonpiace": ["luogo"], "chiedi_posto_chiuso": ["apre", "luogo"],
	"chiedi_posto_vado": ["impegno", "luogo", "ora"], "chiedi_posto_chi": ["chi", "luogo"], "chiedi_posto_mio": [],
	"chiedi_posto_niente": ["luogo"], "chiedi_vero_visto": [], "chiedi_vero_sentito": ["fonte"],
	"chiedi_vero_difende": ["chi"], "chiedi_vero_boh": [], "chiedi_vero_pulce": [], "chiedi_vero_tace": [],
	"chiedi_vero_ammette": [], "chiedi_vero_nega": [], "chiedi_vero_bugia": [],
	"mostra_prova_cede": [], "mostra_prova_nega": [], "mostra_prova_turbato": [], "mostra_regalo": [],
	"mostra_di_altri": ["padrone"], "mostra_curioso": ["oggetto"], "mostra_niente": [],
	"fine_impegno": ["impegno"], "fine_bisogno": ["bisogno"], "fine_stanco": [],
	"tono_scherzo_bene": [], "tono_scherzo_male": [], "tono_gentile_bene": [], "tono_gentile_male": [],
	"tono_diretto_bene": [], "tono_diretto_male": [],
	# al passaggio (PassingTalk)
	"passa_saluto": [], "passa_amico": [], "passa_rancore": [], "passa_corsa": [],
	"passa_accovacciato": [], "passa_notte": [],
	# risposte scritte nella sfida (ClaimJudge): prima dell'esito, {oggetto} e {padrone} sempre
	"sfida_colto_contraddice": ["oggetto", "padrone"], "sfida_colto_versione": ["oggetto", "padrone", "chi"],
	"sfida_colto_io": ["oggetto", "padrone"], "sfida_colto_casa": ["oggetto", "padrone"],
	"sfida_colto_cero": ["oggetto", "padrone", "luogo"], "sfida_non_ci_credo_su": ["oggetto", "padrone", "chi"],
	"sfida_vago": ["oggetto", "padrone"], "sfida_non_capisce": ["oggetto", "padrone"],
	# frasi scritte (FreeTalk) e minacce, calma, accuse (PressTalk)
	"scritto_non_capisce": [], "scritto_chi": [], "scritto_dove": [], "scritto_non_ora": [],
	"minaccia_paura": [], "minaccia_fredda": [], "minaccia_sfida": [],
	"calma_bene": [], "calma_male": [], "calma_niente": [],
	"accusa_offeso": [], "accusa_nega": [], "accusa_basta": [],
	# parolacce e insulti (CrudeTalk), corteggiamento (FlirtTalk, IntentTalk)
	"parolaccia_offeso": [], "parolaccia_basta": [], "parolaccia_ride": [], "parolaccia_niente": [],
	"insulto_pesante_caccia": [], "insulto_pesante_ferito": [], "insulto_pesante_gelo": [], "insulto_pesante_mena": [],
	"flirt_gelo": [], "flirt_impegnato": ["chi"], "flirt_troppo": [], "flirt_basta": [], "flirt_ride": [],
	"flirt_imbarazzo": [], "flirt_arrossisce": [], "flirt_gradito": [], "flirt_ricambia": [], "flirt_bambino": [],
	"intento_corte": ["ora"],
	# presentarsi (Acquaintance)
	"presentazione": ["nome"], "presentazione_no": [], "scritto_non_conosci": [], "scritto_si_o_no": [],
	# il nome del giocatore (NameTalk ha la sua tabella; qui il passaggio e le chiacchiere)
	# controllo di coerenza: chi dorme, cose private, domande ripetute, chiacchiere per ora e meteo
	"voce_da_te": ["persona"], "voce_a_me": ["persona"], "chiedi_vero_da_te": [],
	"dorme": [], "ripetuto": [], "cosa_fai_privato": [], "intento_gioca": [],
	"chiedi_posto_lavoro": ["luogo", "mestiere"], "chiedi_posto_cosa": ["luogo", "cosa"],
	"tra_tempo_velato": ["chi"], "tra_sera": ["chi"], "tra_notte": ["chi"],
	"passa_saluto_nome": ["tuo_nome"], "passa_amico_nome": ["tuo_nome"], "tra_nome_diverso": ["chi", "nome", "sentito"],
}


func _allowed() -> Dictionary:
	var out := {}
	for s: String in OTHERS:
		out[s] = OTHERS[s]
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	for table: Dictionary in [Offense.LINES, YardRules.LINES, ExplainTalk.LINES, LawRules.LINES, SubstanceSight.LINES, WorldTalk.LINES, GoalTalk.LINES, IntentTalk.LINES, GrudgeTalk.LINES, VisitRules.LINES, Assault.LINES, Justice.LINES, InterestTalk.LINES, GiftTalk.LINES, Hurry.LINES, CounterTalk.LINES, CuriousTalk.LINES, DebtRules.LINES,
			AskAbout.LINES, SecretSlip.LINES, TradeTalk.LINES, GrabRules.LINES, LawForce.LINES, Ordinances.LINES,
			Mortality.LINES, OfferTalk.LINES, SubstanceHabits.LINES, Relapse.LINES, Chatter.LINES, SecretTalk.LINES, OldMemories.LINES, ThresholdRules.LINES, TrespassTalk.LINES, RoomRules.LINES, TalkGate.LINES, Terror.LINES, Reflex.LINES, AnimalHarm.LINES, AlarmRules.LINES, AlarmTalk.LINES, LawTalk.LINES, BreakIn.LINES, ArmedRules.FEAR_LINES, Investigate.LINES, Manners.LINES, Fears.LINES, Panic.LINES, WishTalk.LINES, HomeGuns.LINES]:
		for key: Variant in table:
			# si somma a quello che c'è già: le righe scritte a mano in OTHERS possono ammettere di più
			var names: Array = (out.get(String(key), []) as Array).duplicate()
			for m in re.search_all(str(table[key])):
				names.append(m.get_string(1))
			out[String(key)] = names
	# i temi preferiti (InterestTalk): una situazione per tema, con {tema}
	for topic: StringName in Interests.TOPICS:
		out["interesse_ama_%s" % topic] = ["tema"]
		out["interesse_odia_%s" % topic] = ["tema"]
	# tra abitanti {chi} è sempre chi ascolta (Chatter)
	for key: String in out:
		if key.begins_with("tra_") and not (out[key] as Array).has("chi"):
			out[key] = (out[key] as Array) + ["chi"]
	# i commenti ai fatti (scheda 19, passo P3): niente segnaposto
	for grade: String in ["stramberia", "bravata", "furto", "violenza", "grave", "buona_azione"]:
		out["commento_%s" % grade] = []
	# le domande al giocatore (CuriousTalk): chiede_<domanda>, chiede_<domanda>_sentito, risposta_<domanda>_<risposta>
	for q: StringName in PlayerStory.all_questions():
		var def: Dictionary = PlayerStory.question(q)
		var asked: Array = ["chi", "oggetto"]
		out["chiede_%s" % q] = asked
		out["chiede_%s_sentito" % q] = asked + ["x"]
		out["riflessione_%s" % q] = asked
		out["gusto_%s_uguale" % q] = []
		out["gusto_%s_diverso" % q] = []
		for ans: Dictionary in def["answers"]:
			out["risposta_%s_%s" % [q, ans["id"]]] = []
	# le missioni (QuestTalk): missione_<id>_<momento>, con {cosa}, {mancano} e {oggetto}
	for quest_id: StringName in QuestRules.load_all():
		for moment: StringName in QuestTalk.MOMENTS:
			out["missione_%s_%s" % [quest_id, moment]] = ["cosa", "mancano", "oggetto"]
	# le domande su quello che sta facendo (ActivityTalk): una situazione per azione
	for action: String in ActivityTalk.QUESTIONS:
		out["attivita_%s" % action] = []
	# nel dialogo {tuo_nome} arriva sempre (DialogueSession.say_or), {saluto} lo mette NameTalk
	for key: Variant in NameTalk.LINES:
		var names: Array = ["tuo_nome", "saluto"]
		for m in re.search_all(String(NameTalk.LINES[key])):
			names.append(m.get_string(1))
		out[String(key)] = names
	return out


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


# --- i dati ---------------------------------------------------------------------

func test_every_villager_has_a_voice() -> void:
	for id in NPCS:
		var v := VoiceProfile.for_npc(id)
		assert_not_null(v, "manca la voce di %s" % id)
		assert_true(v.book != null and v.book.lines.size() >= 120, "%s ha poche frasi" % id)
		assert_not_null(_mind(id).voice, "la mente di %s non ha la voce" % id)


func test_voice_lines_use_known_situations_and_placeholders() -> void:
	var allowed := _allowed()
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	for id in NPCS:
		for l in VoiceProfile.for_npc(id).book.lines:
			var s := String(l.situation)
			assert_true(allowed.has(s), "%s: situazione sconosciuta '%s'" % [id, s])
			if not allowed.has(s):
				continue
			for m in re.search_all(l.text):
				var p := m.get_string(1)
				var ok: bool = allowed[s].has(p) or (OTHERS.has(s) and not s.begins_with("sfida") and ALWAYS.has(p)) or EVERYWHERE.has(p)
				assert_true(ok, "%s/%s: segnaposto {%s} non arriva: %s" % [id, s, p, l.text])


func test_markers_are_balanced() -> void:
	var books: Array[PhraseBook] = [load("res://data/dialogue/base_phrases.tres")]
	for id in NPCS:
		books.append(VoiceProfile.for_npc(id).book)
	for b in books:
		for l in b.lines:
			assert_eq(l.text.count("[["), l.text.count("]]"), "varianti aperte: " + l.text)
			assert_eq(l.text.count("<<"), l.text.count(">>"), "registro aperto: " + l.text)
			var at := l.text.find("<<")
			while at >= 0:
				var inside := l.text.substr(at, l.text.find(">>", at) - at)
				assert_true(inside.contains("|"), "registro senza | : " + l.text)
				at = l.text.find("<<", at + 2)


## Ogni battuta di ogni abitante, con la voce e i segnaposto, esce pulita.
func test_rendered_lines_are_clean() -> void:
	var rng := seeded_rng()
	var values := {}
	for s: String in ["morto", "colpevole", "etichetta", "fatto", "saluto", "npc", "azione", "sto", "voce", "persona", "arma", "ora", "impegno", "motivo", "obiettivo",
			"passo", "oggetto", "scopo", "chi", "cosa", "padrone", "luogo", "apre", "fonte", "bisogno", "nome",
			"tuo_nome", "dopo_dove", "dopo_ora", "sentito", "multa", "ore", "tema", "x", "mio", "altro", "baratto", "mestiere", "offerta", "prezzo", "resto", "ruolo", "soldi", "stanza", "mancano", "autorita", "vittima", "quando"]:
		values[s] = "X"
	for id in NPCS:
		var mind := _mind(id)
		for l in mind.voice.book.lines:
			for listener: StringName in [LineGrammar.PLAYER, &"rosa"]:
				var out := LineGrammar.finish(LineGrammar.render(l.text, mind, rng, listener), values)
				assert_false(out.contains("<<") or out.contains(">>") or out.contains("[[") or out.contains("{") or out.contains("((") or out.contains("))"), "%s: %s" % [id, out])
				var plain := out.replace("...", "…")
				assert_false(plain.contains("  ") or plain.contains(",,") or plain.contains(".,") or plain.contains(" .") or plain.contains("?.") or plain.contains("!."), "%s: punteggiatura: %s" % [id, out])


# --- registro ---------------------------------------------------------------------

func test_register_picks_lei_or_tu() -> void:
	assert_eq(LineGrammar.register("Come <<vuole|vuoi>>?", false), "Come vuole?")
	assert_eq(LineGrammar.register("Come <<vuole|vuoi>>?", true), "Come vuoi?")
	assert_eq(LineGrammar.register("<<Lei|Tu>> e <<lei|te>>", true), "Tu e te")


func test_who_gets_the_tu() -> void:
	var giulia := _mind(&"giulia")
	var livio := _mind(&"don_livio")
	var ernesto := _mind(&"ernesto")
	assert_true(LineGrammar.uses_tu(giulia), "Giulia dà del tu a tutti")
	assert_false(LineGrammar.uses_tu(livio), "Don Livio dà del Lei al giocatore")
	assert_true(LineGrammar.uses_tu(livio, &"rosa"), "tra abitanti ci si dà del tu")
	assert_false(LineGrammar.uses_tu(ernesto), "Ernesto all'inizio dà del Lei")
	ernesto.relationship_with(AgentState.PLAYER_ID).adjust_lasting(80.0, 80.0)
	assert_true(LineGrammar.uses_tu(ernesto), "con tanta intesa Ernesto passa al tu")


func test_player_line_follows_the_npc() -> void:
	assert_eq(LineGrammar.player_line("<<Lei|Tu>> cosa fa?", _mind(&"giulia")), "Tu cosa fa?")
	assert_eq(LineGrammar.player_line("<<Lei|Tu>> cosa fa?", _mind(&"don_livio")), "Lei cosa fa?")


# --- varianti e tic -----------------------------------------------------------------

func test_variants_do_not_repeat_at_once() -> void:
	var mind := NpcMind.new()
	var rng := seeded_rng()
	var a := LineGrammar.variants("[[uno|due]]", mind, rng)
	var b := LineGrammar.variants("[[uno|due]]", mind, rng)
	assert_true(a in ["uno", "due"])
	assert_true(a != b, "la stessa variante due volte di fila")


func test_closer_takes_the_place_of_the_full_stop() -> void:
	assert_eq(LineGrammar._close("Non c'è niente.", ", neh."), "Non c'è niente, neh.")
	assert_eq(LineGrammar._close("Ma è vero?", ", neh."), "Ma è vero?", "dopo una domanda niente virgola")
	assert_eq(LineGrammar._close("Ma è vero?", " Boja."), "Ma è vero? Boja.")
	assert_eq(LineGrammar._close("Mh.", ", neh."), "Mh.", "le frasi di una parola restano come sono")


func test_opener_lowers_the_first_letter() -> void:
	assert_eq(LineGrammar._open("Non c'è niente.", "Boja,"), "Boja, non c'è niente.")
	assert_eq(LineGrammar._open("Rosa lo sa.", "Boja,"), "Boja, Rosa lo sa.")
	assert_eq(LineGrammar._open("{saluto}.", "Boja,"), "{saluto}.", "davanti a un segnaposto non si attacca")
	assert_eq(LineGrammar._open("{saluto}.", "Mah."), "Mah. {saluto}.")


func test_cut_keeps_the_information() -> void:
	assert_eq(LineGrammar._cut("Va bene. Ci vediamo domani."), "Va bene.")
	assert_eq(LineGrammar._cut("Senti. Si dice che {voce}."), "Senti. Si dice che {voce}.", "non taglia i fatti")


func test_echo_repeats_short_endings() -> void:
	assert_eq(LineGrammar._echo("La posta è arrivata. Mi pare."), "La posta è arrivata. Mi pare. Mi pare.")
	assert_eq(LineGrammar._echo("Una frase lunga che non si ripete mai."), "Una frase lunga che non si ripete mai.")


func test_swaps_whole_words_only() -> void:
	var v := VoiceProfile.new()
	v.swaps = {"ragazzo": "bocia"}
	var rng := seeded_rng()
	assert_eq(LineGrammar._swap("Ciao ragazzo.", v, rng), "Ciao bocia.")
	assert_eq(LineGrammar._swap("Ragazzo, vieni.", v, rng), "Bocia, vieni.")
	assert_eq(LineGrammar._swap("Ragazzone.", v, rng), "Ragazzone.")


func test_greeting_style() -> void:
	assert_eq(VoiceProfile.for_npc(&"ottavio").greet("Buongiorno"), "'Giorno")
	assert_eq(VoiceProfile.for_npc(&"giulia").greet("Buonasera"), "Ciao")
	assert_eq(VoiceProfile.for_npc(&"rosa").greet("Buonasera"), "Buonasera")


## Le battute del frasario passano dalla voce: Ernesto dice "neh" e "boja" prima o poi,
## Giulia dà del tu anche nelle frasi comuni, e nessuno ripete lo stesso tic di fila.
func test_voices_sound_different() -> void:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.hour = 10.0
	var base: PhraseBook = load("res://data/dialogue/base_phrases.tres")
	var heard := {}
	for id in NPCS:
		var mind := _mind(id)
		var books: Array[PhraseBook] = [mind.voice.book, mind.phrase_book, base]
		var all := ""
		for i in 60:
			all += PlayerTalk.say(books, &"chiacchiera", mind, ctx, ctx.rng) + " | "
		heard[id] = all
	assert_true(heard[&"ernesto"].contains("neh"), "Ernesto senza 'neh': " + heard[&"ernesto"])
	assert_true(heard[&"rosa"].contains("tesoro"), "Rosa senza 'tesoro'")
	assert_true(heard[&"giulia"].contains("tipo") or heard[&"giulia"].contains("cioè"), "Giulia senza intercalari")
	assert_true(heard[&"ottavio"].contains("Ginevra") or heard[&"ottavio"].contains("capre"), "Ottavio senza bestie")
	assert_false(heard[&"giulia"].contains(" Lei "), "Giulia dà del Lei: " + heard[&"giulia"])
