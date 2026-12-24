extends RefCounted
## Le battute di Pina per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/pina.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere. E poi? Cos'altro deve capitare?", "Aspetti, guardo io."],
		"controllo_niente": ["Niente. Sarà stato il gatto. Lo segno lo stesso.", "Nessuno. Tutto in ordine."],
		"controllo_a_terra": ["Ehi! Mi sente? Mi sente?", "Su, su! Cos'è successo?"],
		"riflesso_guaito": ["Oddio, una bestia che piange! Nino, stai dentro!", "Cos'è stato? Povera bestia!"],
		"controllo_guaito": ["Buona, buona. Fammi vedere, su.", "Chi ti ha fatto male? Con tutto quello che succede."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Oh, piano! Non siamo in coda alla cassa.", "Un passo indietro, per piacere."],
		"modi_addosso_amico": ["Che c'è? Mi sta addosso come Nino alle caramelle.", "Mi faccia respirare, su!"],
		"modi_permesso": ["Permesso! Ho il negozio aperto.", "Si sposti, che devo passare."],
		"modi_seguito": ["Mi sta seguendo? Il negozio è dall'altra parte.", "Cos'ha da venirmi dietro? Me lo segno, eh."],
		"modi_mira_paura": ["Non spari! Prenda la cassa, prenda tutto!", "Oddio, no! Ho un bambino!"],
		"modi_mira_sfida": ["Metta giù. Qui non si compra niente, così.", "Abbassi quell'arma. Subito."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Ehi! Giù le mani dall'animale!", "<<Lasci|Lascia>> stare la bestia, per carità."],
		"bestia_ostile": ["Basta! <<Vada|Vai>> via o chiamo l'appuntato!", "Ancora? Fuori di qui!"],
		"bestia_fuga": ["Aiuto! Ammazza le bestie! Nino, dentro!", "Scappate! Oddio!"],
		"bestia_morta": ["L'hanno ammazzata. E poi? Cos'altro deve succedere?", "Non c'è più. Nino piangerà tutta la notte."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["<<Stia|Stai>> lontano. C'è mio figlio.", "Non <<si avvicini|ti avvicinare>>. Ho visto."],
		"rissa_non_parlo": ["Con <<Lei|te>> non parlo più. E nel negozio non <<entra|entri>>.", "No. Fuori. Ho visto cosa <<ha|hai>> fatto."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["<<Ha|Hai>> saputo? {quando} {cosa}. E nessuno sa chi. Io il negozio lo chiudo prima.", "{quando} {cosa}. E poi? Cos'altro deve succedere? Nino non esce più."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}.", "{quando} {cosa}. E poi, {chi}? Cos'altro deve succedere?"],
		"tra_allarme_risposta": ["Io chiudo il negozio presto. E Nino a letto alle otto.", "Speriamo che l'appuntato si muova. Ma ne dubito."],
		"tra_saluto_teso": ["{chi}.", "Oh, {chi}. Che giornata.", "{chi}. Tutto bene? No, eh.", "Ciao, {chi}. Hai visto Nino?"],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro! La butto giù io!", "Largo! Con tutto quello che sollevo al negozio, questa la apro."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in soldi. Ho un negozio, non un mercato delle pulci.", "Niente scambi, mi dispiace. Le bollette non le pago in patate."],
		"commercio_niente_tuo": ["Ma non <<ha|hai>> niente da vendere.", "Vendere cosa? Il banco è pieno, le <<sue|tue>> tasche no."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Sono qua fuori! Il negozio è chiuso, ma io ci sono.", "Ehi, di qua! Un momento che arrivo."],
		"porta_apro": ["Venga, le apro io. Si pulisca le scarpe, mi raccomando.", "Mi segua, apro io. Piano, che la porta l'ho appena pulita."],
	}
