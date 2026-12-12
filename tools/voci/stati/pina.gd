extends RefCounted
## Le battute degli stati d'animo della Pina: paura, fretta, scossa, giù di morale, rancore
## e giornate buone. Si aggiungono a tools/voci/pina.gd (tools/build_voices.gd).
## Nel panico abbassa la saracinesca e sale di sopra con Nino; da arrabbiata scrive il tuo
## nome sul quaderno senza dire niente.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato! Nino! Su, subito, su!", "Gli spari! Chiuso, è chiuso, oggi è chiuso! Mi lasci passare!"],
		"tira_dritto_morti": ["C'è un morto! Uno, per terra, l'ho contato due volte! Mi lasci andare!", "Non voglio vedere, non voglio sapere! Vado da Nino!"],
		"tira_dritto_zombie": ["Ce n'è uno in paese! Nino! Nino, dentro!", "Via, via! Quello non compra niente e non paga! Si tolga!"],
		"tira_dritto_terrore": ["Non adesso! Non adesso, per carità!", "Mi lasci passare! Devo andare da mio figlio!"],
		"tira_dritto_rivede": ["Non ho soldi, non ho niente, vada via!", "Lei! Stia lontano! Lontano dal negozio e da Nino!"],
		"rivede_colpevole": ["È tornato! Nino, di sopra! Giù la saracinesca!", "Eccolo, è lui! Chiudete tutto! Tutto!"],
		"tira_dritto_fretta": ["Un attimino, eh, un attimino: {motivo}! Passi dopo!", "Adesso no: {motivo}. E il tempo, a perderlo, non me lo ripaga nessuno."],
		"tira_dritto_soccorso": ["C'è uno per terra! Si sposti, per carità!", "Mi faccia passare! Uno a terra non si lascia lì, neanche se mi deve dei soldi!"],
		"tira_dritto_denuncia": ["Devo andare dall'appuntato! Subito! Ho visto tutto e ho segnato l'ora!", "In caserma, in caserma! Non mi fermi adesso!"],
		"porta_terrore": ["Chiuso! È chiuso, oggi è chiuso! Vada via!", "Non apro! Non c'è niente in cassa e non c'è nessuno in casa!"],
		"scappa_dal_dialogo": ["Basta, basta! Chiudo! Nino, su!", "No, no, no. Giù la saracinesca. Fuori, per piacere, fuori!"],

		# scossa: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}. Entri, ma chiuda la porta. Chiuda bene.", "Ah, è Lei. {saluto}. Oggi sbaglio i resti: mai successo in vent'anni.", "{saluto}. Scusi, tengo Nino dietro il banco. Oggi non esce."],
		"come_va@scosso": ["Ho contato l'incasso tre volte e tre volte mi è venuto diverso. Faccia Lei.", "Non mi chieda. Stanotte ho dormito con la luce accesa, e la luce costa."],
		"chiacchiera@scosso": ["Oggi hanno comprato tutti candele e catenacci. Tutti. Io segno, e non mi piace cosa segno.", "Nino mi ha chiesto perché tremo. Gli ho detto che è il freddo. Non ci ha creduto: quello conta come me."],
		"congedo@scosso": ["Arrivederci. E vada dritto a casa, dia retta."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Dica. In fretta, che oggi non è giornata.", "Sì, {saluto}. Cosa Le serve? E poi basta, eh.", "{saluto}. [[Oggi non faccio credito e non faccio conversazione|Oggi si compra e si va]]."],
		"come_va@bassa": ["Male. Lo segnerei sul quaderno, se servisse.", "Va che ho spolverato la giacca di Bruno. Quando la spolvero, non chieda.", "Si tira avanti. Si tira, si tira, e la corda è sempre quella."],
		"congedo@bassa": ["Arrivederci. Chiuda la porta.", "Sì, sì. Stia bene. Lei, almeno.", "Vada, vada. E poi? Niente. Arrivederci."],

		# con chi le ha fatto un torto: scrive
		"saluto@nemico": ["Ah. Lei. Un momento, che apro il quaderno.", "{saluto}. Il Suo nome ce l'ho già scritto. Due volte.", "Dica. Senza credito, senza sconto e senza confidenza."],
		"come_va@nemico": ["Come va lo so io. A Lei basta sapere quanto mi deve.", "Andava meglio ieri. Ieri Lei non c'era.", "Non siamo amici, noi due. Compra qualcosa?"],
		"congedo@nemico": ["Arrivederci. Io intanto segno.", "Vada. E si ricordi che il quaderno non dimentica niente.", "Prego, la porta. Si chiude da fuori."],

		# giornate buone
		"saluto@alta": ["{saluto}, tesorino! Oggi faccio lo sconto. Piccolo, eh. Ma lo faccio!", "Oh, {saluto}! Entri, entri. Oggi i conti tornano al centesimo!", "{saluto}! Che bella giornata. E poi? E poi niente: bella e basta."],
		"chiacchiera@alta": ["Oggi hanno pagato tutti. Tutti! Ho riletto il quaderno due volte per essere sicura.", "Nino ha preso un bel voto. Gli ho dato due caramelle. Due! Non lo dica in giro.", "Stamattina ho venduto anche quel salamino che era lì da marzo. Giornata fortunata."],
		"come_va@alta": ["Bene! Benissimo! Oggi non rincorro nessuno.", "A meraviglia. Segno anche questo, sul quaderno: giornata buona, una."],
		"congedo@alta": ["Arrivederci, tesorino! E tenga, una caramella. Omaggio della ditta.", "Vada, vada! E torni presto, che oggi regalo sorrisi!"],

		# compagne delle battute che avevano una sola variante per lo stato
		"chiacchiera@casa": ["A casa i conti li faccio sul tavolo di cucina. Il tavolo è lo stesso, i conti pure.", "Nino è di là che fa i compiti. Cioè, che fa domande ai compiti.", "La sera rileggo il quaderno. C'è chi legge i romanzi: io leggo chi mi deve cosa.", "Di sopra c'è silenzio. Troppo. Una volta la sera c'era la radio della corriera. Lasci stare."],
		"chiacchiera": ["Io le cose non le racconto. Le segno. È diverso, sa?", "Due etti di chiacchiere non fanno mezzo etto di fatti. Lo dico sempre a Nino."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Oddio! Nino! Dentro, subito!", "Uno sparo! E poi? Cos'altro deve succedere?"],
		"riflesso_rumore": ["Chi è? Il negozio è chiuso!", "Cos'è stato? Me lo segno."],
		"riflesso_caduta": ["Cos'è caduto? Chi rompe paga!", "Oh! Cos'era?"],
		"riflesso_a_terra": ["Oddio! Si è fatto male?!", "È caduto! Qualcuno gli dia una mano!"],
	}
