extends RefCounted
## Gli argomenti del dottor Ettore Benvenuti. Latinorum, prognosi cupe ("vedremo,
## vedremo"), ipocondriaco; dà del Lei. Segreti: il diploma del cugino, la bara nel
## ripostiglio, il mazzo segnato del giovedì. Sa della malattia di Rosa (segreto medico)
## e dei pagherò di Gigi.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"e_ambulatorio", "Quando è aperto l'ambulatorio?", {
			"about": &"ambulatorio",
			"answer_surface": "Martedì e venerdì mattina, dalle nove a mezzogiorno. Gli altri giorni faccio il giro delle case. Il medico condotto conduce, appunto.",
			"answer_half": "Se sta male si stenda sul lettino, di là. Quindici euro e la rimetto in piedi. Ma devo esserci io, eh: il lettino da solo non cura nessuno.",
			"min_rapport_half": 10.0, "teaches_half": [&"ettore_lettino"], "affection_delta": 1.0,
		}),
		T.topic(&"e_salute", "Come sta, dottore?", {
			"answer_surface": "Bene, bene. Pressione regolare. Credo. Me la misuro tre volte al giorno, per scrupolo.",
			"answer_half": "Stamattina avevo un formicolio al braccio sinistro. Poi era il gatto che ci dormiva sopra. Ma non si sa mai. Ho trentasette e due, sa? Febbricola. Vedremo, vedremo.",
			"min_rapport_half": 20.0, "teaches_half": [&"ettore_ipocondriaco"],
		}),
		T.topic(&"e_riposo", "Dove riposa, quando ha un attimo?", {
			"secret_id": &"bara", "sensitivity": 4.0,
			"answer_surface": "Nel ripostiglio. C'è un armadio per le lenzuola. Molto comodo, per un armadio.",
			"answer_half": "Mi abituo, caro. Memento mori. Uno deve sapere come ci si sta, prima. Ci si sta benino, sa? Un po' stretti di spalle.",
			"min_rapport_half": 35.0, "teaches_half": [&"ettore_si_abitua"],
			"answer_truth": "Mi sono comprato la bara. Noce, imbottita. Il pomeriggio ci dormo, per abituarmi. Le pompe funebri mi hanno fatto lo sconto: dicono che sono un cliente sicuro.",
			"min_rapport_truth": 65.0, "teaches_truth": [&"ettore_bara"],
			"lie": "Un armadio per le lenzuola. Lungo. Di noce. Con le maniglie ai lati, per comodità.",
			"lie_teaches": [&"ettore_dice_armadio"],
		}),
		T.topic(&"e_ripostiglio", "Nel ripostiglio dell'ambulatorio c'è una bara.", {
			"clues": [&"bara_nel_ripostiglio", &"ricevuta_pompe_funebri", &"dorme_nella_bara"],
			"hidden_by_knowledge": [&"ettore_bara"], "secret_id": &"bara", "sensitivity": 8.0,
			"answer_truth": "Ah. L'ha vista. È la mia. Prenotata, pagata, provata. Non lo dica ai pazienti, che già mi guardano male quando faccio le prognosi.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"ettore_bara"],
			"affection_delta": -1.0, "trust_delta": 2.0,
		}),
		T.topic(&"dove_ti_sei_laureato", "Dove si è laureato, dottore?", {
			"secret_id": &"specializzazione", "sensitivity": 6.0,
			"answer_surface": "A Pavia. C'è il diploma appeso in ambulatorio, con la cornice dorata.",
			"teaches_surface": [&"ettore_dice_pavia"],
			"answer_half": "Pavia, con lode. O era Padova? Torino? Una di quelle con le colonne. Sono passati tanti anni, e la memoria è il primo organo che se ne va.",
			"min_rapport_half": 30.0, "teaches_half": [&"ettore_diploma_confuso"],
			"answer_truth": "Il diploma è di mio cugino. Ettore Benvenuti anche lui, stesso nome, stessa nonna. A me è mancato l'ultimo esame. Poi è morto il vecchio medico e qui serviva qualcuno. Il cugino ogni tanto mi scrive: 'quando me la ridai?'. Resti tra noi.",
			"min_rapport_truth": 80.0, "teaches_truth": [&"ettore_diploma_cugino"],
			"lie": "Medicina interna, centodieci e lode. Mi chiamavano già professore, all'epoca.",
			"lie_teaches": [&"ettore_dice_professore"],
		}),
		T.topic(&"e_diploma_anno", "Sul diploma c'è un anno di nascita che non torna.", {
			"clues": [&"diploma_anno_sbagliato", &"lettera_del_cugino"], "secret_id": &"specializzazione", "sensitivity": 15.0,
			"answer_surface": "Un errore di stampa. In medicina gli errori di stampa sono frequentissimi. Anche nelle ricette.",
			"min_rapport_surface": -100.0, "affection_delta": -2.0,
			"answer_half": "Lei è un tipo osservatore. Le dico solo questo: senza di me, il medico più vicino è a quaranta minuti di curve. Ci pensi, prima di parlare. Prognosi riservata.",
			"min_rapport_half": 55.0, "teaches_half": [&"ettore_avverte"],
		}),
		T.topic(&"e_carte", "Vince spesso a carte, il giovedì?", {
			"secret_id": &"carte_segnate", "sensitivity": 5.0,
			"answer_surface": "È statistica, caro. La statistica è una scienza esatta, quando la si aiuta.",
			"answer_half": "Diciamo che ho un occhio clinico. Anche per i dorsi delle carte. Soprattutto per quelli.",
			"min_rapport_half": 40.0, "teaches_half": [&"ettore_occhio_clinico"],
			"answer_truth": "Il mazzo è segnato. Un puntino sul dorso: con la lente si vede. Lo faccio da vent'anni. Sono ipocondriaco, non scemo: un medico di montagna vive di poco.",
			"min_rapport_truth": 75.0, "teaches_truth": [&"ettore_bara_carte"],
			"lie": "Statistica, caro. Pura statistica. E un dono di natura, che non si trasmette.",
			"lie_teaches": [&"ettore_dice_statistica"],
		}),
		T.topic(&"e_gigi", "E Gigi, a carte?", {
			"parent": &"e_carte", "about": &"gigi", "secret_id": &"incasso_carte",
			"answer_surface": "Gigi gioca col cuore. Il cuore, a carte, è un organo inutile.",
			"answer_half": "Perde l'incasso dell'osteria. Ogni giovedì. Ho un cassetto pieno di pagherò firmati 'G.'. Prognosi infausta, per la sua cassa.",
			"min_rapport_half": 25.0, "teaches_half": [&"gigi_gioca_incasso"],
		}),
		T.topic(&"e_rosa", "Rosa sta bene?", {
			"about": &"rosa", "secret_id": &"malattia_rosa",
			"answer_surface": "Segreto professionale. Il paziente è sacro. Anche quello che non paga.",
			"answer_half": "Le dico solo questo, e non da medico: le stia vicino. Il mercoledì a Torino non va dalla sarta. Ecco. Ho parlato troppo. Mea culpa.",
			"min_rapport_half": 55.0, "teaches_half": [&"rosa_malata_voce"],
		}),
		T.topic(&"e_funghi", "Dei funghi, che ne dice?", {
			"about": &"bosco",
			"answer_surface": "Che se ne raccoglie uno che non conosce, me lo porti prima di mangiarlo. Non dopo. Dopo è tardi.",
			"answer_half": "L'anno scorso Ottavio ha mangiato un'amanita perché 'era bella rossa'. L'ho tenuto due giorni sul lettino. Dice che era stata la grappa.",
			"min_rapport_half": 20.0, "affection_delta": 1.0,
		}),
		T.topic(&"e_prete", "E Don Livio?", {
			"about": &"don_livio",
			"answer_surface": "Ci dividiamo i malati: io il corpo, lui il resto. Un buon accordo.",
			"answer_half": "Quando vado in visita da qualcuno, lui arriva sempre mezz'ora dopo. Non capisco se mi segue o se si fida poco della mia medicina.",
			"min_rapport_half": 25.0, "teaches_half": [&"livio_segue_dottore"],
		}),
	]
