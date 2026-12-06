extends RefCounted
## Gli argomenti di Tóni Gallo, il margaro. Proverbi, grugniti ("Mh."), parla con la capra
## Bianchina e le passa la parola ("Eh, Bianchina?"); dà del tu. È l'unico pastore. Di
## notte vede la luce sul sentiero della miniera e crede che sia il Lungo. Segreti: la
## canapaia troppo grande, la toma per il Lungo, la moglie sotto il larice. Compra la
## grappa da Ernesto, sospetta della Ginevra di Ottavio, crede che nessuno gli scriva più.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"t_bianchina", "Come si chiama la capra?", {
			"answer_surface": "Bianchina. Mh. Perché è bianca. Non serve tanta fantasia, lassù.",
			"answer_half": "Mi viene dietro da otto anni. Anche all'osteria. La Rosa all'inizio diceva di no, poi le ha dato il pane. Adesso la capra ha il suo posto e io no.",
			"min_rapport_half": 10.0, "teaches_half": [&"toni_bianchina_osteria"], "affection_delta": 2.0,
		}),
		T.topic(&"t_toma", "Che cosa fai, lassù?", {
			"about": &"baita_margaro",
			"answer_surface": "Mungo, faccio la toma, porto le bestie al pascolo. Il martedì e il sabato scendo dalla Pina.",
			"answer_half": "La toma la pago al Comune, in natura. Il sindaco è salito una volta a contarmi le capre. Una. Ha scritto 'una' sul registro ed è sceso. Da allora mi porta rispetto.",
			"min_rapport_half": 20.0, "teaches_half": [&"toni_toma_pina"],
		}),
		T.topic(&"t_ottavio", "E Ottavio?", {
			"about": &"ottavio", "secret_id": &"quarta_ginevra",
			"answer_surface": "Mh. Faceva il mio mestiere. Male. Adesso fa il postino. Peggio.",
			"answer_half": "La sua capra, Ginevra. Dice che è sempre quella. Io me la ricordo con la macchia a destra. Adesso ce l'ha a sinistra. Le capre non cambiano lato, eh Bianchina?",
			"min_rapport_half": 20.0, "teaches_half": [&"ginevra_macchia"],
		}),
		T.topic(&"t_fumo", "Che cosa fumi?", {
			"secret_id": &"canapaia", "sensitivity": 5.0,
			"answer_surface": "Tabacco. Mh. Più o meno.",
			"answer_half": "Erbe di montagna. Le coltivo io, dietro il recinto. Fanno bene alle ossa e male alla memoria. Non ricordo chi me l'ha detto.",
			"min_rapport_half": 30.0, "teaches_half": [&"toni_canapa"],
			"answer_truth": "Ne coltivo più di quanta ne fumo. Il resto lo prende il ragazzo della fermata e la vende, e mi porta su il sale e il tabacco vero. Chi semina raccoglie, chi raccoglie vende. Eh, Bianchina?",
			"min_rapport_truth": 65.0, "teaches_truth": [&"toni_canapa_a_bill"],
			"lie": "È per le bestie. Fa bene alle capre. Guarda Bianchina com'è serena.",
			"lie_teaches": [&"toni_dice_per_capre"],
		}),
		T.topic(&"le_luci_del_lungo", "Di notte, dalla baita, vedi qualcosa?", {
			"about": &"bosco", "secret_id": &"toma_per_il_lungo", "sensitivity": 5.0,
			"answer_surface": "Di notte dormo. Mh. Quasi sempre.",
			"answer_half": "Le luci. Sul sentiero della miniera, il martedì e il sabato: una luce che sale e poi sparisce dentro il monte. È il Lungo. Gli lascio una fetta di toma sul sasso, ogni sera, così mi lascia stare. La mattina non c'è più. Mangia, il Lungo.",
			"min_rapport_half": 30.0, "teaches_half": [&"luci_sentiero_miniera", &"toni_toma_lungo"],
		}),
		T.topic(&"t_luci", "Che luce era?", {
			"parent": &"le_luci_del_lungo", "about": &"miniera", "secret_id": &"miniera",
			"answer_surface": "Una luce. Gialla. Che dondola.",
			"answer_half": "Una lanterna, quasi. E una puzza che scende dal bosco, di piscio di gatto e di vernice. Le capre lassù non ci vanno. Il Lungo puzza, eh Bianchina? Chi l'avrebbe detto.",
			"min_rapport_half": 40.0, "teaches_half": [&"luce_lanterna_puzza"],
		}),
		T.topic(&"t_toma_sasso", "Hai lasciato una fetta di toma su un sasso.", {
			"clues": [&"toma_sul_sasso", &"lascia_la_toma"], "secret_id": &"toma_per_il_lungo", "sensitivity": 6.0,
			"answer_surface": "È per le volpi.",
			"min_rapport_surface": -100.0,
			"answer_half": "Per il Lungo. Non ridere. Chi ride del Lungo, il Lungo se lo ricorda.",
			"min_rapport_half": 30.0, "teaches_half": [&"toni_toma_lungo"],
		}),
		T.topic(&"tua_moglie_ti_scrive", "Eri sposato, Tóni?", {
			"secret_id": &"larice", "sensitivity": 6.0,
			"answer_surface": "Mh. Una volta. È scappata con un francese, nel settantanove. Lo sanno tutti.",
			"teaches_surface": [&"toni_moglie_francese"],
			"answer_half": "Dalla Francia, in quarant'anni, neanche una cartolina. Neanche una. Le donne di qui sono così: quando vanno, vanno.",
			"min_rapport_half": 35.0, "teaches_half": [&"toni_nessuna_cartolina"],
			"answer_truth": "Non è andata in Francia. Litigavamo, sul dirupo. È scivolata. L'ho messa sotto il larice dell'alpeggio, quello dove non mi siedo mai. Si chiamava Teresa. Adesso lo sai. Bianchina, guarda da un'altra parte.",
			"min_rapport_truth": 90.0, "teaches_truth": [&"toni_larice"],
			"lie": "In Francia, col suo francese. Starà mangiando le lumache. Buon pro le faccia.",
			"lie_teaches": [&"toni_dice_francia"],
		}),
		T.topic(&"t_larice", "Sotto il larice dell'alpeggio non ti siedi mai.", {
			"clues": [&"mai_sotto_il_larice", &"fede_sotto_il_larice"], "secret_id": &"larice", "sensitivity": 18.0,
			"answer_surface": "C'è l'ombra sbagliata. Mh.",
			"min_rapport_surface": -100.0, "affection_delta": -3.0,
			"answer_half": "Ci sono alberi che sono alberi, e alberi che sono altro. Quello lì lascialo stare.",
			"min_rapport_half": 70.0, "teaches_half": [&"toni_larice_altro"],
		}),
		T.topic(&"t_grappa", "Cosa bevi, lassù?", {
			"secret_id": &"grappa_ernesto",
			"answer_surface": "Acqua del torrente. E grappa. Più grappa.",
			"answer_half": "La grappa buona la fa il minatore, in cantina. Me ne porto su una damigiana al mese. Altro che Biella: a Biella l'acqua è cattiva.",
			"min_rapport_half": 20.0, "teaches_half": [&"grappa_di_ernesto_voce"],
		}),
		T.topic(&"t_posta", "Ti arriva posta, alla baita?", {
			"secret_id": &"lettere_di_toni",
			"answer_surface": "A me non scrive più nessuno. Neanche la pensione.",
			"teaches_surface": [&"toni_nessuno_scrive"],
			"answer_half": "Una volta mi scrivevano. Mia sorella, da Cuneo. La pensione, il veterinario. Poi più niente. Da tre anni. Come se fossi morto, eh Bianchina? Ma io sono qui.",
			"min_rapport_half": 25.0, "teaches_half": [&"toni_niente_da_tre_anni"],
		}),
		T.topic(&"t_bosco", "E nel bosco, di notte, gira qualcuno?", {
			"about": &"bosco",
			"answer_surface": "Animali. Vento. Altre cose. Mh.",
			"answer_half": "Il ragazzo di Ernesto. Passa sotto la baita quasi ogni notte, da solo, senza lanterna. Non so dove va e non gliel'ho mai chiesto. Chi sta zitto non sbaglia.",
			"min_rapport_half": 40.0, "teaches_half": [&"toni_vede_michele", &"michele_bosco_notte"],
		}),
	]
