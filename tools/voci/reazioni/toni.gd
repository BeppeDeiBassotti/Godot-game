extends RefCounted
## Le battute di Tóni per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/toni.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere. Bianchina, sta' qui.", "Mh. Guardo io."],
		"controllo_niente": ["Niente. Sarà stata una faina.", "Nessuno. Mh."],
		"controllo_a_terra": ["Oh! Mi senti? Su!", "Sveglia! In piedi, che per terra ci stanno i sassi!"],
		"riflesso_guaito": ["Bianchina?! No... Qualche altra bestia.", "Mh! Una bestia che piange. Brutto segno."],
		"controllo_guaito": ["Ehi, piccola. Buona. Fammi guardare.", "Chi ti ha fatto male? Mh. Lo trovo, io."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Largo. Mi stai sui piedi.", "Indietro. Neanche le vacche stanno così strette."],
		"modi_addosso_amico": ["Oh. Mi stai addosso come Bianchina.", "Aria, neh."],
		"modi_permesso": ["Permesso.", "Largo, che passo."],
		"modi_seguito": ["Cos'hai da venirmi dietro?", "Mi segui? Lassù non ti porto."],
		"modi_mira_paura": ["Oh! Giù! Piano con quella roba!", "Fermo. Non ho niente. Solo formaggio."],
		"modi_mira_sfida": ["Abbassa. Ho visto lupi più brutti di te.", "Spara, se hai il fegato. Sennò giù."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Oh! Bianchina non si tocca. Giù le mani.", "Lascia stare la capra. Lei non ti ha fatto niente."],
		"bestia_ostile": ["Tocca ancora Bianchina e ti butto giù dal pascolo.", "Via! Le mie bestie le difendo come i figli. Più dei figli."],
		"bestia_fuga": ["Bianchina, corri! Su, al pascolo! Questo ammazza!", "Aiuto! Mi vuole morte le bestie!"],
		"bestia_morta": ["Bianchina non c'è più. Mh. Il pascolo è vuoto, adesso.", "L'hanno ammazzata. Una capra. Che male faceva una capra?"],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stai lontano. Mh.", "Non avvicinarti. Bianchina, qui."],
		"rissa_non_parlo": ["Con te non parlo. Via.", "Ho visto cosa fai. Le bestie si comportano meglio."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["{quando} {cosa}. Mh. Nessuno sa chi. Io le bestie le chiudo dentro.", "Hai sentito? {quando} {cosa}. Al pascolo non ci si sente più tranquilli."],
		"tra_allarme": ["{quando} {cosa}. Mh. Qui.", "Hai saputo? {quando} {cosa}. Le bestie erano agitate da stamattina."],
		"tra_allarme_risposta": ["Io dormo con le capre. Si sente tutto, lì.", "Mh. Chiudo la stalla a chiave. Non l'ho mai fatto."],
		"tra_saluto_teso": ["{chi}. Mh.", "{chi}.", "Eh. {chi}. Brutta aria.", "{chi}. Bianchina, sta' vicina."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui i soldi. Il formaggio lo baratto io, non tu.", "Niente scambi. Soldi, o niente."],
		"commercio_niente_tuo": ["E cosa vendi? Aria?", "Hai le mani vuote. Mh. Torna con qualcosa."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Qua fuori. Dove vuoi che sia, uno che ha le bestie.", "Oh! Di qua. In casa ci sta solo il formaggio."],
		"porta_apro": ["Vieni, apro io. Attento alla trave, che è bassa.", "Andiamo. Apro io. Pulisciti i piedi, o no, tanto è pietra."],
	}
