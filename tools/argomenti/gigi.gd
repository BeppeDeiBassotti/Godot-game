extends RefCounted
## Gli argomenti di Gigi, il marito di Rosa. Barzellette che non fanno ridere, "ai miei
## tempi", la trota, ride da solo ("ah ah"); dà del tu. Su Nino e la Pina cambia
## discorso. Segreti: è il padre di Nino, si gioca l'incasso a carte, è "Il Grande
## Luigini". Sa da dove viene la grappa e sospetta che Bruno non torni.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"g_osteria", "Come va l'osteria?", {
			"about": &"osteria",
			"answer_surface": "Si tira avanti! Il vino è buono, i clienti un po' meno, ah ah.",
			"answer_half": "Rosa la sera fa i conti e sospira. Il mercoledì va a Torino dalla sarta e torna senza vestiti nuovi. Io porto su il vino dalla cantina e faccio finta di non vedere.",
			"min_rapport_half": 20.0, "teaches_half": [&"rosa_conti", &"rosa_gite_torino"],
		}),
		T.topic(&"g_trota", "Che cos'è quella trota sul muro?", {
			"answer_surface": "Quattro chili e due, nel '79, nel torrente qui sotto! Nessuno ci crede.",
			"answer_half": "Va bene, va bene: era della pescheria di Biella. Ma il torrente gliel'ho fatto vedere, alla trota. Ai miei tempi bastava.",
			"min_rapport_half": 15.0, "affection_delta": 1.0,
		}),
		T.topic(&"g_carte", "Si gioca forte, il giovedì?", {
			"secret_id": &"incasso_carte", "sensitivity": 5.0,
			"answer_surface": "Briscola, tra amici. Due soldi per il gusto.",
			"answer_half": "Due soldi, ehm. Più di due. Ma non dirlo a Rosa.",
			"min_rapport_half": 30.0,
			"answer_truth": "L'incasso della settimana. Lo perdo col dottore, lo rimetto, lo riperdo. Il venerdì Rosa conta la cassa e io dico che ho pagato il fornitore in contanti. Il fornitore sono io, ah ah. Non ridere.",
			"min_rapport_truth": 55.0, "teaches_truth": [&"gigi_gioca_incasso"],
			"lie": "Si gioca un caffè! Chi perde offre il caffè. Ai miei tempi si giocava la mucca.",
			"lie_teaches": [&"gigi_dice_caffe"],
		}),
		T.topic(&"g_vince", "E chi vince?", {
			"parent": &"g_carte",
			"answer_surface": "Il dottore. Sempre il dottore. Dice che è statistica. Ah ah. Io la statistica non l'ho mai battuta.",
			"teaches_surface": [&"ettore_vince_sempre"],
		}),
		T.topic(&"come_sta_tuo_fratello", "Dove vai, un sabato al mese?", {
			"secret_id": &"grande_luigini", "sensitivity": 4.0,
			"answer_surface": "Da mio fratello, che sta male. Poveretto. Povero... Carlo.",
			"answer_half": "Da mio fratello Franco. Carlo? Ho detto Carlo? Franco. Si chiama Franco. Gli porto le barzellette, che lo tirano su. Ah ah.",
			"min_rapport_half": 30.0, "teaches_half": [&"gigi_fratello_nomi"],
			"answer_truth": "Va bene, te lo dico. Un sabato al mese faccio il prestigiatore ai matrimoni, a Torino. 'Il Grande Luigini'. Colombe dal cappello, carte che spariscono. Le barzellette brutte qui le dico apposta, così nessuno sospetta che ho talento. Fratelli non ne ho.",
			"min_rapport_truth": 65.0, "teaches_truth": [&"gigi_grande_luigini"],
			"lie": "Da mio fratello. Sta male. Molto male. Ma guarisce sempre il lunedì, ah ah.",
			"lie_teaches": [&"gigi_dice_fratello"],
		}),
		T.topic(&"g_bottega", "Come va con la bottega del paese?", {
			"secret_id": &"padre_nino", "sensitivity": 10.0,
			"answer_surface": "La bottega? C'è tutto, e quello che non c'è la Pina lo ordina.",
			"answer_half": "Il bambino della Pina, Nino, è sveglio come una faina. Gli porto le caramelle di nascosto. Che male c'è.",
			"min_rapport_half": 40.0, "teaches_half": [&"gigi_caramelle_nino"],
			"answer_truth": "Nino è mio. La Pina non vuole niente, solo che stia zitto. Ogni mese le lascio una busta. E le caramelle gliele porto. Rosa non lo sa. Rosa non deve saperlo mai.",
			"min_rapport_truth": 80.0, "teaches_truth": [&"gigi_padre_nino"],
			"lie": "Gli voglio bene come a un nipote. Che c'è di male? Ai miei tempi i bambini si viziavano tutti, anche quelli degli altri.",
			"lie_teaches": [&"gigi_dice_nipote"],
		}),
		T.topic(&"g_bruno", "E il marito della Pina?", {
			"about": &"pina", "secret_id": &"bruno_non_torna",
			"answer_surface": "Bruno? Quello della corriera. Sempre in giro.",
			"answer_half": "In giro da tre anni, eh. La giacca è ancora sull'attaccapanni, piena di polvere. Io dico che non torna. Ma io non dico niente, ah ah. Zitto.",
			"min_rapport_half": 35.0, "teaches_half": [&"bruno_non_torna_voce"],
		}),
		T.topic(&"g_grappa", "Da dove viene la grappa senza etichetta?", {
			"about": &"osteria", "secret_id": &"grappa_ernesto",
			"answer_surface": "Da Biella! Biella, la capitale della grappa. Lo sanno tutti.",
			"answer_half": "Da Biella come la mia trota, diciamo. Viene da molto più vicino. Da una cantina con dentro un minatore. Ah ah. Non l'hai sentito da me.",
			"min_rapport_half": 25.0, "teaches_half": [&"grappa_di_ernesto_voce"],
		}),
		T.topic(&"g_michele", "<<Ha|Hai>> mai visto il figlio di Ernesto, di notte?", {
			"about": &"michele",
			"answer_surface": "Michele? Quello non lo vedi neanche di giorno, ah ah.",
			"answer_half": "Una volta, chiudendo l'osteria, l'ho visto passare verso il bosco. Scalzo. Non l'ho detto a nessuno: i bambini fanno cose strane.",
			"min_rapport_half": 25.0, "teaches_half": [&"michele_bosco_notte"],
		}),
	]
