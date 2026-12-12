extends RefCounted
## Gli argomenti di Don Livio. Gentile e in ansia, si corregge da solo ("cioè... no, sì"),
## latino quando ha paura, "figliolo"; dà sempre del Lei al giocatore. Segreti: i
## bustine pesate in sacrestia (la miniera: la ricetta è sua), il gemello (è Lino, non Livio), le
## lettere alla Pina nel breviario. Sa di Bill (il figlio del sindaco, la lattina),
## sospetta dell'Ines e delle carte del dottore. La campana non sa chi la suona.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"l_campana", "La campana suona davvero da sola?", {
			"about": &"campana",
			"answer_surface": "Il Signore ha i suoi modi.",
			"answer_half": "Io di notte non la tocco. Glielo giuro su... ehm, su quello che vuole.",
			"min_rapport_half": 20.0, "teaches_half": [&"campana_non_livio"],
			"answer_truth": "Non lo so chi la suona, figliolo. Non lo so. E non sono sicuro di volerlo sapere. Timor Domini, cioè... timore e basta.",
			"min_rapport_truth": 55.0, "teaches_truth": [&"campana_nessuno_sa"],
		}),
		T.topic(&"l_fede", "Lei ci crede, nei miracoli?", {
			"parent": &"l_campana", "secret_id": &"gemello", "sensitivity": 8.0,
			"answer_surface": "Certo. È il mio mestiere, crederci.",
			"answer_half": "Ehm. Diciamo che la messa la so a memoria. A memoria, figliolo, come le poesie a scuola. Il resto è... un'altra faccenda.",
			"min_rapport_half": 35.0, "teaches_half": [&"livio_messa_a_memoria"],
			"answer_truth": "Non sono Livio. Sono Lino, il fratello. Gemelli. Lui nel novantotto è scappato in Argentina con una donna, e io ho messo la tonaca per non dare il dispiacere alla mamma. La messa l'ho imparata dai libri. Mea culpa, mea... cioè, la mia.",
			"min_rapport_truth": 85.0, "teaches_truth": [&"livio_e_lino"],
			"lie": "Ogni giorno di più, figliolo. Ogni giorno di più.",
			"lie_teaches": [&"livio_dice_fede"],
		}),
		T.topic(&"dove_hai_studiato", "Dove ha studiato, Don Livio?", {
			"secret_id": &"gemello", "sensitivity": 6.0,
			"answer_surface": "In seminario. A... ehm, a Novara. Sì. Novara.",
			"answer_half": "Del seminario ricordo poco. Le scale. Un cortile. Mio fratello... cioè, i miei compagni. Ma parliamo d'altro, figliolo, è passato tanto tempo.",
			"min_rapport_half": 25.0, "teaches_half": [&"livio_fratello"],
		}),
		T.topic(&"l_latino", "Il latino della messa, prima, era... strano.", {
			"clues": [&"latino_sbagliato", &"foto_seminario@gemello"], "secret_id": &"gemello", "sensitivity": 12.0,
			"answer_surface": "Il latino si dimentica, figliolo. Anche il Papa sbaglia le declinazioni. Credo.",
			"answer_half": "Ehm. Il latino l'ho imparato tardi. Da solo. Da un libro. Cioè, in seminario. Da un libro del seminario.",
			"min_rapport_half": 40.0, "affection_delta": -1.0,
		}),
		T.topic(&"l_buenos_aires", "Ho visto una lettera da Buenos Aires, firmata Livio.", {
			"clues": [&"lettera_da_buenos_aires"], "secret_id": &"gemello", "sensitivity": 20.0,
			"answer_surface": "È di un parente. Un cugino. In famiglia ci chiamiamo tutti Livio, è una tradizione. Una tradizione!",
			"min_rapport_surface": -100.0,
			"answer_half": "Mio fratello. Sta bene, mi scrive. Lui ha fatto altre scelte. Io ho fatto le sue. Cioè... non mi faccia dire altro, la prego.",
			"min_rapport_half": 50.0, "teaches_half": [&"livio_fratello_argentina"], "affection_delta": -3.0,
		}),
		T.topic(&"e_la_pina", "E la Pina, del negozio?", {
			"about": &"pina", "secret_id": &"lettere_alla_pina", "sensitivity": 5.0,
			"answer_surface": "Una brava donna. Brava. Mi tiene da parte il pane.",
			"answer_half": "La Pina... ehm. Ha degli occhi... cioè, ha un negozio molto ordinato. Molto. Di cosa parlavamo?",
			"min_rapport_half": 25.0, "teaches_half": [&"livio_arrossisce_pina"],
			"answer_truth": "Le scrivo delle lettere. Non le spedisco. Le tengo nel breviario, tra i salmi. Un prete non dovrebbe, lo so. Ma il cuore non ha letto il diritto canonico, figliolo.",
			"min_rapport_truth": 75.0, "teaches_truth": [&"livio_ama_pina"],
			"lie": "La Pina? Una parrocchiana come le altre. Prego per lei come prego per tutti. Né più né meno. Meno, anzi.",
			"lie_teaches": [&"livio_dice_parrocchiana"],
		}),
		T.topic(&"l_breviario", "Nel <<suo|tuo>> breviario ci sono delle lettere per la Pina.", {
			"clues": [&"lettere_nel_breviario"], "hidden_by_knowledge": [&"livio_ama_pina"],
			"secret_id": &"lettere_alla_pina", "sensitivity": 15.0,
			"answer_truth": "Sono preghiere. Preghiere con... ehm, con un destinatario preciso. Non gliele dica, per carità. È una donna sposata. Con quello della corriera. Che non c'è mai, ma è sposata.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"livio_ama_pina"],
			"affection_delta": -2.0, "trust_delta": 3.0,
		}),
		T.topic(&"l_offerte", "La busta delle offerte è sempre piena?", {
			"about": &"chiesa", "secret_id": &"miniera", "sensitivity": 6.0,
			"answer_surface": "Il Signore provvede, figliolo.",
			"answer_half": "Il paese è generoso. Molto. Più di quanto... ehm. Abbiamo rifatto il tetto e la corda della campana. Deo gratias. E a chi di dovere.",
			"min_rapport_half": 35.0, "teaches_half": [&"livio_offerte_generose"],
		}),
		T.topic(&"l_banconote", "Nella busta delle offerte ci sono banconote da cinquecento.", {
			"clues": [&"banconote_nella_busta"], "secret_id": &"miniera", "sensitivity": 18.0,
			"answer_surface": "Un benefattore! Anonimo. Molto anonimo. Viene per la campana: la campana è famosa, sa? Più di quanto si creda.",
			"min_rapport_surface": -100.0, "affection_delta": -3.0,
			"answer_half": "Non tocchi quella busta, figliolo. La prego. Ci sono cose che tengono in piedi un paese, e nessuno deve chiedere da dove vengono. Nemmeno io me lo chiedo. Quasi mai.",
			"min_rapport_half": 50.0, "teaches_half": [&"livio_busta_offerte"],
		}),
		T.topic(&"l_sacrestia", "L'altra notte in sacrestia c'era la luce accesa.", {
			"clues": [&"visto_in_sacrestia"], "secret_id": &"miniera", "sensitivity": 20.0,
			"answer_surface": "Pregavo. Si prega anche di notte. Anzi, di notte si prega meglio: Dio ha meno da fare.",
			"min_rapport_surface": -100.0, "affection_delta": -2.0,
			"answer_half": "Pesavo... l'incenso. Le ostie. Ci vuole precisione, con le cose sacre: al grammo. Al decimo di grammo. Una volta insegnavo... no, niente. Per carità di Dio, non me lo chieda.",
			"min_rapport_half": 60.0, "teaches_half": [&"livio_pesa_bustine"],
		}),
		T.topic(&"l_bill", "Perché aiuta quello della fermata?", {
			"about": &"bill", "secret_id": &"lattina",
			"answer_surface": "Le opere di misericordia, figliolo. Dar da mangiare agli affamati. È nel programma.",
			"answer_half": "Mette via le monetine per una bambina. Sua figlia, a Torino. Ogni settimana le manda un disegno, e io imbusto. Non lo dica a nessuno: è l'unica cosa che ha.",
			"min_rapport_half": 30.0, "teaches_half": [&"bill_figlia"],
		}),
		T.topic(&"l_bill_famiglia", "E la famiglia di Bill?", {
			"parent": &"l_bill", "about": &"bill", "secret_id": &"figlio_del_sindaco", "sensitivity": 4.0,
			"answer_surface": "Tutti abbiamo un padre, figliolo. Anche quelli che dormono alla fermata.",
			"answer_half": "Il padre ce l'ha qui, a cento metri. Con la fascia. Non dica che gliel'ho detto io: ci provo, a rimetterli insieme. Ma il sindaco ha la testa più dura del campanile.",
			"min_rapport_half": 50.0, "teaches_half": [&"bill_figlio_sindaco_voce"],
		}),
		T.topic(&"l_ines", "L'Ines viene a confessarsi?", {
			"about": &"ines", "secret_id": &"gia_sposata", "sensitivity": 3.0,
			"answer_surface": "Il segreto della confessione, figliolo. Sigillum. È sacro.",
			"answer_half": "Le dico solo che a Genova non ha fatto solo la sarta. E che certi sacramenti, cioè... certi sacramenti non si cancellano tornando a casa. Non ho detto niente. Niente. Requiem.",
			"min_rapport_half": 50.0, "teaches_half": [&"ines_genova_voce"],
		}),
		T.topic(&"l_carte", "Gioca a carte anche lei, il giovedì?", {
			"secret_id": &"carte_segnate",
			"answer_surface": "Io guardo. Guardare non è peccato.",
			"answer_half": "Il dottore vince sempre. Sempre. E guarda le carte con una lentina, 'per la presbiopia'. Io non accuso nessuno, figliolo. Ma anche la Provvidenza ha i suoi limiti.",
			"min_rapport_half": 30.0, "teaches_half": [&"ettore_vince_sempre"],
		}),
	]
