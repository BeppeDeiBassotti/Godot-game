extends RefCounted
## Gli argomenti di Giulia. Parla veloce: "cioè", "tipo", "praticamente", parole inglesi
## del lavoro, ironia, domande a raffica; dà del tu a tutti. Segreti: la promozione finta
## (l'hanno licenziata), il giallo su Pianvecchio coi nomi veri (l'assassino è Ernesto),
## viale Monza (è scappata dopo aver investito un ciclista). Ha il quaderno del nonno,
## minatore a Santa Barbara, con una frase che non capisce.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"perche_sei_tornata", "Perché <<è|sei>> tornata da Milano?", {
			"about": &"giulia", "secret_id": &"viale_monza", "sensitivity": 5.0,
			"answer_surface": "Avevo bisogno d'aria. Tipo, aria vera, non quella dei condizionatori.",
			"answer_half": "Milano di notte è... cioè, le strade. Le macchine. Le biciclette. Ok, cambio argomento. Sorry.",
			"min_rapport_half": 30.0, "teaches_half": [&"giulia_paura_strade"],
			"answer_truth": "Una notte, in viale Monza. Ero in macchina, tardi, stanca. Un ciclista. Non mi sono fermata. Non mi sono fermata, capisci? Lui è ancora in ospedale e io sono qui a fotografare i larici. Ecco. Adesso lo sai.",
			"min_rapport_truth": 90.0, "teaches_truth": [&"giulia_viale_monza"],
			"lie": "Te l'ho detto: l'aria. Solo l'aria. Tipo, guarda che cielo. A Milano il cielo è un'opinione.",
			"lie_teaches": [&"giulia_dice_aria"],
		}),
		T.topic(&"g_bicicletta", "Prima, quando è passata la bicicletta, sei diventata bianca.", {
			"clues": [&"paura_della_bicicletta", &"ritaglio_viale_monza", &"lettere_dell_avvocato"],
			"secret_id": &"viale_monza", "sensitivity": 15.0,
			"answer_surface": "Mi ha spaventata, tutto qui. Qui le biciclette non ci sono, tipo mai.",
			"min_rapport_surface": -100.0, "affection_delta": -2.0,
			"answer_half": "Non mi piacciono, le biciclette. Non chiedermi perché. Davvero. Non chiedermelo.",
			"min_rapport_half": 55.0,
		}),
		T.topic(&"come_va_il_lavoro", "Come va il lavoro?", {
			"secret_id": &"promozione_finta", "sensitivity": 4.0,
			"answer_surface": "Benissimo! Lavoro da remoto, mi hanno promossa. Senior qualcosa, praticamente.",
			"answer_half": "Il lavoro era intenso. Era. È! È intenso. Call, deadline, tipo un sacco di roba.",
			"min_rapport_half": 30.0, "teaches_half": [&"giulia_lavoro_al_passato"],
			"answer_truth": "Mi hanno licenziata. Il portatile è sempre aperto sulla stessa pagina perché non c'è nessuna pagina. Non dirlo a Rosa, ti prego, che in mezz'ora lo sa la valle.",
			"min_rapport_truth": 55.0, "teaches_truth": [&"giulia_senza_lavoro"],
			"lie": "Promossa! Mi pagano per stare qui. Tipo il sogno di chiunque.",
			"lie_teaches": [&"giulia_dice_promossa"],
		}),
		T.topic(&"g_lettera", "Ho visto la lettera di licenziamento.", {
			"requires": [&"oggetto_lettera_licenziamento"], "hidden_by_knowledge": [&"giulia_senza_lavoro"],
			"secret_id": &"promozione_finta", "sensitivity": 15.0,
			"answer_truth": "Mi hai frugato in casa? ...Sì, mi hanno licenziata. Contento? Adesso lo sai. Se lo dici a Rosa lo sa tutta la valle, e io muoio. Tipo letteralmente.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"giulia_senza_lavoro"],
			"affection_delta": -8.0, "trust_delta": -3.0,
		}),
		T.topic(&"cosa_scrivi", "Cosa scrivi, al portatile?", {
			"secret_id": &"giallo", "sensitivity": 5.0,
			"answer_surface": "Una tesi sulla montagna. Spopolamento, cose così. Molto accademico.",
			"answer_half": "È tipo... un romanzo. In un paese di montagna. Inventato! Un paese inventato, con una fontana, un'osteria e un minatore. Completamente inventato.",
			"min_rapport_half": 30.0, "teaches_half": [&"giulia_romanzo"],
			"answer_truth": "Ok: è un giallo. Su Pianvecchio, coi nomi veri. L'assassino è Ernesto. Non guardarmi così, ha la faccia giusta! Se vuoi ci sei anche tu. Come eroe, tipo.",
			"min_rapport_truth": 65.0, "teaches_truth": [&"giulia_giallo_ernesto"],
			"lie": "Una tesi. Sulla montagna. Te l'ho detto. Noiosissima, giuro.",
			"lie_teaches": [&"giulia_dice_tesi"],
		}),
		T.topic(&"g_capitoli", "Ho letto dei capitoli in cui Ernesto ammazza qualcuno.", {
			"clues": [&"capitoli_stampati"], "hidden_by_knowledge": [&"giulia_giallo_ernesto"],
			"secret_id": &"giallo", "sensitivity": 12.0,
			"answer_truth": "Hai frugato nel mio cassetto?! ...Ok. Ok. È un romanzo. Fiction! Ernesto non deve saperlo, ti prego, mi spacca il portatile con l'accetta. Che poi, tipo, sarebbe un bel capitolo.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"giulia_giallo_ernesto"],
			"affection_delta": -4.0, "trust_delta": 2.0,
		}),
		T.topic(&"g_nonno", "<<Le|Ti>> interessa la miniera?", {
			"about": &"miniera", "secret_id": &"miniera",
			"answer_surface": "Mio nonno ci lavorava, a Santa Barbara. Ho il suo quaderno. Scriveva malissimo, tipo un medico.",
			"teaches_surface": [&"giulia_nonno_minatore"],
			"answer_half": "C'è una frase che non capisco: 'in fondo al ramo basso una sala grande, asciutta, che sulle carte non c'è'. E l'altra notte, in una foto dei larici a posa lunga, dalla montagna saliva un filo di fumo. Lassù non ci sono case. Me lo sento, qui qualcuno fa finta di niente.",
			"min_rapport_half": 25.0, "teaches_half": [&"sala_non_sulle_carte"],
		}),
		T.topic(&"g_paese", "Com'è tornare qui, dopo Milano?", {
			"answer_surface": "Tipo vivere in un presepe dove le statuine ti giudicano.",
			"answer_half": "Qui tutti sanno tutto di tutti e nessuno dice niente a nessuno. Cioè, il paradiso di chi scrive. Lo dico per dire, eh.",
			"min_rapport_half": 20.0, "affection_delta": 1.0,
		}),
		T.topic(&"g_ernesto", "Cosa ne pensi di Ernesto?", {
			"about": &"ernesto",
			"answer_surface": "Mi fa paura e mi piace. Tipo un orso che intaglia.",
			"answer_half": "Ha una faccia da personaggio. Hai presente? Quelli che nei libri hanno un segreto. Lo guardo e prendo appunti. Non dirglielo, eh.",
			"min_rapport_half": 30.0,
		}),
	]
