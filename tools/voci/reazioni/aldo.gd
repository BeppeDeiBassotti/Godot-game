extends RefCounted
## Le battute di Aldo per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/aldo.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a verificare di persona. In qualità di sindaco.", "Un momento. Sopralluogo."],
		"controllo_niente": ["Nulla da segnalare. Sarà stato il gatto, che non è censito.", "Nessuno. Si archivia."],
		"controllo_a_terra": ["Cittadino! Mi sente? Risponda al Suo sindaco!", "Su, su! Cos'è accaduto?"],
		"riflesso_guaito": ["Una bestia ferita nel mio comune? Chi è il responsabile?", "Cos'è questo lamento? Primo: calma. Secondo: chi è stato?"],
		"controllo_guaito": ["Su, su, bestiola. Il comune provvede. Cioè, io provvedo.", "Chi ti ha ridotto così? Si farà un'ordinanza."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Piano! Mantenga le distanze dall'autorità.", "Un passo indietro, prego."],
		"modi_addosso_amico": ["Caro, mi sta addosso come un'opposizione.", "Mi lasci respirare, suvvia."],
		"modi_permesso": ["Permesso! Passa il sindaco.", "Largo, per cortesia. Affari del comune."],
		"modi_seguito": ["Mi sta seguendo? Per le udienze c'è l'orario.", "Cos'ha da venirmi dietro? Si qualifichi."],
		"modi_mira_paura": ["Non spari! Sono un pubblico ufficiale! Trattiamo!", "Per carità! Metta giù! Le do la fascia!"],
		"modi_mira_sfida": ["Abbassi quell'arma. È un ordine del sindaco.", "Metta giù. Primo: è illegale. Secondo: mi sto agitando."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Giù le mani dall'animale! C'è un regolamento comunale. Lo scriverò.", "Primo: non si toccano le bestie altrui. Secondo: si allontani."],
		"bestia_ostile": ["Basta! Le bestie di questo comune sono sotto la mia tutela! Sparisca!", "Un'altra volta e la denuncio. In carta bollata."],
		"bestia_fuga": ["Aiuto! Al riparo! Ammazza gli animali! E poi il sindaco!", "Fuggite! Questo è fuori da ogni regolamento!"],
		"bestia_morta": ["Un animale morto nel mio comune. Ci vorrà un minuto di silenzio. Breve.", "L'hanno ammazzata. Primo: vergogna. Secondo: verbale."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Si tenga a distanza. Le ricordo che sono un pubblico ufficiale.", "Stia lontano. Ho la fascia, io."],
		"rissa_non_parlo": ["Con Lei il dialogo istituzionale è sospeso.", "Non le parlo più. È agli atti."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Ha saputo? {quando} {cosa}. E il colpevole è ignoto. Ho convocato una riunione. Con me.", "{quando} {cosa}. Nel mio comune! Ho chiesto un rapporto. Non è arrivato."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}. Nel mio comune!", "Primo: {quando} {cosa}. Secondo: nessuno mi ha avvisato."],
		"tra_allarme_risposta": ["Faremo un'ordinanza. Coprifuoco. Dopo cena.", "Ho già scritto all'appuntato. Due volte."],
		"tra_saluto_teso": ["{chi}. Giornata difficile per l'amministrazione.", "Ah, {chi}. Niente cerimonie, oggi.", "{chi}. Stai in casa, è un consiglio. Ufficioso.", "{chi}. Mh. Buongiorno, se si può dire."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in moneta corrente, come da normativa.", "Il baratto non è previsto dal regolamento. Soldi, prego."],
		"commercio_niente_tuo": ["Lei non ha merce da dichiarare. Pratica respinta.", "Vendere cosa? Primo: serve la merce. Secondo: torni con la merce."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Sono qua fuori! Oggi lo sportello è all'aperto.", "Ehi! Da questa parte. Il sindaco riceve anche in cortile."],
		"porta_apro": ["Prego, apro io. La chiave è regolarmente protocollata.", "Mi segua, apro io. Dall'ingresso principale, come da regolamento."],
	}
