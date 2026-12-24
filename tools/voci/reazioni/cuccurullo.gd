extends RefCounted
## Le battute di Cuccurullo per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/cuccurullo.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a verificare. Carabinieri!", "Uè, fermi qua. Controllo io."],
		"controllo_niente": ["Negativo. Sarà stato il gatto. Annoto: gatto.", "Nessuno. Tutto regolare. Mannaggia."],
		"controllo_a_terra": ["Uè! Mi sente? Risponda!", "Su, su! Che è successo? Dichiari!"],
		"riflesso_guaito": ["Uè! Un animale ferito! Chi è stato?", "Mannaggia, chi fa male alle bestie? Annoto."],
		"controllo_guaito": ["Uè, bella, buona. Ci penso io. Carabinieri.", "Chi ti ha ridotto così? Faccio rapporto. Pure per te."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Uè, piano! Distanza di sicurezza.", "Un passo indietro. È un ordine. Gentile."],
		"modi_addosso_amico": ["Uè, che c'è? Mi sta addosso come il maresciallo.", "Mi faccia respirare!"],
		"modi_permesso": ["Permesso! Servizio!", "Largo, largo. Passa l'Arma."],
		"modi_seguito": ["Mi sta pedinando? Quello è lavoro mio.", "Uè, cos'ha da venirmi dietro? Documenti."],
		"modi_mira_paura": ["Uè, uè! Calma! Metta giù, parliamone!", "Non spari! Sono un carabiniere! Cioè, appunto: non spari!"],
		"modi_mira_sfida": ["Getti l'arma! Subito!", "Abbassi quell'arma. Glielo dico una volta sola. Forse due."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Uè! Giù le mani dall'animale! È maltrattamento!", "Lasci stare la bestia, che è reato. Articolo... ce l'ho in caserma."],
		"bestia_ostile": ["Basta! Maltrattamento di animali! Favorisca i documenti!", "Un'altra volta e la porto dentro. Con la bestia come testimone."],
		"bestia_fuga": ["Uè! Ammazza gli animali! Rinforzi! Cioè, io!", "Fermo! Cioè... aiuto! Vado a prendere il cappello!"],
		"bestia_morta": ["L'hanno ammazzata. Mannaggia. Apro un fascicolo.", "Animale deceduto. Annoto. E chi è stato lo trovo."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Uè, a distanza. Sono armato. Di pazienza, per ora.", "Stia lontano. La tengo d'occhio."],
		"rissa_non_parlo": ["Con lei parlo solo a verbale.", "No. Lei è agli atti. Arrivederci."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Ha saputo? {quando} {cosa}. Indagini in corso. Cioè, indago io.", "{quando} {cosa}. Mannaggia. Il colpevole è ignoto. Per ora."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}. Sto indagando.", "{quando} {cosa}. Mannaggia, {chi}, pure qua."],
		"tra_allarme_risposta": ["Tranquillo, ci penso io. Cioè, ci provo.", "Faccio il giro stanotte. Due giri. Col cappello."],
		"tra_saluto_teso": ["{chi}. Tutto regolare? Speriamo.", "Uè, {chi}. Giornata pesante.", "{chi}. Stai in casa, è un consiglio dell'Arma.", "{chi}. Mannaggia, che aria."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"legge_sbarre": ["Uè! Le sbarre non si toccano! Sono del Ministero!", "La sento, sa? Smetta con quella finestra, che la metto a verbale!"],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in euro, come da legge. Niente scambi.", "Il baratto non è contemplato. Soldi, prego."],
		"commercio_niente_tuo": ["Uè, e che vende? Non ha niente. Annoto: niente.", "Non ha merce. Pratica chiusa."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Carabinieri! Sono qua fuori. Non si muova, arrivo.", "Alt! Sono dietro di lei. Cioè, di lato. Qua fuori."],
		"porta_apro": ["Prego, apro io. Dopo di lei, che così la tengo d'occhio.", "Mi segua. Apro io, che la serratura è di servizio."],
	}
