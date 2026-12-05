extends RefCounted
## Gli argomenti di Nino, 9 anni. Allegro, "perché?", ripete parola per parola quello che
## dicono i grandi senza capirlo; dà del tu. Segreti: crede che il suo papà sia
## l'appuntato, fa la spia per Rosa in cambio di caramelle, ha rotto lui la mano della
## santa. Sa della gazza di Michele.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"chi_e_tuo_papa", "Ce l'hai un papà?", {
			"secret_id": &"papa_carabiniere", "sensitivity": 2.0,
			"answer_surface": "Sì, ma la mamma dice che è lontano. Quanto lontano? Tu lo sai?",
			"teaches_surface": [&"nino_senza_padre"],
			"answer_half": "Io lo so chi è. Porta la divisa e il cappello. Me l'ha detto un uccellino. L'uccellino sono io, ah ah.",
			"min_rapport_half": 15.0, "teaches_half": [&"nino_papa_divisa"],
			"answer_truth": "È l'appuntato! Lo seguo e gli faccio il saluto, così. Lui fa finta di non capire perché è un segreto di servizio. La mamma dice che l'appuntato è un poveretto. Perché?",
			"min_rapport_truth": 40.0, "teaches_truth": [&"nino_crede_appuntato"], "affection_delta": 1.0,
		}),
		T.topic(&"n_caramelle", "Chi ti dà le caramelle?", {
			"secret_id": &"spia_di_rosa", "sensitivity": 3.0,
			"answer_surface": "La Rosa! Perché sono bravo. Me l'ha detto lei che sono bravo.",
			"answer_half": "La Rosa mi dà una caramella se le dico cosa dicono in negozio. Ieri le ho detto che la Ines ha comprato tre etti di burro. Tre! Perché le interessa il burro?",
			"min_rapport_half": 25.0, "teaches_half": [&"nino_spia_rosa"],
		}),
		T.topic(&"n_gigi", "E Gigi?", {
			"parent": &"n_caramelle", "about": &"gigi",
			"answer_surface": "Gigi mi dà le monetine di nascosto e dice di non dirlo alla Rosa. Perché?",
			"teaches_surface": [&"gigi_caramelle_nino"],
			"answer_half": "Gigi mi guarda come la mamma quando dormo. Me l'ha detto la mamma che lei mi guarda quando dormo.",
			"min_rapport_half": 25.0,
		}),
		T.topic(&"n_michele", "Conosci Michele?", {
			"about": &"michele", "secret_id": &"gazza",
			"answer_surface": "È il mio amico. Lui non lo sa. Non parla mai.",
			"answer_half": "Ha una gazza! Una volta l'ho seguito: sotto il ponte c'è una latta piena di cose che brillano. Non dirgli che l'ho seguito.",
			"min_rapport_half": 20.0, "teaches_half": [&"michele_latta_voce"],
		}),
		T.topic(&"n_michele_notte", "E di notte, Michele?", {
			"parent": &"n_michele", "about": &"michele",
			"answer_surface": "Di notte va nel bosco. L'ho visto dalla finestra. Io non ci vado, ho paura. Lui no.",
			"teaches_surface": [&"michele_bosco_notte"],
		}),
		T.topic(&"n_statua", "Sai chi ha rotto la mano della santa, in chiesa?", {
			"about": &"chiesa", "secret_id": &"statua_rotta", "sensitivity": 4.0,
			"answer_surface": "Michele! Lo dicono tutti.",
			"teaches_surface": [&"michele_colpa_statua"],
			"answer_half": "...Lo dicono tutti che è stato Michele. Lui non ha detto niente. Michele non dice mai niente. Perché me lo chiedi?",
			"min_rapport_half": 30.0,
			"answer_truth": "Sono stato io. Giocavo a palla in chiesa. Il dito l'ho tenuto, è nella mia scatola dei tesori. Michele ha detto 'mh' e il prete ha pensato che era lui. Non dirlo alla mamma!",
			"min_rapport_truth": 60.0, "teaches_truth": [&"nino_statua"],
			"lie": "È caduta da sola. Le statue cadono, lo dice la mamma. Le statue vecchie cadono.",
			"lie_teaches": [&"nino_dice_caduta"],
		}),
		T.topic(&"n_sentito", "Hai sentito qualcosa, in giro?", {
			"answer_surface": "La mamma dice che la Rosa ha la lingua lunga. E che Don Livio compra troppe candele.",
			"teaches_surface": [&"livio_candele"],
			"answer_half": "E la mamma ha detto che il sindaco ha un diploma da quarantanove euro. Quanto costa un diploma vero?",
			"min_rapport_half": 20.0, "teaches_half": [&"aldo_diploma_posta"],
		}),
		T.topic(&"n_cane", "Ti piace il cane di Ottavio?", {
			"answer_surface": "Sì! Corre velocissimo. Io quasi. Un giorno lo batto.",
			"answer_half": "Ottavio dice che il cane sente la campana prima che suoni. Io non ci credo. Però il cane abbaia.",
			"min_rapport_half": 15.0, "affection_delta": 1.0,
		}),
	]
