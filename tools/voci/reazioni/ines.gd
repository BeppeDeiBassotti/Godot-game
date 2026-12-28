extends RefCounted
## Le battute di Ines per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/ines.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Aspetta, vado a vedere io.", "Madonna santa, fammi guardare."],
		"controllo_niente": ["Niente. Meno male. Sarà stato il gatto.", "Non c'è nessuno. E io che mi ero già spaventata."],
		"controllo_a_terra": ["Ehi! Mi senti? Rispondi, Madonna santa!", "Su, su! Apri gli occhi! Cos'è successo?"],
		"riflesso_guaito": ["Cos'era? La Contessa? No... un'altra bestia.", "Madonna, una bestia che piange. Michele, dove sei?"],
		"controllo_guaito": ["Buona, buona. Fammi vedere, su.", "Chi ti ha fatto male? Povera bestia."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Oh, piano! Un po' d'aria, eh.", "Mi <<sta|stai>> addosso. Un passo indietro, per piacere."],
		"modi_addosso_amico": ["Ehi, che c'è? Mi stai appiccicato come Michele da piccolo.", "Fammi respirare, dai!"],
		"modi_permesso": ["Permesso, permesso! Ho la pentola sul fuoco.", "Fammi passare, su."],
		"modi_seguito": ["Cos'<<ha|hai>> da venirmi dietro?", "Mi <<segue|segui>>? Non mi piace per niente."],
		"modi_mira_paura": ["No! Ti prego! Ho un bambino!", "Madonna santa, metti giù! Metti giù!"],
		"modi_mira_sfida": ["Metti giù quella roba. Subito.", "A me non fai paura. Giù, ho detto."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Ehi! Giù le mani dalle bestie di casa!", "<<Lasci|Lascia>> stare, che se la vede Ernesto sono guai."],
		"bestia_ostile": ["Basta! Vattene, o chiamo Ernesto!", "Ancora? <<Vada|Vai>> via, subito!"],
		"bestia_fuga": ["Aiuto! Ernesto! Ammazza le bestie!", "Michele, dentro! Scappa!"],
		"bestia_morta": ["L'hanno ammazzata. Ernesto non dice niente, ma lo vedo.", "Non c'è più. In casa c'è un silenzio, adesso."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["<<Stia|Stai>> lontano da me. E da mio figlio.", "Non avvicinarti. Ernesto è qui vicino."],
		"rissa_non_parlo": ["Non ti parlo più. Lo sa tutto il paese, cosa hai fatto.", "No. Con te no. Vattene."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["<<Ha|Hai>> saputo? {quando} {cosa}. E non si sa chi. Michele lo tengo in casa.", "{quando} {cosa}. Io la notte non chiudo occhio. Ernesto dorme con l'accetta."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}.", "{quando} {cosa}. Qui, {chi}. Con i bambini in giro."],
		"tra_allarme_risposta": ["Io Michele non lo faccio uscire. Cioè, ci provo.", "Ernesto ha sprangato tutto. Anche la finestra della stalla."],
		"tra_saluto_teso": ["{chi}.", "Ciao, {chi}. Brutto giorno.", "Ah, {chi}. Hai visto Michele?", "{chi}. Meglio stare in casa, oggi."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro! La sfondo io!", "Largo! Ho una spalla da montanara, io."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in soldi. Gli scambi li facciamo tra noi, al massimo.", "Niente baratti, mi dispiace."],
		"commercio_niente_tuo": ["Ma non <<ha|hai>> niente da vendere.", "Vendere cosa? Non vedo niente."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Sono qua fuori! Madonna santa, un attimo che arrivo.", "Ehi, di qua! In casa non c'è anima viva, sono tutti in giro."],
		"porta_apro": ["Vieni, ti apro io. Pulisciti le scarpe, però.", "Su, vieni, che apro io. Madonna santa, dove ho messo la chiave?"],
		"porta_altro_fuori": ["Ernesto è qua fuori, col suo legno. Chiamalo forte, che fa finta di non sentire.", "Mio marito è qua fuori. Se non risponde, tiragli la manica."],
		"porta_altro_dorme": ["Ernesto dorme. E quando dorme lui, Madonna santa, non lo sveglia neanche la campana.", "Mio marito dorme. Torna più tardi, che se lo sveglio brontola fino a sera."],
		"porta_altro_posto": ["Ernesto non c'è. Sarà {luogo}, a dire la sua.", "Mio marito non c'è. Prova {luogo}. E digli che la cena è alle sette."],
		"porta_altro_via": ["Ernesto non c'è. Dove sia, a me non lo dice mai.", "Mio marito non c'è. È uscito e non ha detto dove, come sempre."],
	}
