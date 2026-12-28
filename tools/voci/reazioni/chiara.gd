extends RefCounted
## Le battute di Chiara per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/chiara.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere. Tu resta qui.", "Aspetta, guardo io."],
		"controllo_niente": ["Niente. Sarà stato il gatto. Punto.", "Non c'è nessuno. Falso allarme."],
		"controllo_a_terra": ["Ehi! Mi senti? Rispondi!", "Su, apri gli occhi! Cos'è successo?"],
		"riflesso_guaito": ["Cos'è? Una bestia che piange?", "Oddio, povera bestia! Chi è stato?"],
		"controllo_guaito": ["Shh, piccola, ci sono io. Fammi vedere.", "Chi ti ha fatto male? Come nei libri brutti, quelli che non leggo in classe."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Piano! Un po' di spazio, per favore.", "Mi stai sui piedi. Indietro di un banco."],
		"modi_addosso_amico": ["Ehi, che c'è? Mi stai addosso come una virgola di troppo.", "Fammi respirare!"],
		"modi_permesso": ["Permesso!", "Scusa, devo passare. Ho i bambini che aspettano."],
		"modi_seguito": ["Mi stai seguendo?", "Cos'hai da venirmi dietro? Non mi piace."],
		"modi_mira_paura": ["No! Ti prego! Metti giù!", "Oddio. Calma. Calma. Non ho fatto niente!"],
		"modi_mira_sfida": ["Metti giù quell'arma. Adesso.", "Abbassala. Non sei il primo bullo che vedo."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Ehi! Non si toccano gli animali. Lo insegno ai bambini di sei anni.", "Lascialo stare, per favore. Non è un giocattolo."],
		"bestia_ostile": ["Basta! Vattene, o chiamo l'appuntato!", "Ancora? Vattene via, subito!"],
		"bestia_fuga": ["Aiuto! Sta ammazzando le bestie!", "Scappa! Correte tutti!"],
		"bestia_morta": ["L'hanno ammazzata. Non ci posso credere.", "Non c'è più. I bambini mi chiederanno dov'è. Cosa gli dico?"],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["Stai lontano da me.", "Non ti avvicinare. Ti ho visto."],
		"rissa_non_parlo": ["Con te non parlo più. Scusa, ma no.", "No. Non dopo quello che hai fatto."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["Hai saputo? {quando} {cosa}. E non si sa chi è stato. Domani i bambini me lo chiederanno.", "{quando} {cosa}. In un paese così piccolo. Non sembra vero."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}.", "Io non ci dormo, {chi}. {quando} {cosa}."],
		"tra_allarme_risposta": ["Io domani la scuola la chiudo presto.", "Chiudo a chiave e leggo. Così non penso."],
		"tra_saluto_teso": ["Ciao, {chi}.", "Oh, {chi}. Che giornata, eh?", "{chi}. Ciao. Scusa, ho la testa altrove.", "Ah, {chi}... meglio non stare in giro, oggi."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro! Provo a spingere!", "La apro io! Uno, due... tre!"],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Qui si paga in soldi, mi dispiace. Anche io, sai.", "Niente scambi. Lo so, sarebbe più poetico."],
		"commercio_niente_tuo": ["Ma non hai niente da vendere, mi sembra.", "Vendere cosa? Le tasche sono vuote, guarda."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Sono qua fuori! Arrivo, non scappare.", "Ehi, da questa parte! Stavo prendendo un po' d'aria."],
		"porta_apro": ["Aspetta, ti apro io. Va tirata in su, se no si incastra.", "Vieni, apro io. Attento ai libri dietro la porta."],
	}
