extends RefCounted
## Le battute di Ottavio per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/ottavio.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado. Guardo.", "Otto. Andiamo a vedere."],
		"controllo_niente": ["Niente. Gatto.", "Nessuno. Mh."],
		"controllo_a_terra": ["Ehi. Mi senti?", "Su. Sveglia. Su."],
		"riflesso_guaito": ["Otto?! ...No. Un'altra bestia.", "Mh! Qualcuno fa piangere una bestia."],
		"controllo_guaito": ["Buono. Buono. Fammi vedere.", "Chi è stato? Mh."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Largo.", "Sui piedi. I miei."],
		"modi_addosso_amico": ["Vicino. Troppo.", "Oh. Aria."],
		"modi_permesso": ["Permesso. Posta.", "Passo."],
		"modi_seguito": ["Mi segui. Perché?", "Dietro di me no. Lì sta Otto."],
		"modi_mira_paura": ["No. Giù. Piano.", "Fermo. Ginevra è sola."],
		"modi_mira_sfida": ["Giù.", "Spara. O giù. Scegli."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Giù le mani da Otto.", "Il cane no. Lascialo."],
		"bestia_ostile": ["Tocca ancora Otto e non ti porto più la posta. E peggio.", "Via! Via dal cane!"],
		"bestia_fuga": ["Otto, via! Corri da Ginevra!", "Aiuto! Ammazza le bestie!"],
		"bestia_morta": ["Otto non c'è più. Faceva il giro con me. Tutti i giorni.", "L'hanno ammazzato. Mh. Il giro lo faccio da solo, adesso."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Lontano.", "Mh. Non avvicinarti."],
		"rissa_non_parlo": ["Con te no.", "Niente. Vai."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["{quando} {cosa}. Non si sa chi. Mh.", "Hai sentito? {quando} {cosa}. Io la posta la porto di giorno, adesso."],
		"tra_allarme": ["{quando} {cosa}. Mh.", "Hai saputo? {quando} {cosa}."],
		"tra_allarme_risposta": ["Mh. Io sto con Ginevra.", "Chiudo. Chiudo tutto."],
		"tra_saluto_teso": ["{chi}.", "Mh. {chi}.", "{chi}. Brutto giorno.", "Ah. {chi}. Mh."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro. Spingo io.", "Largo. La butto giù."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Soldi. Niente scambi.", "Qui si paga. Mh."],
		"commercio_niente_tuo": ["Niente da vendere, tu.", "Mani vuote. Mh."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Qua fuori.", "Ehi. Di qua. Dentro è vuoto."],
		"porta_apro": ["Apro io. Attento alla soglia.", "Vieni. Apro io."],
	}
