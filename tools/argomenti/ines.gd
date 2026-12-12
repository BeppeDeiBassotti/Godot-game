extends RefCounted
## Gli argomenti dell'Ines. Svelta, affettuosa, decisa, "Madonna santa"; Lei per due
## battute, poi tu. Su Michele è dolce e chiusa (perché vada nel bosco non lo spiega
## nessuno). Segreti: crede che Ernesto abbia l'amante, è nata in paese, è stata a Genova dai 18 ai 21 anni e lì è già sposata, è lei la
## "Nonna Cesira" della rivista. Sa che Ernesto non sa leggere.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"i_rammendo", "Che cosa <<sta|stai>> cucendo?", {
			"answer_surface": "Calze. In questa casa le calze si consumano come il pane.",
			"answer_half": "Facevo la sarta, a Genova. Ci sono stata tre anni, da ragazza: quassù non c'era niente. Poi sono tornata a casa, e ho sposato Ernesto, che mi conosce da quando ero in fasce. Dicono che è troppo vecchio per me. La gente ha sempre qualcosa da dire, Madonna santa.",
			"min_rapport_half": 15.0, "teaches_half": [&"ines_genova"], "affection_delta": 1.0,
		}),
		T.topic(&"prima_di_pianvecchio", "E a Genova, com'era?", {
			"requires": [&"ines_genova"], "secret_id": &"gia_sposata", "sensitivity": 8.0,
			"answer_surface": "Il mare, il porto. La nebbia di mare, che è diversa da questa: sa di sale.",
			"answer_half": "Ero scesa per lavorare. Laggiù non avevo nessuno. Nessuno! ...Perché mi guardi così? Parliamo d'altro.",
			"min_rapport_half": 30.0, "teaches_half": [&"ines_dice_nessuno"],
			"answer_truth": "A vent'anni mi sono sposata, a Genova. Lui beveva. Sono scappata una notte con una valigia, sono tornata a casa e non ho mai firmato niente. Il matrimonio con Ernesto non vale, capisci? Se lo sa lui, con quella gelosia... Madonna santa.",
			"min_rapport_truth": 90.0, "teaches_truth": [&"ines_gia_sposata"],
			"lie": "Niente, laggiù. Lavoravo e basta. Una vita noiosa, ti addormenteresti.",
			"lie_teaches": [&"ines_dice_niente_prima"],
		}),
		T.topic(&"i_foto", "Ho visto una foto di nozze. Tu, con un altro uomo.", {
			"clues": [&"foto_di_nozze", &"lettera_avvocato_genova"], "secret_id": &"gia_sposata", "sensitivity": 25.0,
			"answer_surface": "Mia sorella, al suo matrimonio. Ci somigliavamo tanto. Tanto.",
			"min_rapport_surface": -100.0, "affection_delta": -4.0,
			"answer_half": "Rimettila dove l'hai trovata. Ti prego. Ti prego. Ernesto non deve vederla mai.",
			"min_rapport_half": 60.0, "teaches_half": [&"ines_foto_nozze"],
		}),
		T.topic(&"hai_visto_mio_marito", "C'è qualcosa che <<la|ti>> preoccupa?", {
			"secret_id": &"amante_che_non_ce", "sensitivity": 4.0,
			"answer_surface": "Le calze, i conti, il bambino. Le solite cose.",
			"answer_half": "Senti... hai visto mio marito con qualcuno? Di notte? Una donna? Il martedì e il sabato esce, e torna che sa di freddo. Dimmi la verità, eh.",
			"min_rapport_half": 20.0, "teaches_half": [&"ines_crede_amante", &"ernesto_visto_notte"],
			"answer_truth": "Lo seguo, sai. Fino al ponte. Poi ho paura del buio e torno indietro. Ho fatto una lista di tutte le donne del paese, con le croci. Le ho crocettate quasi tutte. Restano la maestra e la Pina.",
			"min_rapport_truth": 50.0, "teaches_truth": [&"ines_lista_donne"],
			"lie": "Niente, niente. Sono stanca, tutto qui. Non dormo bene.",
			"lie_teaches": [&"ines_dice_stanca"],
		}),
		T.topic(&"i_ernesto", "E con Ernesto, come va?", {
			"about": &"ernesto", "secret_id": &"non_sa_leggere",
			"answer_surface": "Ernesto è un brav'uomo. Parla poco, ma quando parla vale.",
			"answer_half": "Ha i suoi orgogli. Le carte, in casa, le leggo io: le bollette, il giornale, le ordinanze. Lui dice che ha gli occhiali rotti. Sono rotti da quarant'anni, quegli occhiali.",
			"min_rapport_half": 30.0, "teaches_half": [&"ines_legge_per_ernesto"],
		}),
		T.topic(&"i_cesira", "<<Legge|Leggi>> la rivista con le ricette di Nonna Cesira?", {
			"secret_id": &"nonna_cesira", "sensitivity": 5.0,
			"answer_surface": "Io quella rivista la leggo e basta.",
			"answer_half": "Brava, la Nonna Cesira. Bravissima. Le ricette sono... ispirate. Diciamo ispirate.",
			"min_rapport_half": 30.0, "teaches_half": [&"cesira_ricette_ispirate"],
			"answer_truth": "Sono io! Nonna Cesira sono io. Mando le ricette e vinco i premi. Le copio dalla Rosa, quando le scrive sulla lavagna. Non dirglielo, che mi cava gli occhi con la forchetta.",
			"min_rapport_truth": 65.0, "teaches_truth": [&"ines_e_cesira"],
			"lie": "Io? Io quella rivista la leggo e basta. Chi ha il tempo di scrivere, con un marito e un bambino?",
			"lie_teaches": [&"ines_dice_solo_lettrice"],
		}),
		T.topic(&"i_michele", "E Michele, come sta?", {
			"about": &"michele",
			"answer_surface": "Michele è un bambino buono. Studia, aiuta, non dà fastidio a nessuno.",
			"answer_half": "Dorme poco, come suo padre. Ma è un bambino normale, eh. Normalissimo. Perché me lo <<chiede|chiedi>>?",
			"min_rapport_half": 25.0, "teaches_half": [&"michele_dorme_poco"],
		}),
		T.topic(&"i_michele_bosco", "<<Lo sa|Lo sai>> che Michele va nel bosco, di notte?", {
			"about": &"michele", "requires": [&"michele_bosco_notte"],
			"answer_surface": "Chi l'ha detto? Gente che parla. Michele di notte dorme.",
			"answer_half": "Michele è un bambino come gli altri. Va a scuola, fa i compiti, aiuta in casa. Parliamo d'altro, Madonna santa.",
			"min_rapport_half": 30.0, "affection_delta": -1.0,
		}),
		T.topic(&"i_paese", "Come <<si trova|ti trovi>> in paese?", {
			"answer_surface": "Bene. Quassù l'aria è buona e la gente si fa gli affari suoi. Quasi tutta.",
			"answer_half": "L'ostessa mi guarda come se le dovessi dei soldi. E Gigi ride sempre, anche quando non c'è niente da ridere.",
			"min_rapport_half": 20.0,
		}),
	]
