extends RefCounted
## Gli argomenti della Pina (Giuseppina Rinaldi), del negozio. Conta a voce alta,
## diminutivi ("un etto di salamino?"), "e poi? cos'altro?"; Lei ai clienti, tu a chi
## conosce. La Pina conta e tace: dal negozio passano pacchi, assegni e scatoloni, e lei
## lo dice solo a chi la stima, a mezza bocca. Segreti: il quaderno doppio dei debiti,
## Bruno che non torna, la vincita al Superenalotto. Sa di Gigi e Nino, e non lo dice.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"p_negozio", "Come va il negozio?", {
			"about": &"negozio",
			"answer_surface": "Si vende! Pane, latte, salamino. E poi? Cos'altro? Un po' di tutto, quello che serve.",
			"answer_half": "Si vende, sì. Ma metà del paese compra a credito. Io segno tutto, eh. Tutto.",
			"min_rapport_half": 20.0, "teaches_half": [&"pina_quaderno"], "affection_delta": 1.0,
		}),
		T.topic(&"p_quaderno", "Che cosa <<segna|segni>>, sul quaderno?", {
			"parent": &"p_negozio", "requires": [&"pina_quaderno"], "secret_id": &"quaderno_debiti", "sensitivity": 8.0,
			"answer_surface": "I conti. Cosa vuole che segni, le poesie?",
			"answer_truth": "Chi mi deve dei soldi e quanto. Ernesto niente, lui paga. Don Livio le candele. E la Rosa... la Rosa mi deve più di quanto crede. Ma questo resta tra noi.",
			"min_rapport_truth": 45.0, "teaches_truth": [&"pina_debiti", &"rosa_debito_pina"],
			"lie": "Niente di che. Le ordinazioni della corriera. Farina, sale, due etti di pazienza.",
			"lie_teaches": [&"pina_dice_ordini"],
		}),
		T.topic(&"quanto_ti_devo", "Quanto <<le|ti>> devo, in tutto?", {
			"secret_id": &"quaderno_debiti", "sensitivity": 6.0,
			"answer_surface": "Vediamo, vediamo... niente, niente. Per adesso niente. Un etto di salamino?",
			"answer_half": "Allora: due, più due, più il dieci per cento, fanno quattro e quaranta. Più il dieci. Cinque. Arrotondiamo a cinque e cinquanta.",
			"min_rapport_half": 25.0, "teaches_half": [&"pina_conti_gonfi"],
			"answer_truth": "Ho due quaderni. Uno vero e uno che faccio vedere, col dieci per cento in più. Le banche lo chiamano interesse, io lo chiamo stipendio. Non lo dica alla Rosa: lei mi deve più di tutti.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"pina_due_quaderni"],
			"lie": "Sono gli interessi, li fanno tutti. Anche le banche. Soprattutto le banche.",
			"lie_teaches": [&"pina_dice_interessi"],
		}),
		T.topic(&"p_affari", "Le cose vanno bene?", {
			"secret_id": &"vincita", "sensitivity": 4.0,
			"answer_surface": "Arriviamo a fine mese per miracolo. Per miracolo! Due etti di prosciutto?",
			"answer_half": "Diciamo che non mi lamento. Non mi lamento. Ma uno che non sa cosa fare continua a fare quello che faceva. Non è vero?",
			"min_rapport_half": 40.0, "teaches_half": [&"pina_non_si_lamenta"],
			"answer_truth": "Ho vinto al Superenalotto. Quattrocentomila euro, due anni fa. La schedina è dietro il calendario. E io sono ancora qui a rincorrere i due euro di Tóni, perché cos'altro dovrei fare? Andare al mare da sola?",
			"min_rapport_truth": 80.0, "teaches_truth": [&"pina_vincita"],
			"lie": "Arriviamo a fine mese per miracolo. Lo segno anche quello, sul quaderno: miracoli, zero.",
			"lie_teaches": [&"pina_dice_fine_mese"],
		}),
		T.topic(&"quando_torna_bruno", "Quando torna <<suo|tuo>> marito?", {
			"about": &"pina", "secret_id": &"bruno_non_torna", "sensitivity": 6.0,
			"answer_surface": "La settimana prossima. È in giro con la corriera, Bruno. Sempre in giro.",
			"answer_half": "La settimana prossima. ...Lo dico da tre anni, eh? Me ne accorgo anch'io. E poi? Cos'altro le serve?",
			"min_rapport_half": 35.0, "teaches_half": [&"bruno_tre_anni"],
			"answer_truth": "Non torna. Se n'è andato tre anni fa, quando ha capito che Nino non era suo. La giacca l'ho lasciata sull'attaccapanni perché Nino la vede e chiede meno. Sto zitta io, sta zitto chi sa. Così si tira avanti.",
			"min_rapport_truth": 75.0, "teaches_truth": [&"bruno_andato"],
			"lie": "La settimana prossima! Mi ha mandato una cartolina da Cuneo. L'ho persa, ma me l'ha mandata.",
			"lie_teaches": [&"pina_dice_cartolina"],
		}),
		T.topic(&"p_nino", "E Nino, com'è?", {
			"about": &"nino",
			"answer_surface": "Una peste. Fa domande dalla mattina alla sera. Perché questo, perché quello.",
			"answer_half": "Mi chiede del papà. Io gli dico che è lontano. Lontano è una parola comoda.",
			"min_rapport_half": 30.0, "teaches_half": [&"nino_senza_padre"], "affection_delta": 1.0,
		}),
		T.topic(&"p_padre", "Chi è il padre di Nino?", {
			"about": &"nino", "requires": [&"nino_senza_padre"], "hidden_by_knowledge": [&"gigi_padre_nino"],
			"secret_id": &"padre_nino", "sensitivity": 14.0, "refusal": "Di questo non si parla. Mai.",
			"answer_surface": "Non sono affari <<suoi|tuoi>>. Ecco.",
			"answer_half": "Uno che sta zitto, e io sto zitta con lui. Uno che gli porta le caramelle e mi lascia una busta ogni mese. Basta, ho detto anche troppo.",
			"min_rapport_half": 55.0, "teaches_half": [&"gigi_caramelle_nino"],
		}),
		T.topic(&"p_paese", "Che cosa compra la gente, qui?", {
			"secret_id": &"miniera",
			"answer_surface": "Ernesto il martedì, sempre il martedì. Don Livio pane, una mela e una candela. Ogni giorno una candela.",
			"teaches_surface": [&"livio_candele"],
			"answer_half": "Don Livio mi ha fatto ordinare una bilancia di precisione, 'per le ostie'. E sacchettini per il gelo, a centinaia. Ernesto sturalavandini e alcol a casse, 'per la grappa'. Io non dico niente. Io conto.",
			"min_rapport_half": 30.0, "teaches_half": [&"livio_bilancia_pina"],
		}),
		T.topic(&"p_pacchi", "<<Ritira|Ritiri>> anche i pacchi, per il paese?", {
			"secret_id": &"cavaliere",
			"answer_surface": "Pacchi, buste, assegni. Passa tutto dal negozio. Io ritiro, segno e sto zitta.",
			"answer_half": "Il sindaco una volta ha ricevuto un diploma, per posta. Col sigillo. Da un ordine di San Qualcosa. Quarantanove euro, contrassegno. Non le ho detto niente.",
			"min_rapport_half": 30.0, "teaches_half": [&"aldo_diploma_posta"],
		}),
		T.topic(&"p_assegni", "E cos'altro arriva?", {
			"parent": &"p_pacchi", "secret_id": &"nonna_cesira",
			"answer_surface": "Le riviste. Quella delle ricette, quella dei romanzi.",
			"answer_half": "All'Ines arrivano degli assegni intestati a una certa Cesira. Io li cambio e non chiedo. Chi sono io per chiedere?",
			"min_rapport_half": 45.0, "teaches_half": [&"cesira_assegni"],
		}),
		T.topic(&"p_notte", "Le consegne arrivano anche di notte?", {
			"parent": &"p_pacchi", "secret_id": &"agnolotti",
			"answer_surface": "Di notte si dorme.",
			"answer_half": "La Rosa riceve degli scatoloni, di notte. Agnolotti, se proprio vuole saperlo. Bertoldi. Ma non gliel'ho detto io, e lei non l'ha sentito.",
			"min_rapport_half": 50.0, "teaches_half": [&"agnolotti_bertoldi_voce"],
		}),
		T.topic(&"p_romanzi", "Che romanzi <<vende|vendi>>?", {
			"secret_id": &"fiamma_dolomiti",
			"answer_surface": "Romanzi rosa. Vanno via come il pane, li compra mezza valle. Di nascosto.",
			"answer_half": "L'ultimo si chiama 'Il margaro selvaggio', di una certa Fiamma Dolomiti. Il margaro ha la barba, la capra e un brutto carattere. Non so a chi abbia pensato.",
			"min_rapport_half": 25.0, "teaches_half": [&"fiamma_margaro"],
		}),
	]
