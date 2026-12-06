extends RefCounted
## Gli argomenti di Bill, che dorme sotto la tettoia della fermata. Frasi spezzate, parole
## ripetute due volte, "eh eh", chiama tutti "capo"; dà del tu. Non è cattivo: è storto.
## Segreti: è Guglielmo Ferraris, il figlio del sindaco; la lattina per la figlia a Torino;
## è lui che mangia la toma che Tóni lascia per il Lungo. Vende la canapa di Tóni.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"b_strada", "Come sei finito a dormire qui?", {
			"about": &"riparo_bill",
			"answer_surface": "Qui si sta bene, capo. La lamiera tiene. Quasi. Quando piove suona, è come avere la radio.",
			"answer_half": "Una casa ce l'avevo, capo. Qui. Cioè, non qui. Qui vicino. Vicino vicino. Poi la porta si è chiusa, e io ero dalla parte sbagliata. Succede, succede.",
			"min_rapport_half": 20.0, "teaches_half": [&"bill_casa_persa"], "affection_delta": 2.0,
		}),
		T.topic(&"papa_da_ubriaco", "Hai una famiglia, Bill?", {
			"secret_id": &"figlio_del_sindaco", "sensitivity": 5.0,
			"answer_surface": "Famiglia? Io? Eh eh. La corriera, capo. La corriera è la mia famiglia.",
			"answer_half": "Un papà ce l'ho. Ce l'ho, capo. Porta una fascia. Una fascia! Eh eh. Non dirlo a nessuno, che lui fa finta. Fa finta, fa finta.",
			"min_rapport_half": 30.0, "teaches_half": [&"bill_chiama_papa"],
			"answer_truth": "Guglielmo Ferraris. È il mio nome, capo. Il sindaco è mio padre. Mi ha cacciato che ero un ragazzo, e io sono tornato a dormirgli sotto il naso. Ogni mattina mi vede. Ogni mattina fa finta. Io sto qui finché non si vergogna.",
			"min_rapport_truth": 75.0, "teaches_truth": [&"bill_figlio_sindaco"],
			"lie": "Sono di passaggio, capo. Di passaggio. Da vent'anni, eh eh.",
			"lie_teaches": [&"bill_dice_passaggio"],
		}),
		T.topic(&"b_corriera", "Chi aspetti alla fermata?", {
			"about": &"fermata",
			"answer_surface": "Nessuno, capo. Guardo la corriera. È bella, la corriera. Azzurra.",
			"answer_half": "Tutti i giorni, tranne la domenica, scende uno. Non scende proprio: apre il finestrino. Mi porta le caramelle. Tu non l'hai visto, capo, e io neanche.",
			"min_rapport_half": 15.0, "teaches_half": [&"bill_corriera"],
		}),
		T.topic(&"b_roba", "Cos'è che vendi?", {
			"secret_id": &"canapaia",
			"answer_surface": "Caramelle, capo. Caramelle per grandi. Ce n'è che fanno correre, ce n'è che fanno ridere. Il prezzo dipende da come mi sveglio. Chiedimi cosa ho, se ti interessa.",
			"teaches_surface": [&"bill_vende"],
			"answer_half": "La roba buona viene dall'alto, capo. Dalla montagna. Uno con la capra me la dà, io la vendo, lui ha il sale. Economia, capo. Economia circolare. Eh eh.",
			"min_rapport_half": 40.0, "teaches_half": [&"canapa_da_toni"],
		}),
		T.topic(&"b_chi_ti_vende", "E quella che ti fa star male, chi te la dà?", {
			"requires": [&"bill_vende"], "secret_id": &"roba_a_bill", "sensitivity": 14.0,
			"answer_surface": "Quale, capo? Io sto benissimo. Benissimo. Guarda come tremo bene.",
			"answer_half": "Uno di qui, capo. Uno di qui. La domenica mattina, quando suonano. Ha le mani che puzzano. Di più non dico, che poi non me la dà più.",
			"min_rapport_half": 35.0, "teaches_half": [&"bill_compra_in_paese"],
			"answer_truth": "Il vecchio con la barba, capo. Ernesto. Mi fa: 'Tu non mi hai mai visto, neh.' E io non l'ho mai visto. Eh eh. Ma è roba buona, capo. Troppo buona per uno che fa l'orto.",
			"min_rapport_truth": 65.0, "teaches_truth": [&"bill_compra_da_ernesto"],
		}),
		T.topic(&"b_multe", "È vero che l'appuntato ti fa le multe?", {
			"about": &"caserma",
			"answer_surface": "Venti euro perché piscio, capo. Venti! E dove devo andare, che un gabinetto non ce l'ho? Io non pago. Non ho di che. Allora mi porta in cella, due ore, al caldo. Chi ci guadagna, secondo te?",
			"teaches_surface": [&"bill_multe"], "affection_delta": 1.0,
		}),
		T.topic(&"b_lattina", "Cosa ci fai con gli spiccioli?", {
			"secret_id": &"lattina", "sensitivity": 6.0,
			"answer_surface": "Li spendo, capo. Cosa vuoi che ci faccia? Li spendo.",
			"answer_half": "Non tutti. Qualcuno lo metto via. In un posto. Non ti dico dove, capo, che poi lo sai.",
			"min_rapport_half": 30.0, "teaches_half": [&"bill_mette_via"],
			"answer_truth": "Ho una lattina, nascosta qui alla fermata. Una moneta al giorno, anche quando non mangio. È per mia figlia, capo. Sei anni. A Torino, in affido. Le mando un disegno ogni settimana, il prete imbusta. Non chiedermi altro.",
			"min_rapport_truth": 60.0, "teaches_truth": [&"bill_lattina", &"bill_figlia"],
			"lie": "Spiccioli? Quali spiccioli? Non mi dà niente nessuno, capo. Guarda le tasche.",
			"lie_teaches": [&"bill_dice_niente_spiccioli"],
		}),
		T.topic(&"sai_di_formaggio", "Sai di formaggio, Bill.", {
			"secret_id": &"toma_di_bill", "sensitivity": 3.0,
			"answer_surface": "È il sapone, capo. Sapone al formaggio. Nuovo. Nuovo.",
			"answer_half": "Il formaggio arriva da solo, capo. Di notte. Su un sasso. Uno lo trova e se lo mangia, mica lo butta. Lo spreco è peccato, lo dice il prete.",
			"min_rapport_half": 20.0, "teaches_half": [&"bill_mangia_toma"],
			"answer_truth": "La toma del margaro. Ogni sera la lascia sul sasso per il Lungo. Io passo prima del Lungo. Il Lungo, capo, non l'ho mai visto. Ma se esiste, ha fame. Eh eh.",
			"min_rapport_truth": 50.0, "teaches_truth": [&"bill_mangia_toma_lungo"],
			"lie": "Io? Formaggio? Mai, capo. Sono intollerante. Intollerante.",
			"lie_teaches": [&"bill_dice_intollerante"],
		}),
	]
