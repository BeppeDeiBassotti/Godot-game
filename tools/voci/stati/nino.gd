extends RefCounted
## Le battute degli stati d'animo di Nino: paura, fretta, scosso, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/nino.gd (tools/build_voices.gd).
## Nel panico piange e corre dalla mamma.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno fatto bum! Mamma! Mammaaa!", "Gli spari veri! Non quelli per finta! Vado dalla mamma!"],
		"tira_dritto_morti": ["C'è uno che dorme per terra e non si sveglia! Mamma!", "Non l'ho toccato! Io non ho fatto niente!"],
		"tira_dritto_zombie": ["Il mostro! C'è il mostro in paese! Mammaaa!", "Scappa, scappa! Quello cammina tutto storto!"],
		"tira_dritto_terrore": ["Ho paura! Voglio la mamma!", "No no no! Lasciami andare!"],
		"tira_dritto_rivede": ["Sei tu quello cattivo! Vai via! Mamma!", "Papà carabiniere! Aiuto! C'è quello!"],
		"rivede_colpevole": ["È lui! È lui! L'ho visto io per primo!", "Mamma, è tornato quello cattivo! Mammaaa!"],
		"tira_dritto_fretta": ["Devo andare che la mamma mi sgrida! {motivo}! Ciao ciao ciao!", "Non posso, non posso: {motivo}! Perché mi fermi sempre?"],
		"tira_dritto_soccorso": ["C'è uno caduto! Lo dico ai grandi! Spostati!", "Fammi passare! Devo chiamare qualcuno, è per terra!"],
		"tira_dritto_denuncia": ["Lo dico all'appuntato! Lui mi ascolta, perché è il mio papà!", "Corro dal carabiniere! È una missione vera!"],
		"porta_terrore": ["La mamma ha detto di non aprire a nessuno! Neanche a te!", "Non ci sono! Cioè, ci sono, ma non apro!"],
		"scappa_dal_dialogo": ["Devo andare dalla mamma! Subito!", "Ho paura! Ciao!"],

		# scosso
		"saluto@scosso": ["Ciao... Tu hai avuto paura? Io no. Un pochino. Tanto.", "{saluto}. La mamma dice che non devo parlare di quella cosa. Perché?", "Ciao. Oggi non corro. Sto vicino al negozio."],
		"come_va@scosso": ["Stanotte ho dormito nel letto della mamma. Non dirlo a Michele.", "Mi tremano le ginocchia. Si possono aggiustare, le ginocchia?"],
		"chiacchiera@scosso": ["Perché i grandi parlano tutti piano, oggi? Quando parlano piano è peggio.", "La mamma ha chiuso la porta con due giri. Di solito ne fa uno. Ho contato."],
		"congedo@scosso": ["Ciao. Stai attento anche tu, eh. Lo dice la mamma."],

		# giù di morale
		"saluto@bassa": ["Ciao. Non ho voglia.", "{saluto}. Oggi sono triste. Perché uno è triste?", "Uffa. Ciao. [[Non mi chiedere niente|Oggi no]]."],
		"come_va@bassa": ["Male! La mamma mi ha sgridato e non so neanche perché.", "Vado a guardare la corriera. Quando sono triste guardo la corriera.", "Non lo so. Ho un sasso qui, nella pancia."],
		"congedo@bassa": ["Ciao. Uffa.", "Vado. Tanto oggi non gioca nessuno.", "Ciao ciao. Piccolo, però. Un ciao piccolo."],

		# con chi gli ha fatto un torto
		"saluto@nemico": ["Tu sei cattivo. Non ti saluto.", "La mamma dice che con te non ci devo parlare. E ha ragione!", "Uffa, sei tu. Guarda che lo dico all'appuntato."],
		"come_va@nemico": ["Non te lo dico! A te no!", "Bene, ma non grazie a te.", "Perché me lo chiedi? Tanto non ti importa."],
		"congedo@nemico": ["Vai via! E non tornare!", "Ciao. Ma non è un ciao vero.", "Io me ne vado, così impari."],

		# giornate buone
		"saluto@alta": ["Ciao ciao ciao! Lo sai che oggi è il giorno più bello? Lo sai?", "{saluto}! Guarda come corro! Guarda! Hai guardato?", "Ciao! Oggi sono felice e lo dico a tutti! L'ho già detto a sei persone!"],
		"chiacchiera@alta": ["Gigi mi ha dato due monetine! Due! E non è neanche la mia festa!", "Oggi ho quasi battuto il cane di Ottavio. Quasi. Lui ha quattro gambe, non vale.", "La maestra ha detto bravo. A me! Perché le maestre dicono bravo così poco?"],
		"come_va@alta": ["Benissimissimo! Si dice benissimissimo?", "Bene! Ho una caramella in tasca e una in bocca!"],
		"congedo@alta": ["Ciao ciao ciao! Torni domani? Torna domani!", "Ciao! Vado a dirlo anche alla mamma che sono felice!"],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Uao! Cos'era?! Era un fucile?", "Mamma! Hanno sparato!"],
		"riflesso_rumore": ["Cos'era? Cos'era? L'hai sentito?", "Chi è? È un ladro?"],
		"riflesso_caduta": ["È caduto! Posso vedere?", "Cos'è cascato? Non l'ho toccato io!"],
		"riflesso_a_terra": ["Ehi! Ti sei fatto male? Tanto?", "È caduto! Ha fatto un volo!"],
	}
