extends RefCounted
## Le battute di Rosa per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/rosa.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere, vado a vedere.", "Aspetta, tesoro, guardo io."],
		"controllo_niente": ["Niente, niente. Sarà stato il gatto.", "Non c'è nessuno, tesoro. Tutto a posto, tutto a posto."],
		"controllo_a_terra": ["Tesoro! Mi senti? Mi senti?", "Su, su, tesoro! Cos'è successo?"],
		"riflesso_guaito": ["Gesù, una bestia che piange! Chi è stato?", "Oddio, tesoro, hai sentito? Povera bestia!"],
		"controllo_guaito": ["Su, tesoro, buona. Fammi vedere.", "Chi ti ha fatto male? Dimmelo, che lo racconto a tutti!"],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Piano, tesoro, piano! Un po' d'aria.", "Mi stai sui piedi, tesoro. Sui piedi."],
		"modi_addosso_amico": ["Tesoro, che c'è? Mi stai addosso come un conto da pagare.", "Fammi respirare, tesoro!"],
		"modi_permesso": ["Permesso, permesso, tesoro!", "Fammi passare, che ho il sugo sul fuoco."],
		"modi_seguito": ["Tesoro, cos'hai da venirmi dietro?", "Mi segui? Se vuoi da bere, l'osteria è là."],
		"modi_mira_paura": ["No, tesoro, no! Ti do l'incasso, tutto l'incasso!", "Oddio, metti giù! Metti giù!"],
		"modi_mira_sfida": ["Metti giù, tesoro. In tanti anni di osteria ne ho visti di peggio.", "Abbassa quella cosa. Subito, subito."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Ehi, tesoro! Giù le mani dalla bestia!", "Lasciala stare, che lo dico in tutto il paese!"],
		"bestia_ostile": ["Basta! Fuori di qui! E lo sapranno tutti, eh!", "Ancora? Vattene, prima che ti tiro la padella!"],
		"bestia_fuga": ["Aiuto! Ammazza le bestie! Gigi! Gigi!", "Gesù! Scappate tutti!"],
		"bestia_morta": ["L'hanno ammazzata, tesoro. Lo dico a tutti. A tutti!", "Non c'è più. E chi è stato lo vengo a sapere. Io vengo sempre a sapere."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stammi lontano, tesoro. Non scherzo.", "Indietro! Ho la padella e la so usare."],
		"rissa_non_parlo": ["Con te non parlo più. E lo dico a tutti, perché.", "No. Tu all'osteria non ci entri più."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Hai saputo, tesoro? {quando} {cosa}. E chi è stato non si sa! Ma io lo scopro.", "{quando} {cosa}! Nessuno sa niente. Strano, perché io so sempre tutto."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}! Qui da noi!", "{quando} {cosa}, {chi}! Io non ci dormo. Raccontami tutto."],
		"tra_allarme_risposta": ["Io chiudo l'osteria presto. E le chiacchiere le faccio dalla finestra.", "Gesù. Ma tu sai chi è stato? Dimmelo. Non lo dico a nessuno."],
		"tra_saluto_teso": ["{chi}.", "Oh, {chi}. Che giornata, tesoro.", "{chi}... hai sentito anche tu?", "Ciao {chi}. Oggi niente chiacchiere. Cioè, poche."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro! La butto giù io, tesoro!", "Largo! Ho sfondato botti più dure!"],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in soldi, tesoro. Il baratto lo faccio solo con le chiacchiere.", "Niente scambi! Le patate non mi pagano il vino."],
		"commercio_niente_tuo": ["Ma non hai niente da vendere, tesoro!", "Vendere cosa? Tu hai le tasche vuote e io gli occhi buoni."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Tesoro, sono qua fuori! Non buttarmi giù la porta.", "Ehi! Di qua! Per i clienti sono sempre in casa. Cioè, fuori."],
		"porta_apro": ["Vieni, tesoro, ti apro io.", "Andiamo, tesoro, apro io. Entra, che fuori si gela."],
	}
