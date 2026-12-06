extends RefCounted
## Gli argomenti di Ernesto. Piemontese di montagna, frasi corte, "neh", "boja": dà del
## Lei. Segreti: il laboratorio nella miniera (non lo confessa mai, ci va sempre da solo), la grappa in cantina,
## non sa leggere. Sa del passato di Ottavio, e lo difende.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"e_legno", "Cosa <<intaglia|intagli>>, a quel banco?", {
			"during_actions": [&"intagliare"], "seen_things": [&"intagliare@casa_ernesto"],
			"answer_surface": "Animali. Capre, camosci. Una volta un gallo, ma è venuto male.",
			"answer_half": "Mio padre intagliava. Le mani devono fare qualcosa, se no la testa pensa.",
			"min_rapport_half": 15.0, "affection_delta": 1.0,
		}),
		T.topic(&"e_miniera", "<<Lei lavorava|Lavoravi>> in miniera?", {
			"about": &"miniera", "secret_id": &"miniera", "sensitivity": 4.0,
			"answer_surface": "Trentadue anni. Talco. Nell'ottantasei l'hanno chiusa, e amen.",
			"teaches_surface": [&"ernesto_minatore", &"miniera_chiusa_86"],
			"answer_half": "Caposquadra, ero. L'ultimo turno l'ho fatto io, e la chiave del cancello... be', la chiave l'ho riconsegnata. Quasi tutte. Là sotto ci sono gallerie che sulle carte non ci sono, neh. Meglio lasciarle stare.",
			"min_rapport_half": 25.0, "teaches_half": [&"ernesto_ultimo_turno"],
		}),
		T.topic(&"e_miniera_oggi", "Ci <<torna|torni>> mai, lassù?", {
			"parent": &"e_miniera", "about": &"miniera", "secret_id": &"miniera", "sensitivity": 10.0,
			"answer_surface": "A fare cosa? È chiusa. C'è il cancello del Comune, col lucchetto.",
			"answer_half": "Uno che ci ha lasciato trent'anni ci torna a guardare, boja. Ma i tornanti, con queste ginocchia... Si sta meglio in cantina.",
			"min_rapport_half": 40.0, "teaches_half": [&"ernesto_sale_miniera"],
		}),
		T.topic(&"e_notte", "Dove <<va|vai>>, il martedì e il sabato notte?", {
			"requires": [&"ernesto_visto_notte"], "about": &"miniera", "secret_id": &"miniera", "sensitivity": 15.0,
			"answer_surface": "A dormire, dove <<vuole|vuoi>> che vada.",
			"answer_half": "Giù in cantina, a farmi una grappa. Alla mia età il sonno è come la corriera: passa quando vuole lui.",
			"min_rapport_half": 30.0, "teaches_half": [&"ernesto_dice_cantina"],
		}),
		T.topic(&"e_luce_sentiero", "<<Lei dice|Dici>> che di notte sta in cantina. Ma sul sentiero della miniera c'è una luce.", {
			"requires": [&"ernesto_dice_cantina", &"luci_sentiero_miniera"], "about": &"miniera",
			"secret_id": &"miniera", "sensitivity": 20.0,
			"answer_surface": "Una luce. Sarà il Lungo, come dice il margaro. Io sto in cantina. ...E <<lei|tu>> di notte non <<vada|andare>> su per quel sentiero, neh. È brutto. Si cade.",
			"min_rapport_surface": -100.0, "affection_delta": -3.0,
		}),
		T.topic(&"e_cristallo_azzurro", "In cantina <<sua|tua>> c'era un cristallino azzurro, per terra.", {
			"clues": [&"cristallo_azzurro"], "secret_id": &"miniera", "sensitivity": 14.0,
			"answer_surface": "Zucchero. L'Ines fa le meringhe.",
			"answer_half": "Sale grosso. Per la grappa, ci vuole. ...No, non lo assaggi, boja! Non si assaggia niente, in cantina mia. Neh.",
			"min_rapport_half": 30.0, "teaches_half": [&"ernesto_cristallo_sale"], "affection_delta": -1.0,
		}),
		T.topic(&"e_giacca_puzza", "Stamattina la <<sua|tua>> giacca puzzava di ammoniaca.", {
			"clues": [&"puzza_di_chimica"], "secret_id": &"miniera", "sensitivity": 12.0,
			"answer_surface": "Il pollaio. Le galline non profumano di violetta.",
			"answer_half": "La calce dell'orto, e l'alambicco. A una certa età si puzza di quello che si fa, neh. ...E le mani? Le mani me le sono bruciate con la stufa. Non mi guardi così.",
			"min_rapport_half": 35.0, "affection_delta": -1.0,
		}),
		T.topic(&"e_grappa", "La grappa che gira in paese la <<fa lei|fai tu>>?", {
			"clues": [&"alambicco", &"odore_in_cantina", &"bottiglie_senza_etichetta"],
			"secret_id": &"grappa_ernesto", "sensitivity": 8.0,
			"answer_surface": "Io? La compro. Da un amico di Biella.",
			"answer_half": "L'amico di Biella ha un alambicco come il mio, diciamo.",
			"min_rapport_half": 30.0,
			"answer_truth": "La faccio io, in cantina, dietro la botte. Gigi la versa all'osteria, il margaro se ne porta su una damigiana. Mezza valle la beve e nessuno chiede. Ne vuole un goccio? Così siamo complici, neh.",
			"min_rapport_truth": 50.0, "teaches_truth": [&"ernesto_fa_grappa"],
			"lie": "È grappa di un amico di Biella. Bravo, l'amico. Un artista.",
			"lie_teaches": [&"ernesto_dice_biella"], "trust_delta": 2.0,
		}),
		T.topic(&"e_biella", "<<Mi ha|Mi hai>> detto che la grappa viene da Biella. Ma in paese dicono che la <<fa lei|fai tu>>.", {
			"requires": [&"ernesto_dice_biella", &"grappa_di_ernesto_voce"], "hidden_by_knowledge": [&"ernesto_fa_grappa"],
			"secret_id": &"grappa_ernesto", "sensitivity": 10.0,
			"answer_truth": "Il margaro ha la lingua lunga come la barba. Va bene: la grappa è mia. Ma se lo sa il sindaco, la multa la paga chi ha parlato, neh.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"ernesto_fa_grappa"],
			"affection_delta": -3.0, "trust_delta": 3.0,
		}),
		T.topic(&"leggimi_la_bacheca", "<<Ha|Hai>> letto le ordinanze in bacheca?", {
			"secret_id": &"non_sa_leggere", "sensitivity": 6.0,
			"answer_surface": "Le ordinanze il sindaco le scrive per il sindaco. Io le salto.",
			"answer_half": "<<Me le legga lei|Leggimele tu>>, che ho lasciato gli occhiali a casa. Ad alta voce, neh. Piano.",
			"min_rapport_half": 20.0, "teaches_half": [&"ernesto_occhiali"],
			"answer_truth": "Gli occhiali non ce li ho. Non li ho mai avuti. Non so leggere, ecco. A dodici anni ero già sotto terra, e le lettere non me le ha insegnate nessuno. L'Ines legge per me. Adesso lo <<sa|sai>> anche <<lei|tu>>. Basta così.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"ernesto_non_legge"],
			"lie": "Lette, lette. Roba da sindaco. Gli occhiali li ho a casa, ma le ho lette.",
			"lie_teaches": [&"ernesto_dice_letto"],
		}),
		T.topic(&"e_giornale", "Prima <<teneva|tenevi>> il giornale al contrario.", {
			"clues": [&"giornale_al_contrario", &"patentino_con_la_croce"], "secret_id": &"non_sa_leggere", "sensitivity": 12.0,
			"answer_surface": "Guardavo le figure. Le figure si guardano come si vuole.",
			"answer_half": "Gli occhi, alla mia età, fanno quello che vogliono. Non <<lo dica|dirlo>> in giro, che il sindaco mi fa la multa anche per quello.",
			"min_rapport_half": 40.0, "affection_delta": -2.0,
		}),
		T.topic(&"e_ines", "E l'Ines?", {
			"about": &"ines",
			"answer_surface": "L'Ines è la cosa migliore che mi è capitata dopo i settant'anni. E anche prima.",
			"answer_half": "La sera mi legge il giornale. Ha una bella voce. Io chiudo gli occhi e sento le notizie come la radio.",
			"min_rapport_half": 25.0, "teaches_half": [&"ines_legge_per_ernesto"], "affection_delta": 1.0,
		}),
		T.topic(&"e_ottavio", "Che <<ne pensa|ne pensi>> di Ottavio?", {
			"about": &"ottavio", "secret_id": &"fuoco", "sensitivity": 3.0,
			"answer_surface": "Brav'uomo. Parla poco. Come me.",
			"answer_half": "Una volta, da ragazzo, il paese gli ha voltato le spalle. Io no. Uno sbaglia, paga, e poi basta. Non le dico altro, neh.",
			"min_rapport_half": 40.0, "teaches_half": [&"ottavio_passato"],
		}),
		T.topic(&"e_campana", "E la campana che suona di notte?", {
			"about": &"campana",
			"answer_surface": "Il vento.",
			"answer_half": "Non è il vento. Neanche io so cos'è, e di cose sotto terra ne ho viste. Quando suona mi giro dall'altra parte e conto fino a cento.",
			"min_rapport_half": 30.0, "teaches_half": [&"campana_nessuno_sa"],
		}),
		T.topic(&"e_michele", "E Michele, <<suo|tuo>> figlio?", {
			"about": &"michele",
			"answer_surface": "Michele studia. È bravo coi numeri. Più di me.",
			"answer_half": "È un bambino normale. Normale. Non <<stia|stare>> a sentire la gente.",
			"min_rapport_half": 25.0,
		}),
		T.topic(&"e_michele_notte", "<<Lo sa|Lo sai>> che Michele esce, di notte?", {
			"parent": &"e_michele", "about": &"michele", "requires": [&"michele_bosco_notte"],
			"refusal": "No.",
			"answer_half": "In questa casa ognuno ha le sue notti. <<Lasci|Lascia>> stare il bambino.",
			"min_rapport_half": 40.0, "affection_delta": -2.0,
		}),
	]
