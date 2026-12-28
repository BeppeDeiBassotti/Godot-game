extends RefCounted
## Le battute di Gigi per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/gigi.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere io. Se non torno, la trota è tua.", "Ohé, fammi guardare."],
		"controllo_niente": ["Niente, campione. Sarà stato il gatto. O la Rosa.", "Nessuno. Falso allarme, eh eh."],
		"controllo_a_terra": ["Campione! Mi senti? Ohé!", "Su, su! Non è ora di dormire!"],
		"riflesso_guaito": ["Ohé, cos'era? Una bestia che si lamenta!", "Madonna, chi fa male a una bestia?"],
		"controllo_guaito": ["Ehi, campione a quattro zampe. Fammi vedere.", "Chi ti ha conciato così? Dimmelo, che non è una barzelletta."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Ohé, piano! Non siamo mica al banco.", "Un passo indietro, campione."],
		"modi_addosso_amico": ["Campione, mi stai addosso come la Rosa a fine mese.", "Fammi respirare, eh eh!"],
		"modi_permesso": ["Permesso, campione!", "Largo, che porto i bicchieri!"],
		"modi_seguito": ["Mi segui, campione? Guarda che non offro.", "Cos'hai da venirmi dietro?"],
		"modi_mira_paura": ["No no no! Campione, calma! Non ho fatto niente!", "Giù, per carità! Ho moglie! Cioè, ho la Rosa!"],
		"modi_mira_sfida": ["Mettila giù, campione. Non fa ridere.", "Abbassa. Che questa non è una barzelletta."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Ohé! Le bestie no, campione. Giù le mani.", "Lasciala stare. Non fa ridere, questa."],
		"bestia_ostile": ["Basta! Vattene, che con me non si scherza su queste cose!", "Tocca ancora una bestia e la barzelletta la racconto io a te. E non ridi."],
		"bestia_fuga": ["Aiuto! Ammazza le bestie! Correte!", "Madonna! Via, via!"],
		"bestia_morta": ["L'hanno ammazzata. Non ho una battuta, per questa.", "Non c'è più. Ma che gente gira?"],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stammi lontano. Non sto scherzando.", "Indietro, campione. Stavolta niente battute."],
		"rissa_non_parlo": ["Con te ho chiuso. Neanche una barzelletta.", "No. Non ti parlo più. Lo sai perché."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Hai saputo? {quando} {cosa}. E chi è stato nessuno lo sa. Non c'è niente da ridere.", "{quando} {cosa}, campione. Io all'osteria ho chiuso le imposte."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}. Non è una barzelletta.", "{quando} {cosa}. Qui, {chi}. Ti rendi conto?"],
		"tra_allarme_risposta": ["Io stasera all'osteria chiudo presto. Prima volta in vita mia.", "Madonna. Stiamo uniti, va'. Che altro si fa?"],
		"tra_saluto_teso": ["{chi}. Ciao.", "Ohé, {chi}. Oggi niente barzellette.", "{chi}. Brutta giornata, eh.", "Ciao {chi}. Stai attento, va'."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro, campione! La butto giù!", "Largo! Una spallata e via!"],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Si paga in soldi, campione. Le barzellette non valgono, ho provato.", "Niente scambi. Rosa mi ammazza."],
		"commercio_niente_tuo": ["Ma non hai niente da vendere, campione!", "Vendere cosa? Le barzellette? Quelle le regalo io."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Ehi, campione! Sono qua fuori. Dentro non c'è niente da rubare, giuro.", "Oh! Qua! Bussi alla porta sbagliata, io sono da questa parte."],
		"porta_apro": ["Vieni, ti apro io. La Rosa mi ha lasciato la chiave. Per sbaglio.", "Andiamo, campione, apro io. Tu fai finta di essere un cliente."],
		"porta_altro_fuori": ["La Rosa è qua fuori. Se ti chiede dei soldi, io non ti conosco.", "La Rosa? Qua fuori. Io sto dentro, così non mi trova niente da fare."],
		"porta_altro_dorme": ["La Rosa dorme. Parla piano, che se si sveglia è peggio per tutti e due.", "La Rosa dorme. È l'unico momento in cui comando io."],
		"porta_altro_posto": ["La Rosa non c'è. Sarà {luogo}. Lavora sempre, lei. Io la guardo.", "Non c'è, la Rosa. Prova {luogo}. E dille che io stavo lavorando."],
		"porta_altro_via": ["La Rosa non c'è. Ci sono io, che è quasi uguale. No, scherzo.", "La Rosa è fuori. Dove, a me non lo dice. Dice che poi lo racconto."],
	}
