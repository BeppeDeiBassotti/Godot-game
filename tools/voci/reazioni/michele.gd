extends RefCounted
## Le battute di Michele per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/michele.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere.", "...Guardo io."],
		"controllo_niente": ["Niente. Era il vento.", "Non c'è. È andato via."],
		"controllo_a_terra": ["...Mi senti?", "Sveglia. Per favore."],
		"riflesso_guaito": ["...Una bestia piange.", "Chi le fa male?"],
		"controllo_guaito": ["Shh. Buona. Ci sono io.", "...Ti hanno fatto male. Lo so."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["...Sei troppo vicino.", "Spostati."],
		"modi_addosso_amico": ["Sei vicino. Tanto.", "...Un po' più in là."],
		"modi_permesso": ["Devo passare.", "...Permesso."],
		"modi_seguito": ["Perché mi segui?", "Non venirmi dietro. Nel bosco no."],
		"modi_mira_paura": ["...No.", "Non farlo. Mamma!"],
		"modi_mira_sfida": ["Non mi fai paura.", "Mettilo giù. Il bosco ti guarda."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Non toccarla.", "...Lasciala stare."],
		"bestia_ostile": ["Vattene. Il bosco ti vede.", "Non toccarla più. Mai."],
		"bestia_fuga": ["...Scappa! Corri!", "Mamma! Ammazza le bestie!"],
		"bestia_morta": ["...Non c'è più.", "L'hanno ammazzata. Nel bosco lo sanno già."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["...Stai lontano.", "Non venire."],
		"rissa_non_parlo": ["...", "Con te no."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["{quando} {cosa}. Nessuno sa chi.", "...{quando} {cosa}. Io lo so dove si nasconde la gente."],
		"tra_allarme": ["{quando} {cosa}.", "...Hai sentito? {quando} {cosa}."],
		"tra_allarme_risposta": ["...Lo so.", "Stanotte non esco. Forse."],
		"tra_saluto_teso": ["...{chi}.", "{chi}.", "Mh.", "...Ciao, {chi}."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["...Indietro.", "La apro io. Spingo."],
		"porta_aprite": ["...Aprite.", "C'è qualcuno? Aprite."],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Si paga coi soldi.", "...No. Soldi."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Qua.", "Sono fuori."],
		"porta_apro": ["Apro io.", "Vieni."],
		"porta_altro_fuori": ["Il papà è fuori.", "Papà è là fuori."],
		"porta_altro_dorme": ["Il papà dorme.", "Dorme."],
		"porta_altro_posto": ["Il papà non c'è. È {luogo}.", "Papà è {luogo}."],
		"porta_altro_via": ["Non c'è.", "Papà non c'è."],
	}
