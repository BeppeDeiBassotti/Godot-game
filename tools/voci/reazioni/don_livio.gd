extends RefCounted
## Le battute di Don Livio per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/don_livio.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere. Cioè, col Suo aiuto, Signore.", "Un momento, figliolo, guardo io."],
		"controllo_niente": ["Niente. Deo gratias.", "Nessuno. Sarà stato il gatto. O un'anima, ehm."],
		"controllo_a_terra": ["Figliolo! Mi sente? Risponda!", "Su, su, in nome di Dio! Cos'è successo?"],
		"riflesso_guaito": ["Una creatura che soffre! Signore, chi è stato?", "Oh! Cos'è questo lamento? San Francesco, aiutami."],
		"controllo_guaito": ["Su, su, creatura di Dio. Fammi vedere. Piano.", "Chi ti ha fatto questo? Il Signore vede. E anche io, ecco."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Piano, figliolo. Un po' d'aria.", "Un passo indietro, per carità cristiana."],
		"modi_addosso_amico": ["Figliolo, mi sta addosso come un chierichetto.", "Mi lasci respirare, ehm."],
		"modi_permesso": ["Permesso, figliolo.", "Con permesso. Ho la messa. Cioè, quasi."],
		"modi_seguito": ["Mi sta seguendo, figliolo? Se è per confessarsi, in chiesa.", "Cos'ha da venirmi dietro? Ehm."],
		"modi_mira_paura": ["Non spari, figliolo! Per l'amor di Dio!", "Signore, pietà! Metta giù!"],
		"modi_mira_sfida": ["Abbassi quell'arma, figliolo. Lui La vede.", "Metta giù. Non in terra consacrata. Cioè, da nessuna parte."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Figliolo! Le creature di Dio non si toccano così!", "Lasci stare la bestia, la prego. San Francesco si rivolta."],
		"bestia_ostile": ["Basta! Vergogna! Vada via, e si confessi!", "Ancora? Le giuro che stavolta ne parlo dal pulpito."],
		"bestia_fuga": ["Aiuto! Signore, pietà! Ammazza le bestie!", "Scappiamo! Cioè... scappo io, voi pregate!"],
		"bestia_morta": ["L'hanno ammazzata. Requiem... ehm, per le bestie non c'è la formula. Ma la dico lo stesso.", "Non c'è più. Una creatura innocente. Il Signore se l'è presa. Cioè, no. Gliel'hanno mandata."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stia lontano, figliolo. Per favore. Il Signore perdona, io ci sto lavorando.", "Non si avvicini. Pace a lei. Da lì."],
		"rissa_non_parlo": ["Con lei non parlo. Pregherò per lei, questo sì. Da lontano.", "No, figliolo. Ho visto. Venga in confessionale, se vuole. Non qui."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Ha saputo? {quando} {cosa}. E nessuno sa chi. Ho acceso un cero. Due.", "{quando} {cosa}. Signore, pietà. In questo paese! Domenica ne parlo. Forse."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}. Signore, pietà.", "{quando} {cosa}, {chi}. Ho acceso un cero. Ma non basta."],
		"tra_allarme_risposta": ["Pregheremo. E chiuderò la sacrestia. Tutte e due le cose.", "Il Signore ci protegge. La porta chiusa aiuta."],
		"tra_saluto_teso": ["{chi}. Pace a te. Se si trova.", "Ah, {chi}. Che giorno triste.", "{chi}. Ehm. Sia lodato... sì. Sia lodato.", "{chi}. Preghiamo, oggi. Preghiamo tanto."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro! Signore, perdonami, la butto giù!", "Fatevi da parte! Questa porta la apro col Vangelo e con la spalla!"],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in soldi, figliolo. Anche la chiesa, purtroppo.", "Niente scambi, mi dispiace. Non sono io a deciderlo. Cioè, sì. Ma a malincuore."],
		"commercio_niente_tuo": ["Ma lei non ha niente da vendere, figliolo. Beati i poveri, comunque.", "Vendere cosa? Le mani sono vuote. Come la cassetta delle offerte."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Figliolo! Sono qua fuori. Il Signore è dappertutto, io no.", "Ehm, da questa parte! Sono qua fuori, non in casa."],
		"porta_apro": ["Venga, figliolo, le apro io. La chiave ce l'ho. Da qualche parte.", "Andiamo, figliolo, apro io. Ehm, spinga lei, che la porta è pesante."],
	}
