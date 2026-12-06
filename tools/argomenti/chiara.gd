extends RefCounted
## Gli argomenti della maestra, Chiara Rovere. Entusiasta, corregge l'italiano di tutti,
## cita i poeti a metà; passa presto al tu. Segreti: il trasferimento (la risposta c'è,
## la tiene Rosa), i romanzi di "Fiamma Dolomiti", i soldi della scuola persi al gioco.
## Ha letto le poesie di Michele e sospetta che la posta arrivi già aperta.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"c_scuola", "Come va la scuola?", {
			"about": &"scuola",
			"answer_surface": "Benissimo! Due alunni, ma che alunni. La scuola più piccola della provincia, credo.",
			"answer_half": "Nino non sta fermo un minuto e Michele non dice una parola. Insieme fanno un alunno normale.",
			"min_rapport_half": 15.0, "affection_delta": 1.0,
		}),
		T.topic(&"c_michele", "E Michele, a scuola?", {
			"about": &"michele", "secret_id": &"poesie",
			"answer_surface": "Bravissimo in matematica. Un po' silenzioso, ma il silenzio non è un difetto. È una figura retorica.",
			"answer_half": "Ho trovato il suo quaderno nel banco. Poesie, una per ogni persona del paese. Perfette. Strane e perfette. Da uno che dice solo 'mh'. Non ci dormo, la notte.",
			"min_rapport_half": 30.0, "teaches_half": [&"michele_poesie_voce"],
		}),
		T.topic(&"c_nino", "E Nino?", {
			"about": &"nino",
			"answer_surface": "Un terremoto. Simpatico, però. Ha la parlantina della mamma.",
			"answer_half": "Nel tema sul papà ha disegnato un carabiniere, col cappello e tutto. Gli ho chiesto chi era. Ha detto: 'Segreto di servizio'.",
			"min_rapport_half": 35.0, "teaches_half": [&"nino_papa_divisa"],
		}),
		T.topic(&"c_poeti", "<<Le|Ti>> piace la poesia?", {
			"answer_surface": "'Sempre caro mi fu quest'ermo colle'. Ecco, quassù l'ermo colle c'è davvero. Anche troppo.",
			"answer_half": "Scrivo anch'io. Poesie brutte, sul paese. Una fa: 'Pianvecchio, nebbia e fontana, la posta arriva una volta a settimana'. Vedi? Brutte.",
			"min_rapport_half": 20.0, "affection_delta": 1.0,
		}),
		T.topic(&"c_futuro", "<<Pensa|Pensi>> di restare, a Pianvecchio?", {
			"secret_id": &"trasferimento", "sensitivity": 6.0,
			"answer_surface": "Chi lo sa. Dove c'è una scuola, c'è una maestra.",
			"answer_half": "Ogni giorno chiedo se c'è posta. Ogni giorno niente. Si dice 'nulla', in italiano corretto. Nulla.",
			"min_rapport_half": 25.0, "teaches_half": [&"chiara_chiede_posta"],
			"answer_truth": "Ho chiesto il trasferimento a Torino. La risposta doveva arrivare settimane fa. A volte penso che la Rosa la legga prima di me. 'Legga', congiuntivo. Ecco: lo penso al congiuntivo.",
			"min_rapport_truth": 50.0, "teaches_truth": [&"chiara_trasferimento"],
			"lie": "Restare? Ma certo! Io qui sto benissimo. Dove lo trovo un posto così?",
			"lie_teaches": [&"chiara_dice_resta"],
		}),
		T.topic(&"c_posta", "Come arriva la posta, qui?", {
			"about": &"posta", "secret_id": &"posta_aperta",
			"answer_surface": "Con la corriera, poi Ottavio, poi la Rosa, poi forse tu. Una filiera.",
			"answer_half": "Arriva chiusa. Chiusa due volte, però: la colla sopra la colla. A scuola insegno che non si fanno supposizioni. Però.",
			"min_rapport_half": 35.0, "teaches_half": [&"buste_incollate_voce"],
		}),
		T.topic(&"che_bozze_correggi", "Cosa <<fa|fai>> la sera, dopo la scuola?", {
			"secret_id": &"fiamma_dolomiti", "sensitivity": 4.0,
			"answer_surface": "Correggo bozze per una casa editrice. Virgole, accenti. Un lavoro da certosini.",
			"answer_half": "Bozze di romanzi... sentimentali. 'Le sue mani, ruvide come la corteccia del larice...' Questo, per esempio, l'ho corretto io. Lo so a memoria. Per caso.",
			"min_rapport_half": 30.0, "teaches_half": [&"chiara_sa_margaro"],
			"answer_truth": "Fiamma Dolomiti sono io. Sì, quella del 'Margaro selvaggio'. Mezza valle li compra di nascosto dalla Pina. Tóni? Che c'entra Tóni? Chi ha detto Tóni? Si dice 'chi ha nominato'.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"chiara_fiamma"],
			"lie": "Virgole. Solo virgole. Una vita di virgole.",
			"lie_teaches": [&"chiara_dice_bozze"],
		}),
		T.topic(&"c_bozze", "Sul tavolo c'erano le bozze del 'Margaro selvaggio'.", {
			"clues": [&"bozze_del_margaro", &"scaffale_fiamma"], "hidden_by_knowledge": [&"chiara_fiamma"],
			"secret_id": &"fiamma_dolomiti", "sensitivity": 12.0,
			"answer_truth": "Le correggo! Le correggo e basta. ...Va bene. Le scrivo. Ma se lo dici a Tóni mi trasferisco da sola, a piedi, stanotte.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"chiara_fiamma"],
			"affection_delta": -3.0, "trust_delta": 2.0,
		}),
		T.topic(&"c_fondo", "Come si paga la scuola, qui?", {
			"about": &"scuola", "secret_id": &"soldi_scuola", "sensitivity": 6.0,
			"answer_surface": "Il sindaco ha un fondo. Non chiedermi da dove vengono i soldi: insegno italiano, non ragioneria.",
			"teaches_surface": [&"aldo_paga_scuola"],
			"answer_half": "Quest'anno il fondo non basta mai. Il gasolio è aumentato. Molto. Tanto. Moltissimo: il superlativo assoluto, si usa così.",
			"min_rapport_half": 45.0, "teaches_half": [&"chiara_fondo_non_basta"],
			"answer_truth": "Gioco. Di notte, col telefono, in piazza dove c'è campo. Ho perso dei soldi con gente di Torino che mi scrive lettere brutte. E ho preso dal fondo della scuola. Lo rimetto. Lo rimetto, giuro. 'Lo rimetterò': futuro semplice.",
			"min_rapport_truth": 85.0, "teaches_truth": [&"chiara_gioca"],
			"lie": "Il gasolio è aumentato, te l'ho detto. Le caldaie bevono più di Gigi.",
			"lie_teaches": [&"chiara_dice_gasolio"],
		}),
		T.topic(&"c_telefono", "Ti ho vista in piazza a notte fonda, col telefono.", {
			"clues": [&"telefono_di_notte", &"lettere_di_minaccia", &"registro_del_fondo"],
			"secret_id": &"soldi_scuola", "sensitivity": 15.0,
			"answer_surface": "C'è campo solo lì. Telefonavo a mia madre. A mezzanotte. È nottambula.",
			"min_rapport_surface": -100.0, "affection_delta": -2.0,
			"answer_half": "Non dirlo al sindaco. Ti prego. Non a lui.",
			"min_rapport_half": 60.0, "teaches_half": [&"chiara_teme_sindaco"],
		}),
	]
