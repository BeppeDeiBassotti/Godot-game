extends RefCounted
## Le battute di Ernesto per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/ernesto.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere, neh.", "Fermi. Guardo io."],
		"controllo_niente": ["Niente. Sarà stata la Contessa.", "Mh. Nessuno. Boja."],
		"controllo_a_terra": ["Oh! Mi senti? Su, neh!", "Boja, sveglia! Apri gli occhi!"],
		"riflesso_guaito": ["La Contessa? No. Mh. Qualche bestia.", "Boja, chi fa piangere una bestia?"],
		"controllo_guaito": ["Buona, buona. Fammi vedere la zampa, neh.", "Chi ti ha conciata così? Dimmelo, che vado io."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Largo, boja. Mi <<sta|stai>> sui piedi.", "Un passo indietro, neh."],
		"modi_addosso_amico": ["Oh, <<si scosti|scostati>> un po'. Non sono mica la stufa.", "Mi <<sta|stai>> addosso come un cane, neh."],
		"modi_permesso": ["Largo.", "Permesso, neh. Ho da fare."],
		"modi_seguito": ["Cos'<<ha|hai>> da venirmi dietro?", "Mi <<segue|segui>>? Boja. <<Cambi|Cambia>> strada."],
		"modi_mira_paura": ["Oh! Giù quell'arnese! C'è il bambino in casa!", "Piano, neh. Piano. Non fare fesserie."],
		"modi_mira_sfida": ["<<Abbassi|Abbassa>> quell'arma. Ne ho viste di più grosse.", "<<Spari|Spara>>, se <<ha|hai>> il fegato. Sennò giù, boja."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Oh! La Contessa non si tocca. È più furba di <<Lei|te>>.", "Giù le mani dal maiale, neh. Morde, e io peggio."],
		"bestia_ostile": ["<<Tocchi|Tocca>> ancora la mia bestia e l'accetta la <<vede|vedi>> da vicino.", "Basta! Via di qui, prima che perda la pazienza. Boja!"],
		"bestia_fuga": ["Ines! Prendi la Contessa e dentro! Questo è matto!", "Ammazza le bestie, quello! Via, via!"],
		"bestia_morta": ["La Contessa non c'è più. Trovava i tartufi meglio di un cristiano.", "L'hanno ammazzata. Una bestia che non aveva fatto niente a nessuno. Boja."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stammi lontano. Ho le mani dure, io.", "Un passo e vedi. Mh."],
		"rissa_non_parlo": ["Con te ho chiuso. Sparisci.", "Niente parole. Ho visto cosa sai fare con le mani."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["<<Ha|Hai>> sentito? {quando} {cosa}. E chi è stato nessuno lo dice. Io l'accetta la tengo vicina.", "Brutta storia, neh. {quando} {cosa}. Ne ho visti di guai sotto terra, ma lì almeno sapevi cosa ti cadeva addosso."],
		"tra_allarme": ["{quando} {cosa}. Qui. Boja, qui da noi.", "Hai saputo? {quando} {cosa}. Io stanotte non dormo."],
		"tra_allarme_risposta": ["Io la porta la sprango. E l'accetta sta di fianco al letto.", "Mh. Prima o poi si viene a sapere chi è stato. Sempre."],
		"tra_saluto_teso": ["{chi}.", "Mh. {chi}. Giornata storta, neh.", "Ah, {chi}. Meglio stare in casa, oggi.", "{chi}. Poche parole. Non è aria."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in soldi, neh. Il baratto lo facevano i miei nonni.", "Niente scambi. Soldi, o la porta."],
		"commercio_niente_tuo": ["E cosa <<vuole|vuoi>> vendere? Le tasche vuote?", "<<Non ha|Non hai>> niente in mano. Torna quando hai roba."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Oh! Sono qua fuori, neh. Non <<mi sfondi|sfondarmi>> la porta.", "Ehi! Qua fuori! In casa non c'è nessuno che <<le|ti>> apre."],
		"porta_apro": ["<<Venga|Vieni>>, che apro io. E le scarpe pulite, neh.", "Andiamo. Apro io, che quella porta la so prendere solo io."],
	}
