extends SceneTree
## Genera le missioni in data/missioni/<id>.tres (QuestDefinition, docs/sistemi/missioni.md).
## Una missione nuova = una funzione qui e una riga in _init(); le battute nella voce di
## chi la dà vanno nel suo frasario (tools/voci/<abitante>.gd, situazioni
## "missione_<id>_<momento>"), qui solo quelle di ripiego.
## Uso:  godot --headless --path . --script res://tools/build_quests.gd

const DIR := "res://data/missioni/"
const K := QuestObjective.Kind


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var all: Array[QuestDefinition] = [porcini_toni(), posta_di_toni(), lettera_della_maestra(), carte_del_giovedi(), cose_sparite(), il_cuoco()]
	var ok := true
	for d in all:
		ok = ResourceSaver.save(d, DIR + String(d.id) + ".tres") == OK and ok
	print("missioni: %s (%d)" % ["ok" if ok else "ERRORE", all.size()])
	quit()


## Tóni, il margaro: tre porcini veri (di qualunque tipo) per una toma intera. Il
## giocatore non conosce i funghi: prima la guida della biblioteca del municipio
## (MushroomLore), e il patentino dal sindaco se non vuole la multa (Ordinances).
static func porcini_toni() -> QuestDefinition:
	var d := QuestDefinition.new()
	d.id = &"porcini_toni"
	d.title = "I porcini di Tóni"
	d.giver = &"toni"
	d.summary = "Tóni vuole tre porcini, di qualunque tipo, purché porcini veri. Tu i funghi non li conosci: nella biblioteca del municipio c'è una guida. E senza patentino, se l'appuntato ti vede raccogliere, è multa."
	d.min_affection = 5.0
	d.ask_label = "Ti serve una mano?"
	d.turn_in_label = "Per i porcini…"
	d.reward_items = {&"toma_margaro": 1}
	d.reward_text = "Una toma intera del margaro"
	d.reward_affection = 8.0
	d.memory_weight = 6.0
	d.objectives = [
		objective(&"guida", K.KNOW_FACT, "Prendi la guida ai funghi nella biblioteca del municipio",
			"È sullo scaffale dei libri, al piano terra del municipio, contro il muro di destra.", {"fact_id": MushroomLore.GUIDE_FACT}),
		objective(&"patentino", K.HAVE_PERMIT, "Fai il patentino per i funghi dal sindaco (30 €)",
			"Senza, se l'appuntato ti vede raccogliere funghi, sono 40 € di multa.", {"optional": true}),
		objective(&"porcini", K.HAVE_ITEMS, "Raccogli tre porcini, di qualunque tipo",
			"Nel bosco, sotto gli alberi giusti. Attento ai falsi porcini: la guida li distingue.",
			{"item_ids": [&"porcino", &"porcino_estivo", &"porcino_nero", &"porcino_rosso"], "count": 3, "decoy_tag": &"fungo"}),
		objective(&"consegna", K.DELIVER, "Porta i porcini a Tóni", "Di giorno sta alla baita o all'alpeggio, con la capra.", {}),
	]
	d.lines = {
		"offerta": "Mh. Una mano, sì. Mi servono tre porcini. Porcini veri, di quelli buoni: che tipo non importa. Tu i funghi li conosci? No. Si vede. In municipio c'è la biblioteca, c'è un libro coi disegni: prendilo. E fai il patentino dal sindaco, che l'appuntato le multe le fa volentieri. Eh, Bianchina?",
		"accettata": "Bene. Tre porcini. Chi va per funghi senza libro torna col mal di pancia, ricordatelo. Se me li porti, c'è una toma per te. Intera.",
		"rifiutata": "Mh. Come vuoi. I porcini non scappano.",
		"promemoria": "Allora, i porcini? Me ne mancano ancora {mancano}. Prima il libro, poi il bosco, neh.",
		"sbagliati": "Questo? {oggetto}? Ma non è un porcino, è roba da buttare. Bianchina, guarda cosa mi porta. Leggilo, quel libro.",
		"finita": "Mh. Tre porcini. Belli sodi. Bianchina, hai visto? Il forestiero impara. Tieni: la toma. Quaranta giorni di cantina, non mangiarla tutta in una volta.",
		"niente_posto": "Ti darei la toma, ma sei carico come un mulo. Fai posto e torna.",
	}
	return d


## Tóni, dopo i porcini: da tre anni alla baita non arriva una lettera. Segreto O2
## (docs/storia/segreti.md): le tiene Ottavio in un sacco nel fienile. Le scene scritte a
## mano "Ginevra dice di no" e "Tre anni di posta" fanno il grosso; la missione dà il
## motivo, i passi e chiude secondo come sono finite, o con una riga detta a Tóni.
static func posta_di_toni() -> QuestDefinition:
	var d := QuestDefinition.new()
	d.id = &"posta_di_toni"
	d.title = "La posta che non arriva"
	d.giver = &"toni"
	d.after = &"porcini_toni"
	d.summary = "Da tre anni alla baita di Tóni non arriva una lettera: né la sorella da Cuneo, né la pensione. La posta la porta su Ottavio dalla corriera. Tóni vuole sapere dove si ferma."
	d.min_affection = 10.0
	d.ask_label = "Aspetti qualcuno, Tóni?"
	d.turn_in_label = "Per la tua posta…"
	d.reward_text = "Dipende da come la chiudi"
	d.objectives = [
		step(&"sacco", "Scopri dove finisce la posta di Tóni",
			"La posta la porta su Ottavio dalla fermata. Guarda dove tiene le sue cose: la stalla, il fienile.",
			[SceneGate.either([SceneGate.make(SceneGate.CLUE, &"sacco_di_lettere"), secret(&"lettere_di_toni")])]),
		step(&"ottavio", "Parlane con Ottavio",
			"Con il sacco visto con i tuoi occhi, parlando con lui compare una riga in più.",
			[SceneGate.either([scene_ended(&"ginevra_dice_di_no", &"ginevra_dice_di_si"), scene_ended(&"ginevra_dice_di_no", &"il_postino_sei_tu"),
				scene_ended(&"ginevra_dice_di_no", &"posta_a_domicilio"), scene_ended(&"ginevra_dice_di_no", &"ginevra_ti_guarda_storto"),
				scene_ended(&"ginevra_dice_di_no", SceneBook.LEFT_HALFWAY)])], true),
		decide("Decidi come chiuderla", "Puoi dirlo a Tóni, portargli il sacco, lasciare che rimedi Ottavio, o tenerti la cosa per te."),
	]
	d.endings = [
		ending(&"guerra", "La guerra della posta", &"", "", [scene_ended(&"tre_anni_di_posta", &"guerra")], "",
			"Hai portato il sacco a Tóni e gli hai detto chi lo teneva. Ha tre anni di lettere da leggere e un vicino a cui non rivolge più la parola. Ti ha dato una toma.",
			[fx(SceneEffect.GIVE, &"toma_margaro"), thanks(6.0)]),
		ending(&"postino_muto", "Chi porta e non parla", &"", "", [scene_ended(&"tre_anni_di_posta", &"non_te_lo_dico")], "",
			"Hai portato il sacco e non hai fatto nomi. Tóni ha la sua posta, Ottavio ti deve un favore e nessuno ha litigato. Ti ha dato una toma.",
			[fx(SceneEffect.GIVE, &"toma_margaro"), thanks(6.0)]),
		ending(&"pace", "Ginevra dice di sì", &"toni", "Ottavio ha una cosa da portarti, su alla baita. Aspettalo.",
			[scene_ended(&"ginevra_dice_di_no", &"ginevra_dice_di_si")],
			"L'Ottavio? Da me? Mh. Allora metto su il caffè, che due ore di salita le sente anche lui. Cosa mi porta non me lo dici, eh. Va bene. Chi ha aspettato tre anni aspetta due giorni. Eh, Bianchina? Tieni, intanto: questa è per il disturbo.",
			"Ottavio porta su il sacco da solo. Tu a Tóni hai detto solo di aspettarlo: se dopo tanti anni si parleranno, sarà affare loro. Ti ha dato una toma.",
			[fx(SceneEffect.GIVE, &"toma_margaro"), thanks(6.0)]),
		ending(&"detto_a_toni", "Detto in faccia", &"toni", "La tua posta è in un sacco, nel fienile di Ottavio.",
			[secret(&"lettere_di_toni"), scene_ended(&"ginevra_dice_di_no", &"ginevra_dice_di_si").no(), SceneGate.make(SceneGate.ITEM, &"sacco_lettere").no()],
			"Nel fienile. Tre anni. Mh. Chi ruba la posta ruba le feste, i morti e la pensione. Bianchina, tu resti qui. Io scendo. Tu hai fatto il tuo: tieni la toma. Il resto lo faccio io, e non sarà una cosa bella.",
			"Hai detto a Tóni dov'è la sua posta. È sceso in paese a riprendersela, e tra lui e Ottavio adesso è guerra aperta. Ti ha dato una toma.",
			[fx(SceneEffect.REVEAL, &"lettere_di_toni", 0.0, {"text": "toni"}), fx(SceneEffect.BETWEEN, &"lite", -35.0, {"subject": "toni", "object": "ottavio"}),
				fx(SceneEffect.REGARD, &"", -20.0, {"subject": "ottavio"}), fx(SceneEffect.GIVE, &"toma_margaro"), thanks(6.0),
				later(1.0, fx(SceneEffect.FACT, &"made_a_scene", -25.0, {"subject": "toni", "object": "ottavio", "text": "toni ottavio rosa gigi"}))]),
		ending(&"nessuno_scrive", "Nessuno gli scrive", &"toni", "Ho guardato dappertutto. Non c'è niente, Tóni: non ti scrive nessuno.",
			[secret(&"lettere_di_toni")],
			"Mh. Lo sapevo. Chi sta in alto lo dimenticano per primo. Grazie lo stesso, che hai guardato. Eh, Bianchina. Siamo io e te.",
			"Hai detto a Tóni che non c'è niente. Il sacco resta nel fienile, Tóni resta convinto che nessuno gli scriva, e Ottavio sa che tu lo sai.",
			[fx(SceneEffect.MOOD, &"", -15.0), fx(SceneEffect.PACT, &"lettere_di_toni", 0.0, {"subject": "ottavio", "text": "silenzio"}),
				fx(SceneEffect.TRUST, &"", 10.0, {"subject": "ottavio"})]),
	]
	d.lines = {
		"offerta": "Mh. La posta. Tre anni che non mi arriva una riga. Né mia sorella da Cuneo, né la pensione. Uno pensa: si sono dimenticati. Ma tutti insieme, lo stesso mese? La posta la porta su l'Ottavio, dalla corriera. Guarda un po' tu dove si ferma. Io scendo poco, e Bianchina di lettere non ne capisce.",
		"accettata": "Bene. Chi cerca trova, e chi non cerca resta col dubbio. Comincia da dove passa la posta, neh.",
		"rifiutata": "Mh. Come vuoi. Tre anni ho aspettato, aspetto ancora.",
		"promemoria": "Allora, la mia posta? L'Ottavio la prende alla corriera. Guarda dove la posa, neh.",
	}
	return d


## Chiara aspetta da settimane la risposta al trasferimento. Segreto Ch1: Rosa la tiene
## in un cassetto dell'osteria, perché senza maestra la scuola chiude. La scena "La posta
## di oggi" decide se Chiara parte; la missione aggiunge il motivo per cercare la lettera
## e la strada dell'accordo con Rosa.
static func lettera_della_maestra() -> QuestDefinition:
	var d := QuestDefinition.new()
	d.id = &"lettera_della_maestra"
	d.title = "C'è posta per la maestra"
	d.giver = &"chiara"
	d.summary = "Chiara ha chiesto il trasferimento a Torino e aspetta da settimane la risposta del Provveditorato. La posta del paese passa dall'osteria, prima di arrivare a lei."
	d.min_affection = 8.0
	d.ask_label = "Aspetti una lettera?"
	d.turn_in_label = "Per la tua lettera…"
	d.reward_text = "Dipende da come la chiudi"
	d.offer_when = [scene_ended(&"la_posta_di_oggi", &"torino").no(), scene_ended(&"la_posta_di_oggi", &"resto_per_ora").no(),
		scene_ended(&"la_posta_di_oggi", &"il_primo_del_mese").no()]
	d.objectives = [
		step(&"lettera", "Trova la lettera del Provveditorato",
			"La posta del paese passa dall'osteria. Guarda nei cassetti, quando Rosa non guarda te.",
			[SceneGate.make(SceneGate.CLUE, &"lettera_del_provveditorato")]),
		decide("Decidi a chi dirlo", "A Chiara, che la aspetta. Oppure a Rosa, che la tiene."),
	]
	d.endings = [
		ending(&"torino", "A riveder le stelle", &"", "", [scene_ended(&"la_posta_di_oggi", &"torino")], "",
			"Chiara ha saputo della lettera e fa la valigia: tra pochi giorni parte per Torino, e la scuola di Pianvecchio chiude. Prima di andare ti ha lasciato un libro.",
			[fx(SceneEffect.GIVE, &"libro"), thanks(8.0)]),
		ending(&"resta", "Per ora", &"", "", [scene_ended(&"la_posta_di_oggi", &"resto_per_ora")], "",
			"Chiara ha la lettera in tasca e resta. Per ora: è una locuzione che non promette niente. Ti ha regalato un libro.",
			[fx(SceneEffect.GIVE, &"libro"), thanks(8.0)]),
		ending(&"ci_pensa", "Il condizionale", &"", "", [scene_ended(&"la_posta_di_oggi", &"il_primo_del_mese")], "",
			"Chiara sa della lettera e non ha ancora fatto la valigia. Deciderà lei, quando avrà finito di coniugare il verbo partire.",
			[thanks(6.0)]),
		ending(&"detto_tardi", "Nel cassetto della Rosa", &"chiara", "La tua lettera è arrivata un mese fa. È in un cassetto dell'osteria.",
			[SceneGate.make(SceneGate.CLUE, &"lettera_del_provveditorato"), SceneGate.either([scene_ended(&"la_posta_di_oggi", &"penelope"), scene_ended(&"la_posta_di_oggi", SceneBook.LEFT_HALFWAY)])],
			"Un mese. In un cassetto. Non dirmi cosa c'è scritto, voglio leggerlo io. Ogni mattina 'buongiorno, c'è posta?', e lei: 'niente, tesoro'. Vado a prendermela. E stavolta il congiuntivo non lo uso.",
			"Chiara è andata a riprendersi la lettera all'osteria. Se parte o se resta lo deciderà lei; con Rosa, intanto, non si salutano più.",
			[fx(SceneEffect.REVEAL, &"posta_aperta", 0.0, {"text": "chiara"}), fx(SceneEffect.BETWEEN, &"lite", -30.0, {"subject": "chiara", "object": "rosa"}),
				fx(SceneEffect.CLUE, Clue.confessed_id(&"trasferimento")), fx(SceneEffect.REGARD, &"", 15.0), thanks(8.0),
				later(1.0, fx(SceneEffect.FACT, &"made_a_scene", -12.0, {"subject": "chiara", "object": "rosa", "text": "chiara rosa gigi"}))]),
		ending(&"patto_con_rosa", "Niente, tesoro", &"rosa", "Nel tuo cassetto c'è una lettera per la maestra, Rosa.",
			[SceneGate.make(SceneGate.CLUE, &"lettera_del_provveditorato")],
			"Ssst! Abbassa la voce, tesoro. Sì, c'è. E ci resta. Se la maestra parte la scuola chiude, e senza scuola questo paese è un ospizio con la fontana. L'ho fatto per tutti. Anche per i pranzi dei bambini, va bene, anche per quelli. Tu non hai visto niente: tieni, questi sono per il disturbo.",
			"Hai preso i soldi di Rosa. La lettera resta nel cassetto, Chiara continua a chiedere ogni mattina se c'è posta, e la scuola resta aperta.",
			[fx(SceneEffect.PAY, 40.0), fx(SceneEffect.PACT, &"posta_aperta", 0.0, {"text": "silenzio"}), fx(SceneEffect.TRUST, &"", 10.0)]),
	]
	d.lines = {
		"offerta": "Si vede così tanto? Ho chiesto il trasferimento a Torino, e la risposta del Provveditorato doveva arrivare settimane fa. La posta sale con Ottavio e passa dall'osteria. Io ho chiesto, richiesto, ho coniugato il verbo chiedere in tutti i tempi. Tu giri, parli con tutti: guarda se si è persa per strada. E non dirlo al sindaco.",
		"accettata": "Grazie. 'Chi cerca trova' è un periodo ipotetico travestito da proverbio. Se la trovi, dimmelo prima che a chiunque altro.",
		"rifiutata": "Va bene. Aspetterò. Il futuro semplice è il tempo della mia vita.",
		"promemoria": "Niente lettera, vero? La posta passa dall'osteria, prima di arrivare a me. Se si è fermata, si è fermata lì.",
	}
	return d


## Gigi perde ogni giovedì con il dottore. Segreti Et3 (il mazzo è segnato) e G2 (quello
## che Gigi perde è l'incasso dell'osteria, e Rosa non lo sa). Niente scena scritta: i
## finali sono righe dette a Gigi, a Ettore o a Rosa.
static func carte_del_giovedi() -> QuestDefinition:
	var d := QuestDefinition.new()
	d.id = &"carte_del_giovedi"
	d.title = "Le carte del giovedì"
	d.giver = &"gigi"
	d.summary = "Ogni giovedì sera, all'osteria, Gigi perde a carte con il dottore. Sempre con lui, sempre all'ultima mano. Vuole sapere come fa. Rosa non deve saperne niente."
	d.min_affection = 8.0
	d.ask_label = "Come vanno le carte, Gigi?"
	d.turn_in_label = "Per le carte del giovedì…"
	d.reward_text = "Dipende da come la chiudi"
	d.objectives = [
		step(&"mazzo", "Scopri come fa il dottore a vincere sempre",
			"Il mazzo lo porta lui: di solito sta nella sua borsa, in ambulatorio. E il giovedì sera, all'osteria, guardalo giocare.",
			[secret(&"carte_segnate")]),
		step(&"incasso", "Scopri che soldi si gioca Gigi",
			"Il dottore tiene i pagherò in un cassetto. E il venerdì, all'osteria, c'è una cassa che non torna.",
			[secret(&"incasso_carte")], true),
		decide("Decidi cosa farne", "Gigi aspetta una risposta. Ma ci sono anche il dottore, che ha qualcosa da perdere, e Rosa, che non sa dove finisce l'incasso."),
	]
	d.endings = [
		ending(&"detto_a_gigi", "Il tavolo rovesciato", &"gigi", "Il dottore bara. Il mazzo è segnato: puntini d'ago sul dorso.",
			[secret(&"carte_segnate")],
			"Segnato. Con l'ago. Lui, che dice 'primum non nocere'! Sai cosa fa il baro quando lo scoprono? Ride. No, quello lo faccio io. Eh eh. Giovedì gli giro il tavolo, al dottore. Tieni: questi sono i primi che non perdo.",
			"Gigi sa del mazzo segnato. Giovedì all'osteria non si gioca: si litiga, e il dottore dovrà ridare quello che ha vinto. Gigi ti ha dato venticinque euro.",
			[fx(SceneEffect.REVEAL, &"carte_segnate", 0.0, {"text": "gigi"}), fx(SceneEffect.BETWEEN, &"lite", -30.0, {"subject": "gigi", "object": "ettore"}),
				fx(SceneEffect.REGARD, &"", -20.0, {"subject": "ettore"}), fx(SceneEffect.PAY, 25.0), thanks(8.0),
				later(0.0, fx(SceneEffect.FACT, &"made_a_scene", -20.0, {"subject": "gigi", "object": "ettore", "text": "gigi ettore rosa don_livio"}), "giovedì")]),
		ending(&"terapia", "La terapia", &"ettore", "Dottore, so del mazzo. Ridia i soldi a Gigi e io non ne parlo con nessuno.",
			[secret(&"carte_segnate")],
			"Il mazzo. Ah. Vedremo, ved... no. <<Ha|Hai>> visto bene. È una debolezza, <<sa|sai>>? Non il denaro: vincere. Alla mia età non si vince più niente. Glieli ridò tutti, un po' per giovedì, che non se ne accorga. Lui crederà di essere diventato bravo. Mi sembra una buona terapia.",
			"Il dottore perderà apposta finché Gigi non avrà riavuto tutto. Gigi crederà di essere diventato bravo, e tu non gli hai detto niente.",
			[fx(SceneEffect.PACT, &"carte_segnate", 0.0, {"text": "silenzio"}), fx(SceneEffect.CLUE, Clue.confessed_id(&"carte_segnate")), fx(SceneEffect.TRUST, &"", 15.0),
				fx(SceneEffect.BETWEEN, &"pace", 10.0, {"subject": "gigi", "object": "ettore"}), later(7.0, fx(SceneEffect.MOOD, &"", 20.0, {"subject": "gigi"}))]),
		ending(&"soci", "Soci", &"ettore", "So del mazzo, dottore. Da giovedì facciamo a metà.",
			[secret(&"carte_segnate")],
			"A metà. Capisco. La diagnosi è ricatto, la prognosi è lunga. <<Tenga|Tieni>>: questo è l'acconto. Ma <<badi|bada>> che un medico sa sempre dove fa male, e a chi.",
			"Prendi la tua parte delle vincite del dottore. Gigi continua a perdere ogni giovedì, e il dottore non dimentica.",
			[fx(SceneEffect.PACT, &"carte_segnate", 0.0, {"text": "ricatto"}), fx(SceneEffect.CLUE, Clue.confessed_id(&"carte_segnate")), fx(SceneEffect.PAY, 30.0),
				fx(SceneEffect.REMEMBER, &"blackmailed", -25.0), fx(SceneEffect.REGARD, &"", -25.0)]),
		ending(&"detto_a_rosa", "La cassa della Rosa", &"rosa", "Rosa, lo sai dove finisce l'incasso del giovedì?",
			[secret(&"incasso_carte")],
			"L'incasso. 'Ho pagato il fornitore in contanti', mi diceva. E io che gli credevo, tesoro, io che so sempre tutto. Alle carte, col dottore! Stasera il Gigi dorme in cantina, con le sue trote. Hai fatto bene a dirmelo. Male per lui, bene per la cassa.",
			"Hai detto a Rosa dove finisce l'incasso. Lei ha chiuso la cassa a chiave, Gigi dorme in cantina, e sa benissimo chi ha parlato.",
			[fx(SceneEffect.REVEAL, &"incasso_carte", 0.0, {"text": "rosa"}), fx(SceneEffect.BETWEEN, &"lite", -25.0, {"subject": "rosa", "object": "gigi"}),
				fx(SceneEffect.REGARD, &"", -30.0, {"subject": "gigi"}), fx(SceneEffect.TRUST, &"", -30.0, {"subject": "gigi"}), fx(SceneEffect.REGARD, &"", 10.0),
				later(1.0, fx(SceneEffect.FACT, &"made_a_scene", -15.0, {"subject": "rosa", "object": "gigi", "text": "rosa gigi ettore"}))]),
	]
	d.lines = {
		"offerta": "Le carte? Benissimo! Cioè, male. Sai la barzelletta di quello che perde sempre? Sono io. Eh eh. Ogni giovedì il dottore mi pela. Sempre lui, sempre all'ultima mano. Dice che è statistica. Io la statistica non la conosco, ma la sfortuna sì, e questa non le somiglia. Dagli un'occhiata tu, a come gioca. Ma alla Rosa non una parola, eh.",
		"accettata": "Bravo. Il mazzo lo porta sempre lui, nella borsa. Io intanto giovedì gioco lo stesso: se smetto di colpo, capisce.",
		"rifiutata": "Va beh. Perderò con dignità. Eh eh. No, con dignità no.",
		"promemoria": "Allora, il dottore? Guarda il mazzo, quello suo. E guarda cosa fa con le mani quando dà le carte.",
	}
	return d


## A Ines è sparito il ditale d'argento dal davanzale. Segreto Mi1: è la gazza di
## Michele, e le cose stanno in una latta. Niente scena scritta: i finali sono righe
## dette a Ines, a Michele o a Rosa (che lo racconta a tutti).
static func cose_sparite() -> QuestDefinition:
	var d := QuestDefinition.new()
	d.id = &"cose_sparite"
	d.title = "Il ditale d'argento"
	d.giver = &"ines"
	d.summary = "A Ines è sparito dal davanzale il ditale d'argento di sua madre. E non è la prima cosa piccola e luccicante che sparisce in paese: gli occhiali di riserva del dottore, una chiave."
	d.min_affection = 6.0
	d.ask_label = "Hai perso qualcosa, Ines?"
	d.turn_in_label = "Per il tuo ditale…"
	d.reward_text = "Dipende da come la chiudi"
	d.objectives = [
		step(&"ladro", "Scopri chi fa sparire le cose che luccicano",
			"Sta' in piazza e guarda i davanzali. Nino ne sa qualcosa. E sotto il vecchio carretto c'è una latta.",
			[secret(&"gazza")]),
		decide("Decidi a chi dirlo", "A Ines, che è sua madre. A Michele, che non parla. O a Rosa, cioè a tutto il paese."),
	]
	d.endings = [
		ending(&"detto_a_ines", "Detto alla mamma", &"ines", "È una gazza. Quella di Michele. Le cose sono in una latta, sotto il carretto in piazza.",
			[secret(&"gazza")],
			"Una gazza. Di Michele. Lo sapevo che c'entravano le ali, te l'avevo detto che avevo un'idea. Mio figlio non parla con le persone e ha ammaestrato un uccello ladro. Lo sgrido? Lo sgrido. Poi gli chiedo come ha fatto. Tieni, questa l'ho fatta stamattina: te la sei guadagnata.",
			"Ines ha riavuto il ditale e Michele una sgridata. A te è toccata una minestra, e un bambino che per un po' non ti guarda.",
			[fx(SceneEffect.REVEAL, &"gazza", 0.0, {"text": "ines"}), fx(SceneEffect.REGARD, &"", 15.0), fx(SceneEffect.REGARD, &"", -15.0, {"subject": "michele"}),
				fx(SceneEffect.TRUST, &"", -15.0, {"subject": "michele"}), fx(SceneEffect.GIVE, &"minestra"), thanks(6.0)]),
		ending(&"patto_con_michele", "Una frase intera", &"michele", "So della gazza, e della latta. Riporta tu le cose, di notte. Io non ho visto niente.",
			[secret(&"gazza")],
			"Mh. Le riporto stanotte. Tutte. Anche la chiave. Mio papà di notte va nella montagna. Io non ho visto niente neanche io.",
			"Le cose sparite tornano sui davanzali, di notte, una alla volta. In paese nessuno sa come. Michele ti ha detto una frase intera, e non era sulla gazza.",
			[fx(SceneEffect.PACT, &"gazza", 0.0, {"text": "silenzio"}), fx(SceneEffect.TRUST, &"", 25.0), fx(SceneEffect.REGARD, &"", 15.0),
				fx(SceneEffect.CLUE, &"una_frase_intera@poesie"), later(1.0, fx(SceneEffect.MOOD, &"", 15.0, {"subject": "ines"})),
				later(1.0, fx(SceneEffect.REGARD, &"", 5.0, {"subject": "ines"}))]),
		ending(&"lo_sa_la_fontana", "Lo sa anche la fontana", &"rosa", "Lo sai chi ruba i ditali in paese, Rosa? Una gazza. Quella di Michele.",
			[secret(&"gazza")],
			"Una gazza! Del figlio dell'Ernesto! Oh, tesoro, questa è meglio del caffè. Aspetta che lo sappia il dottore, che per quegli occhiali ha dato la colpa a mezzo paese. Prima di sera lo sa anche la fontana.",
			"Prima di sera lo sapeva tutto il paese. Le cose sono tornate ai padroni tra le risate. In casa di Ernesto non ha riso nessuno, e si ricordano chi l'ha raccontato.",
			[fx(SceneEffect.REVEAL, &"gazza", 0.0, {"text": "paese"}), fx(SceneEffect.REGARD, &"", 8.0), fx(SceneEffect.REGARD, &"", -15.0, {"subject": "ines"}),
				fx(SceneEffect.REGARD, &"", -15.0, {"subject": "ernesto"}), fx(SceneEffect.REGARD, &"", -10.0, {"subject": "michele"})]),
	]
	d.lines = {
		"offerta": "Il ditale. Quello d'argento, di mia madre. L'avevo sul davanzale, mi giro per il filo e non c'è più. E non è il primo: al dottore sono spariti gli occhiali di riserva, in chiesa una chiave. Cose piccole, che luccicano. Un ladro che prende un ditale e lascia il portafoglio l'hai mai sentito? Guarda un po' in giro, tu che hai tempo. Ernesto dice che l'ho perso io. Ernesto dice tante cose.",
		"accettata": "Grazie. È piccolo così, con un bordo di fiorellini. In piazza si rammenda e si ascolta: comincia da lì.",
		"rifiutata": "Fa niente. Cucirò col dito nudo, come mia nonna.",
		"promemoria": "Il ditale non è tornato, no. Guarda i davanzali, in piazza. E guarda in alto: io un'idea ce l'ho, ma non la dico, se no ridi.",
	}
	return d


## L'appuntato cerca chi fa la roba di Bill: troppo pulita per venire da fuori. È la
## strada dentro la storia della miniera (docs/storia/segreti.md, sezione 1). Le scene
## scritte a mano dei tre (Il laboratorio, I teli dell'altare, Il quarto uomo) restano
## quelle che sono; la missione si chiude con la denuncia ("Quello che so…" con
## l'appuntato), con una pista falsa, o entrando nel giro.
static func il_cuoco() -> QuestDefinition:
	var d := QuestDefinition.new()
	d.id = &"il_cuoco"
	d.title = "Troppo pulita"
	d.giver = &"cuccurullo"
	d.summary = "L'appuntato ha sequestrato una bustina a Bill: roba troppo pulita per venire dalla città. Qualcuno la fa qui vicino. A lui in paese non parla nessuno; con te sì."
	d.min_affection = 10.0
	d.ask_label = "Qualcosa non Le torna, appuntato?"
	d.turn_in_label = "Per quella bustina…"
	d.reward_text = "Dipende da che parte stai"
	d.objectives = [
		step(&"bill", "Scopri da chi compra Bill",
			"Bill sta alla fermata della corriera. Parla solo con chi si fida, o quando non è in sé.",
			[SceneGate.either([SceneGate.make(SceneGate.CLUE, &"bill@roba_a_bill"), secret(&"roba_a_bill", 1), secret(&"miniera", 1)])]),
		step(&"chi", "Scopri chi la fa, e dove",
			"Il martedì e il sabato notte qualcuno sale verso la miniera: seguilo senza farti vedere. Oppure guarda in chiesa il lunedì sera tardi, o tra le carte del municipio.",
			[secret(&"miniera")]),
		step(&"prova", "Trova una prova",
			"Con una prova l'appuntato ti crede di sicuro. A parole dipende da quanto si fida di te.",
			[secret(&"miniera", 3)], true),
		decide("Decidi da che parte stare", "Puoi denunciarli all'appuntato (parlando con lui, «Quello che so…»), mandarlo su una pista falsa, o andare a parlare con loro."),
	]
	d.endings = [
		ending(&"verbale", "Il verbale", &"", "", [SceneGate.make(SceneGate.DENOUNCED, &"miniera")], "",
			"Hai denunciato il laboratorio della miniera. L'appuntato ha il caso che aspettava da anni: per Ernesto, il prete e il sindaco adesso parla la legge. Metà paese ti ringrazia, l'altra metà non ti saluta più.",
			[fx(SceneEffect.PAY, 60.0), fx(SceneEffect.TRUST, &"", 25.0), fx(SceneEffect.REGARD, &"", 20.0), thanks(10.0)]),
		ending(&"il_vecchio", "Il vecchio con la barba", &"", "", [SceneGate.make(SceneGate.DENOUNCED, &"roba_a_bill")], "",
			"All'appuntato hai dato solo Ernesto, per la roba venduta a Bill. Della miniera non hai detto niente: il prete e il sindaco restano dove sono.",
			[fx(SceneEffect.PAY, 30.0), fx(SceneEffect.TRUST, &"", 15.0), thanks(8.0)]),
		ending(&"quarto_uomo", "Il quarto uomo", &"", "", [SceneGate.make(SceneGate.FLAG, &"quarto_del_giro")], "",
			"Chi la fa lo sai benissimo: adesso lavori con loro. All'appuntato non dirai mai niente, e lui prima o poi si chiederà perché.",
			[fx(SceneEffect.SUSPICION, &"", 15.0)]),
		ending(&"corriera", "Quello della corriera", &"cuccurullo", "Viene da fuori, appuntato. La porta su uno con la corriera.",
			[SceneGate.either([SceneGate.make(SceneGate.CLUE, &"bill@roba_a_bill"), secret(&"roba_a_bill"), secret(&"miniera")])],
			"Quello della corriera. Si dà atto. E io che pensavo a un cuoco di qua... Peccato, era un bel caso. Metterò un uomo alla fermata. Cioè, mi ci metto io, che sono l'unico. Grazie lo stesso: tenga, per il disturbo.",
			"Hai mandato l'appuntato a guardare la fermata. È una mezza verità: di notte la montagna continua a fumare, e lui guarda dall'altra parte.",
			[fx(SceneEffect.PAY, 15.0), fx(SceneEffect.TRUST, &"", 5.0), thanks(4.0)]),
	]
	d.lines = {
		"offerta": "Si dà atto che Lei è uno che osserva. A me serve uno che osserva. Ho sequestrato una bustina al soggetto detto Bill. Roba troppo pulita: quella che sale dalla città arriva tagliata col gesso. Questa no. Questa la fanno qua vicino. A me in paese non parla nessuno: vedono la divisa e parlano del tempo. Con Lei parlano. Mi trovi chi la fa, e il sottoscritto se ne ricorda.",
		"accettata": "Uè, bravo. Cominci dal Bill: sta alla fermata. Io gliel'ho chiesto in dieci modi, e in dieci modi è stato zitto. A verbale non c'è niente: questa cosa resta tra me e Lei.",
		"rifiutata": "Si dà atto del rifiuto. Peccato. Ci pensi: da queste parti un amico in caserma serve più dell'ombrello.",
		"promemoria": "Novità sul cuoco? Si ricordi: roba pulita, fatta vicino. Il Bill sa da chi la prende. E di notte, su per la montagna, ogni tanto c'è una luce che non è la luna.",
	}
	return d


static func objective(id: StringName, kind: QuestObjective.Kind, text: String, hint: String, extra: Dictionary) -> QuestObjective:
	var o := QuestObjective.new()
	o.id = id
	o.kind = kind
	o.text = text
	o.hint = hint
	o.optional = bool(extra.get("optional", false))
	o.fact_id = StringName(extra.get("fact_id", &""))
	for item_id: Variant in extra.get("item_ids", []):
		o.item_ids.append(StringName(item_id))
	o.count = int(extra.get("count", 1))
	o.decoy_tag = StringName(extra.get("decoy_tag", &""))
	o.when.assign(extra.get("when", []))
	return o


## Un passo che è fatto quando valgono le condizioni `when` (SceneGate).
static func step(id: StringName, text: String, hint: String, when: Array, optional := false) -> QuestObjective:
	return objective(id, K.WHEN, text, hint, {"when": when, "optional": optional})


## L'ultimo passo di una missione con i finali: la scelta.
static func decide(text: String, hint: String) -> QuestObjective:
	return objective(&"decidi", K.DECIDE, text, hint, {})


## Un finale. `npc` = con chi si chiude parlando (&"" = da sola quando `when` vale).
static func ending(id: StringName, title: String, npc: StringName, label: String, when: Array, line: String, epilogue: String, effects: Array) -> QuestEnding:
	var e := QuestEnding.new()
	e.id = id
	e.title = title
	e.npc = npc
	e.label = label
	e.when.assign(when)
	e.line = line
	e.epilogue = epilogue
	e.effects.assign(effects)
	return e


## Una conseguenza (SceneEffect). `extra`: subject, object, text.
static func fx(kind: StringName, key: Variant = &"", amount: float = 0.0, extra: Dictionary = {}) -> SceneEffect:
	var e := SceneEffect.make(kind, key, amount)
	e.subject = StringName(extra.get("subject", &""))
	e.object = StringName(extra.get("object", &""))
	e.text = String(extra.get("text", ""))
	return e


## Una conseguenza che arriva tra `days` giorni, o alle 11 del prossimo `weekday`.
static func later(days: float, effect: SceneEffect, weekday := "") -> SceneEffect:
	var e := SceneEffect.make(SceneEffect.LATER, &"dopo", days)
	e.text = weekday
	e.later = effect
	return e


## Il giocatore sa il segreto `id` almeno a questo grado (1 sospetto, 2 lo sa, 3 ha la prova).
static func secret(id: StringName, level: int = 2) -> SceneGate:
	return SceneGate.make(SceneGate.SECRET, id, float(level))


## La scena scritta a mano `scene` è finita con `how`.
static func scene_ended(scene: StringName, how: StringName) -> SceneGate:
	return SceneGate.make(SceneGate.ENDING, StringName("%s:%s" % [scene, how]))


## Chi ha dato la missione si ricorda che gliel'hai chiusa (come le missioni a consegna).
static func thanks(weight: float) -> SceneEffect:
	return fx(SceneEffect.REMEMBER, QuestRules.VERB_DONE, weight)
