extends RefCounted
## Le battute degli stati d'animo di Giulia: paura, fretta, scossa, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/giulia.gd (tools/build_voices.gd).
## Nel panico scappa (lo ha già fatto una volta, e lo sa); da arrabbiata è ironica e
## tagliente, una frase cattiva e via.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["No no no no, cioè, no! Erano spari, quelli! Io vado!", "Hanno sparato! Tipo, sul serio! Chiamate qualcuno! C'è un numero, qui?"],
		"tira_dritto_morti": ["C'è una persona per terra. Io non c'ero, io non ho visto niente! Fammi passare!", "Oddio. Oddio. Non posso guardare, cioè, non di nuovo. Vado via!"],
		"tira_dritto_zombie": ["Ok, quello non è un turista! Corri! Corri e basta!", "Ce n'è uno in paese! Tipo, in piazza! Io mi chiudo in casa!"],
		"tira_dritto_terrore": ["Non adesso! Cioè, davvero, non adesso!", "No, no, no. Devo andare. Devo andare via!"],
		"tira_dritto_rivede": ["Stai lontano! Giuro che urlo, e ho fatto teatro al liceo!", "Tu! No. Non un passo. Ho il telefono in mano! Non prende, ma ce l'ho!"],
		"rivede_colpevole": ["È tornato! È lui! Chiudetevi dentro, tutti!", "Eccolo! Ok, panico! Tutti in casa, adesso!"],
		"tira_dritto_fretta": ["Scusa, non posso: {motivo}! Tipo, cinque minuti e torno!", "Sono di corsa: {motivo}. Scrivimi! Ah no, qui non prende. Dopo!"],
		"tira_dritto_soccorso": ["C'è qualcuno a terra! Stavolta mi fermo. Stavolta mi fermo! Spostati!", "Fammi passare! Non scappo, ok? Non questa volta!"],
		"tira_dritto_denuncia": ["Devo dirlo all'appuntato. Subito. Cioè, è la cosa giusta, no? Vado!", "Corro in caserma! Le cose si denunciano. Si denunciano, punto."],
		"porta_terrore": ["Non apro! Ho messo il divano davanti alla porta! Vai via!", "Chiunque tu sia: no! Tipo, no assoluto!"],
		"scappa_dal_dialogo": ["Ok, basta, io vado. Vado! Scusa!", "Hai sentito? No, cioè... io scappo. Scusa, scappo!"],

		# scossa: le ore dopo lo spavento
		"saluto@scosso": ["Ciao. Scusa, sono tipo... ancora in modalità allarme.", "Ah, sei tu. Ok. Ok. Respiro.", "{saluto}. Non ho dormito, non ho mangiato, ho solo riguardato le foto per vedere se c'era qualcosa. Niente."],
		"come_va@scosso": ["Malissimo, grazie. Sono scappata. Di nuovo. Cioè... sono scappata, punto.", "Ho le mani che tremano. Tipo, le foto di oggi sono tutte mosse."],
		"chiacchiera@scosso": ["A Milano avevo paura di tutto e non succedeva niente. Qui è il contrario. Fantastico.", "Continuo a pensare che dovevo restare a vedere. E invece no. Io corro. È la mia specialità."],
		"congedo@scosso": ["Ciao. E scrivimi quando sei a casa. Cioè, non puoi. Bussa, ecco."],

		# giù di morale
		"saluto@bassa": ["Ciao. Sì. No, non è una bella giornata.", "{saluto}. Oggi sono tipo un portatile al due per cento.", "Ehi. [[Se cerchi quella simpatica, torna domani|Oggi parlo poco, avvisata la clientela]]."],
		"come_va@bassa": ["Male. Tipo, male male. Next question.", "Va che ho camminato tre ore nel bosco col telefono spento. Fai tu.", "Praticamente: no. Non va."],
		"congedo@bassa": ["Sì, ciao. Scusa, eh. Giornata no.", "Vado a fissare lo schermo. È quello che so fare.", "Ciao. Non prenderla sul personale.", "Ok. [[A dopo. Forse|Ci si vede. Tipo]]."],

		# con chi le ha fatto un torto: ironica e tagliente
		"saluto@nemico": ["Oh, guarda. Il mio momento preferito della giornata. No.", "Ciao. Lo dico per educazione, tu non c'entri.", "Ah, sei ancora in circolazione. Che sorpresa. Che gioia."],
		"come_va@nemico": ["Benissimo, finché non me lo chiedi tu.", "Va che mi ricordo tutto. Tipo un cloud, ma con il rancore.", "Ti interessa? Wow. Tardi."],
		"congedo@nemico": ["Ciao. Cioè, addio sarebbe meglio, ma mi accontento.", "Vai pure. Non ti trattengo. Proprio per niente.", "Bye. E la prossima volta fingi di non vedermi, che ti viene bene.", "Ok. [[Fine della puntata|Titoli di coda]]."],

		# giornate buone
		"saluto@alta": ["Ciaooo! Oggi sono tipo... felice? Si può dire? Lo dico.", "{saluto}! Guarda che luce! Ho già fatto duecento foto. Duecento!", "Ehi! Oggi questo paese mi sta quasi simpatico. Non dirlo a nessuno."],
		"chiacchiera@alta": ["Oggi ho scritto dieci pagine. Dieci! Cioè, della tesi. Sì. Della tesi.", "Stamattina i larici erano tutti d'oro. Praticamente uno screensaver, ma vero."],
		"come_va@alta": ["Benissimo! Tipo, sospettosamente bene.", "Alla grande. Oggi niente call, niente ansia, solo larici."],
		"congedo@alta": ["Ciao ciao! E se vedi una bella luce, chiamami! Urla, cioè.", "A dopo! Oggi offro io. Tipo un caffè. Simbolico."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Ma cos'era?! Cioè, uno sparo?!", "Oddio. No, sul serio?"],
		"riflesso_rumore": ["Tipo, l'hai sentito anche tu?", "Chi c'è? Ok, non fa ridere."],
		"riflesso_caduta": ["Oh! Cos'è caduto?", "Se era il portatile, muoio."],
		"riflesso_a_terra": ["Ehi! Tutto ok?!", "Oddio, è cadut((o|a))! Tipo, malissimo!"],
	}
