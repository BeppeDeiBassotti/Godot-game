extends RefCounted
## Gli argomenti del sindaco, Cav. Aldo Ferraris. Burocratese ("in qualità di", "si
## procederà"), numera le cose, tira fuori la fascia; dà sempre del Lei. Segreti: porta i
## pacchi della miniera in città, al Biondo, e fa arrivare la vetreria "per la scuola", il Comune cancellato dalle carte della Provincia, il
## titolo di Cavaliere comprato per posta. Bill è suo figlio, e fa finta di non conoscerlo.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"a_comune", "Che cosa fa il sindaco, qui?", {
			"about": &"municipio",
			"answer_surface": "Amministro. Primo: protocollo. Secondo: timbro. Terzo: vigilo. Il Comune non si governa da solo, sa.",
			"answer_half": "Mi scrivo le ordinanze, me le timbro e le appendo in bacheca. Le legge la Rosa, ogni tanto. Gli altri no, ma le rispettano lo stesso. Quasi.",
			"min_rapport_half": 15.0, "teaches_half": [&"aldo_ordinanze"], "affection_delta": 1.0,
		}),
		T.topic(&"a_ordinanze", "Ci sono regole, qui in paese?", {
			"about": &"municipio",
			"answer_surface": "Tre ordinanze in vigore, affisse in bacheca. Primo: funghi solo col patentino, trenta euro qui in municipio, se no quaranta di multa. Secondo: vietato orinare sulla pubblica via, venti euro. Terzo: niente armi in vista nel centro abitato, cinquanta. Le fa rispettare l'Arma.",
			"teaches_surface": [&"ordinanza_patentino_funghi", &"ordinanza_divieto_orinare", &"ordinanza_divieto_armi"],
			"affection_delta": 1.0,
		}),
		T.topic(&"e_la_provincia", "E dalla Provincia, notizie?", {
			"parent": &"a_comune", "requires": [&"aldo_ordinanze"], "secret_id": &"comune_cancellato", "sensitivity": 10.0,
			"answer_surface": "Le pratiche seguono il loro corso. La Provincia ha i suoi tempi, noi i nostri.",
			"answer_half": "La Provincia è lenta. Le lettere arrivano a Domodossola e poi tornano indietro. Ma il silenzio, in amministrazione, è assenso. Si procede.",
			"min_rapport_half": 30.0, "teaches_half": [&"provincia_non_scrive"],
			"answer_truth": "Sulle carte nuove Pianvecchio non c'è. Un errore di un geometra. Ho scritto undici volte. In punta di diritto, le mie ordinanze non valgono niente. Ma il Comune va avanti lo stesso, con fondi propri. Se lo dice in giro, il paese non esiste più. Capisce?",
			"min_rapport_truth": 80.0, "teaches_truth": [&"aldo_comune_cancellato"],
			"lie": "Ottimi rapporti. Mi hanno appena rinnovato il timbro. Guardi che bel timbro.",
			"lie_teaches": [&"aldo_dice_timbro"],
		}),
		T.topic(&"a_timbro", "Il timbro del Comune sembra fatto a mano.", {
			"clues": [&"timbro_fatto_a_mano", &"lettera_della_provincia"], "secret_id": &"comune_cancellato", "sensitivity": 15.0,
			"answer_surface": "Artigianato locale. Valorizziamo le eccellenze del territorio. Primo: il legno. Secondo: l'inchiostro.",
			"min_rapport_surface": -100.0, "affection_delta": -2.0,
			"answer_half": "Quello vecchio si è consumato. Il nuovo... me lo sono fatto. Tanto chi controlla? Nessuno controlla. Nessuno.",
			"min_rapport_half": 55.0, "teaches_half": [&"aldo_timbro_fatto"],
		}),
		T.topic(&"a_cavaliere", "Perché <<la|ti>> chiamano Cavaliere?", {
			"secret_id": &"cavaliere", "sensitivity": 4.0,
			"answer_surface": "Per meriti civili. Il diploma è in municipio, incorniciato, col sigillo.",
			"answer_half": "Ordine di San Bernardo del Monferrato. Un ordine antico. Antichissimo. Fondato... recentemente, in un certo senso.",
			"min_rapport_half": 35.0, "teaches_half": [&"aldo_ordine_strano"],
			"answer_truth": "Quarantanove euro, per posta, in contrassegno. L'ordine non esiste: l'ho capito quando ho aperto il pacco. Ma 'Cavaliere' suona bene, e la fascia da sola non bastava.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"aldo_cavaliere_comprato"],
			"lie": "Me l'hanno conferito per meriti civili. C'era anche un prefetto. Credo un prefetto.",
			"lie_teaches": [&"aldo_dice_meriti"],
		}),
		T.topic(&"a_lunedi", "Dove va, il primo lunedì del mese?", {
			"secret_id": &"miniera", "sensitivity": 8.0,
			"answer_surface": "In Provincia. Riunione. Primo: pratiche. Secondo: firme. Terzo: rientro.",
			"teaches_surface": [&"aldo_dice_provincia"],
			"answer_half": "In Provincia, e poi in città. Un sindaco deve curare i rapporti con il territorio. Anche con certi... fornitori. Ma questo non è a verbale.",
			"min_rapport_half": 45.0, "teaches_half": [&"aldo_in_citta"],
		}),
		T.topic(&"a_vetreria", "Dice che va in Provincia. Ma le arrivano pacchi di vetreria da laboratorio.", {
			"requires": [&"aldo_dice_provincia", &"aldo_pacchi_vetreria"], "secret_id": &"miniera", "sensitivity": 20.0,
			"answer_surface": "Vetreria? Materiale didattico! Per il laboratorio di scienze della scuola. C'è una delibera. La cerco. La cerco e gliela faccio vedere.",
			"min_rapport_surface": -100.0, "affection_delta": -3.0,
		}),
		T.topic(&"a_quaderno", "Tra le <<sue|tue>> carte c'è un quaderno: date, grammi, cifre.", {
			"clues": [&"quaderno_delle_consegne", &"registro_trasferte", &"chiave_cancello_miniera"],
			"secret_id": &"miniera", "sensitivity": 25.0,
			"answer_surface": "Lei ha frugato negli atti del Comune? Primo: è un reato. Secondo: è la contabilità del gasolio della scuola. In grammi. È un sistema mio.",
			"min_rapport_surface": -100.0, "affection_delta": -5.0,
			"answer_half": "Senta. Le cose che tengono in piedi questo paese non stanno scritte da nessuna parte. La scuola, il riscaldamento, lo stipendio della maestra. Vuole che chiuda tutto? No? Allora quel quaderno non l'ha visto.",
			"min_rapport_half": 70.0, "teaches_half": [&"aldo_paga_il_comune"],
		}),
		T.topic(&"a_bill", "Conosce quello che dorme alla fermata?", {
			"about": &"bill", "secret_id": &"figlio_del_sindaco", "sensitivity": 8.0,
			"answer_surface": "Un soggetto senza fissa dimora. In carico ai servizi sociali. Che non abbiamo.",
			"answer_half": "...Lo conoscevo. Tanto tempo fa. Era un'altra persona. Io ero un'altra persona. Fine della seduta.",
			"min_rapport_half": 50.0, "teaches_half": [&"aldo_conosce_bill"],
			"answer_truth": "È mio figlio. Guglielmo. L'ho cacciato di casa che era un ragazzo, e adesso dorme sotto una lamiera a cento metri dal municipio per farmela pagare. Ci riesce. Ci riesce benissimo.",
			"min_rapport_truth": 85.0, "teaches_truth": [&"bill_figlio_sindaco"],
			"lie": "Mai visto prima. Lo giuro sulla fascia.",
			"lie_teaches": [&"aldo_dice_mai_visto"],
		}),
		T.topic(&"a_papa", "<<Dice|Dici>> di non conoscere Bill. Ma Bill, da ubriaco, <<la|ti>> chiama papà.", {
			"requires": [&"aldo_dice_mai_visto", &"bill_chiama_papa"], "hidden_by_knowledge": [&"bill_figlio_sindaco"],
			"secret_id": &"figlio_del_sindaco", "sensitivity": 15.0,
			"answer_surface": "Da ubriaco dice tante cose. Anche 'papà'. A tutti. ...Mi lasci in pace, la prego. Per una volta senza numeri: mi lasci in pace.",
			"min_rapport_surface": -100.0, "teaches_surface": [&"aldo_conosce_bill"],
			"affection_delta": -4.0, "trust_delta": 3.0,
		}),
		T.topic(&"a_fascia", "<<Porta|Porti>> sempre la fascia?", {
			"answer_surface": "La fascia tricolore è un simbolo. I simboli non vanno in ferie.",
			"answer_half": "Mia moglie me l'ha cucita da una tovaglia, buonanima. È più bella di quella vera.",
			"min_rapport_half": 25.0, "teaches_half": [&"aldo_vedovo"],
		}),
		T.topic(&"a_maestra", "E la maestra?", {
			"about": &"chiara", "secret_id": &"miniera", "sensitivity": 3.0,
			"answer_surface": "Una risorsa preziosa per la comunità. La scuola è aperta finché c'è lei.",
			"answer_half": "Lo stipendio glielo paga il Comune. Con fondi propri. Propri, sì. Se se ne va, la scuola chiude e i bambini scendono a valle. Non se ne deve andare. Non se ne deve andare.",
			"min_rapport_half": 35.0, "teaches_half": [&"aldo_paga_maestra"],
		}),
		T.topic(&"a_paese", "Che cosa ne <<pensa|pensi>> del paese?", {
			"answer_surface": "Una comunità esemplare. Primo: nessuna lite registrata. Secondo: nessuna multa non pagata.",
			"answer_half": "Ernesto non mi saluta, il margaro mi lascia la capra davanti al municipio e Don Livio fa le sue ordinanze dal pulpito. Concorrenza sleale.",
			"min_rapport_half": 20.0,
		}),
	]
