extends RefCounted
## Le battute di Ettore per le reazioni: controlli, modi, bestie, risse, allarme, porte e banco.
## Si aggiungono a tools/voci/ettore.gd (tools/build_voices.gd). File a parte perché gli altri
## file della voce li toccano anche altri lavori.


static func lines() -> Dictionary:
	return {
		# chi va a vedere cosa è successo (Investigate) e il lamento di una bestia (Reflex)
		"controllo_vado": ["Vado a vedere. Con cautela.", "Un momento. Controllo io, a debita distanza."],
		"controllo_niente": ["Niente. Sarà stato il gatto. Il mio cuore, però.", "Nessuno. Meno male. Pressione in discesa."],
		"controllo_a_terra": ["Mi sente? Mi sente? Non si muova!", "Su, apra gli occhi! Respira? Respira."],
		"riflesso_guaito": ["Un animale ferito! Spero niente di contagioso.", "Cos'è questo lamento? Santo cielo, una bestia!"],
		"controllo_guaito": ["Fammi vedere. Non sono veterinario, ma la ferita è ferita.", "Buono, buono. Chi ti ha conciato così? Sterilizziamo, dopo."],

		# come prende chi gli sta addosso, in mezzo, dietro o lo tiene sotto mira (Manners)
		"modi_addosso": ["Piano! Le distanze, è una questione d'igiene.", "Un passo indietro, prego. I germi."],
		"modi_addosso_amico": ["Caro, mi sta addosso come un'influenza.", "Mi lasci respirare. Lo dico da medico."],
		"modi_permesso": ["Permesso! Urgenza medica. Forse.", "Con permesso, mi lasci passare."],
		"modi_seguito": ["Mi sta seguendo? L'ambulatorio riceve al mattino.", "Cos'ha da venirmi dietro? Si sente male?"],
		"modi_mira_paura": ["Non spari! La prego! Ho il cuore debole!", "Santo cielo, metta giù! Le curo tutto gratis!"],
		"modi_mira_sfida": ["Abbassi quell'arma. Fa male alla salute. La Sua.", "Metta giù. Subito."],

		# le sue bestie toccate, ferite o ammazzate (AnimalHarm)
		"bestia_avvertimento": ["Giù le mani! Gli animali portano malattie e anche rancore.", "<<Lasci|Lascia>> stare la bestia! È per la sua salute. E per la <<Sua|tua>>."],
		"bestia_ostile": ["Basta! Se <<La|ti>> morde <<finisce|finisci>> da me, e io non <<La|ti>> curo!", "<<Vada|Vai>> via! Un'altra volta e <<le|ti>> prescrivo una lezione."],
		"bestia_fuga": ["Aiuto! Ammazza gli animali! E io ho la pressione alta!", "Scappate! Il mio cuore, il mio cuore!"],
		"bestia_morta": ["L'hanno ammazzata. Causa del decesso: un imbecille.", "Non c'è più. Ho visto morire tanti, ma una bestia così... no."],

		# dopo una rissa o un fatto grave del giocatore (Assault)
		"rissa_diffida": ["<<Stia|Stai>> lontano. So dove fanno male le ossa, e anche come.", "<<Non si avvicini|Non avvicinarti>>. Ho visto le ferite che <<fa|fai>>."],
		"rissa_non_parlo": ["Con <<Lei|te>> non parlo. Neanche per una visita.", "No. <<Si cerchi|Cercati>> un altro medico. Non ce ne sono."],

		# l'allarme del paese, il giorno dopo e tra abitanti (AlarmAftermath, Chatter)
		"dopo_non_si_sa": ["<<Ha|Hai>> saputo? {quando} {cosa}. Nessuno sa chi. Io ho preparato le bende. Tutte.", "{quando} {cosa}. E il colpevole è ancora in giro. Ho la pressione a duecento."],
		"tra_allarme": ["{chi}, hai saputo? {quando} {cosa}. Mi è salita la pressione.", "{quando} {cosa}. Santo cielo, {chi}. Ho la borsa pronta."],
		"tra_allarme_risposta": ["Io dormo con la borsa sul comodino. Non si sa mai.", "Prendo una camomilla. E chiudo. Nell'ordine inverso."],
		"tra_saluto_teso": ["{chi}. Hai una brutta cera. Anch'io.", "Ah, {chi}. Brutta giornata. Ottima per le ulcere.", "{chi}. Stai bene? No, nessuno sta bene.", "{chi}. Mh. Non stringiamoci la mano, oggi."],

		# porte chiuse da aprire (BreakIn) e cella (Justice)
		"porta_sfondo": ["Indietro! La butto giù! Poi mi curo la spalla.", "Fate largo! È un'emergenza medica!"],

		# banco e commercio (CounterTalk, TradeTalk)
		"banco_niente_baratto": ["Si paga in soldi. Le galline le porti a qualcun altro.", "Niente scambi. I soldi almeno si disinfettano."],
		"commercio_niente_tuo": ["Non <<ha|hai>> niente da vendere. Diagnosi chiara.", "Vendere cosa? Le tasche vuote non sono una merce."],

		# chi bussa: rispondere da fuori, aprire dopo il sì, dire dov'è il padrone (VisitRules, DoorTalk)
		"porta_fuori": ["Sono qua fuori! Se è un'urgenza, corra. Se non lo è, cammini.", "Ehi! Da questa parte. L'aria fa bene, venga anche lei."],
		"porta_apro": ["Venga, apro io. Non tocchi la maniglia, l'ho appena disinfettata.", "Mi segua, apro io. E respiri col naso, intanto."],
	}
