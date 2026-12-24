extends RefCounted
## Le battute di Nino per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/nino.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere io! Posso?", "Guardo io! Sono velocissimo!"],
		"controllo_niente": ["Non c'è niente. Uffa.", "Niente. Era il gatto? Io dico il gatto."],
		"controllo_a_terra": ["Ehi! Dormi? Perché dormi lì?", "Sveglia! Sveglia! Mi senti?"],
		"riflesso_guaito": ["Cos'era? Un cane? Poverino!", "Mamma! C'è una bestia che piange!"],
		"controllo_guaito": ["Poverino! Chi ti ha fatto male? Dimmelo!", "Buono, buono. Ti porto da mamma, lei sa tutto."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Mi schiacci!", "Sei troppo vicino! Perché sei così vicino?"],
		"modi_addosso_amico": ["Ehi, mi stai addosso! È un gioco?", "Fammi spazio!"],
		"modi_permesso": ["Permesso! Devo correre!", "Spostati, spostati!"],
		"modi_seguito": ["Perché mi segui? Giochiamo a prenderci?", "Mi vieni dietro! Lo dico alla mamma!"],
		"modi_mira_paura": ["Mamma! Mamma!", "No! Non voglio!"],
		"modi_mira_sfida": ["Non mi fai paura! Un po' sì. Ma poco!", "Mettila giù! Lo dico all'appuntato!"],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Ehi! Non si toccano le bestie! Lo dice mamma!", "Lascialo! Lo dico a tutti!"],
		"bestia_ostile": ["Sei cattivo! Vattene! Lo dico all'appuntato!", "Non toccarlo più! Ti mordo io, se no!"],
		"bestia_fuga": ["Mamma! Aiuto! Ammazza le bestie!", "Scappa, scappa! Corri!"],
		"bestia_morta": ["È morta... Perché è morta? Perché l'hanno fatto?", "Non c'è più. Io gli davo le croste del pane."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stai lontano! Mamma!", "Non ti avvicinare! Io urlo!"],
		"rissa_non_parlo": ["Non ti parlo più. Sei cattivo.", "Mamma dice che con te non devo parlare."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Lo sai? {quando} {cosa}! E nessuno sa chi è stato! Io ho paura. Un po'.", "{quando} {cosa}! Mamma non mi fa più uscire dopo cena."],
		"tra_allarme": ["Hai saputo? {quando} {cosa}! Davvero!", "{quando} {cosa}! L'ha detto la mamma!"],
		"tra_allarme_risposta": ["Io dormo con la mamma, stanotte.", "Io non ho paura. Cioè, un po'."],
		"tra_saluto_teso": ["Ciao, {chi}...", "{chi}. Ciao.", "Ehi, {chi}. Oggi è brutto, vero?", "{chi}... hai sentito anche tu?"],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Spingo anch'io! Uno, due...", "Indietro! La butto giù io! ...No?"],
		"porta_aprite": ["Aprite! C'è qualcuno?", "Ehi! Aprite! Sono Nino!"],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Mamma dice che si paga coi soldi. Sempre. Anche le caramelle.", "Niente scambi! Soldi! Lo dice mamma."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Sono qua! Qua fuori! Mi vedi?", "Ehi! In casa non c'è nessuno, ci sono io qua fuori!"],
		"porta_apro": ["Apro io! So dov'è la chiave. Non dirlo alla mamma.", "Vieni! Apro io, sono capace. Quasi sempre."],
		"porta_altro_fuori": ["La mamma è qua fuori. Io non ho fatto niente, eh.", "La mamma? È qua fuori! Mamma! C'è uno!"],
		"porta_altro_dorme": ["La mamma dorme. Shhh. Se la svegli si arrabbia con me.", "La mamma dorme. Io no. Io non dormo mai."],
		"porta_altro_posto": ["La mamma non c'è. È {luogo}. Io sono grande, sto da solo.", "La mamma è {luogo}. Ha detto di non aprire a nessuno. Ops."],
		"porta_altro_via": ["La mamma non c'è. Torna subito, ha detto. Lo dice sempre.", "La mamma non c'è. Vuoi vedere la mia capra di legno?"],
	}
