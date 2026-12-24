extends RefCounted
## Le battute di Giulia per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/giulia.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Ok, vado a vedere.", "Aspetta, tipo, guardo io."],
		"controllo_niente": ["Niente. Ok. Paranoia mia.", "Non c'è nessuno. Sarà stato il gatto, boh."],
		"controllo_a_terra": ["Ehi! Mi senti? Cioè, rispondi!", "Oddio, sveglia! Cos'è successo?"],
		"riflesso_guaito": ["Cos'era? Cioè, una bestia che piange?", "Oddio, no. Qualcuno sta facendo male a un animale?"],
		"controllo_guaito": ["Ehi, piccolo. Cioè, buono. Fammi vedere.", "Chi ti ha fatto male? Giuro che lo posto. Appena c'è segnale."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Oh, spazio vitale, grazie.", "Mi stai tipo sui piedi."],
		"modi_addosso_amico": ["Ehi, che c'è? Mi stai addosso tipo metro all'ora di punta.", "Fammi respirare, dai."],
		"modi_permesso": ["Permesso!", "Scusa, devo passare. Tipo adesso."],
		"modi_seguito": ["Scusa, mi stai seguendo?", "Ok, questa cosa che mi vieni dietro è inquietante."],
		"modi_mira_paura": ["No no no! Ti prego! Metti giù!", "Oddio. Ok. Calma. Non ho fatto niente!"],
		"modi_mira_sfida": ["Sul serio? Mettila giù.", "Abbassala. Non fai paura a nessuno, cioè."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Ehi! Lascialo stare! Cioè, seriamente.", "Non si toccano gli animali. Ma dove vivi?"],
		"bestia_ostile": ["Basta! Vattene! Ti denuncio! Online, almeno!", "Sul serio? Ancora? Vattene via!"],
		"bestia_fuga": ["Aiuto! Sta ammazzando gli animali! Aiuto!", "Oddio, scappa! Scappiamo!"],
		"bestia_morta": ["L'hanno ammazzata. Cioè... davvero? Qui?", "Non c'è più. Ero venuta qui per la natura. Bella natura."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stai lontano, ok? Seriamente.", "Non avvicinarti. Ti ho visto."],
		"rissa_non_parlo": ["Con te non parlo più. Fine.", "No. Cioè, proprio no. Vattene."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Hai saputo? {quando} {cosa}. E nessuno sa chi. Io pensavo che in montagna fosse tranquillo.", "{quando} {cosa}. Cioè. In un posto senza segnale. Nessuno ha chiamato nessuno."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}. Cioè, sul serio.", "{quando} {cosa}, {chi}. Io voglio tornare in città."],
		"tra_allarme_risposta": ["Io chiudo a chiave e dormo con la luce accesa. Cioè, se c'è la luce.", "Ma qui nessuno chiama la polizia? Ah, c'è l'appuntato. Ah."],
		"tra_saluto_teso": ["Ciao {chi}.", "Ehi, {chi}. Che giornata, eh.", "{chi}... hai sentito anche tu?", "Ciao, {chi}. Cioè, ciao. Scusa, sono un po' scossa."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro! Provo a spingere! Cioè, ci provo!", "La butto giù! Ho fatto kickboxing. Un mese."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Si paga in soldi. Anche io pensavo che qui si barattasse. No.", "Niente scambi, sorry. Cioè, scusa."],
		"commercio_niente_tuo": ["Ma non hai niente da vendere, dai.", "Vendere cosa? Cioè, a parte l'aria buona."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Ehi! Sono qua fuori! Se sei il corriere, non te ne andare!", "Qua fuori! Arrivo, un secondo."],
		"porta_apro": ["Vieni, ti apro io. Ignora i fogli. Anche quelli sul pavimento.", "Dai, vieni, apro io. Se si incastra, è normale."],
	}
