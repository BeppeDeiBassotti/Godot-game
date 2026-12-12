extends RefCounted
## Le battute degli stati d'animo dell'appuntato: paura, fretta, scosso, giù di morale,
## rancore e giornate buone. Si aggiungono a tools/voci/cuccurullo.gd.
## Nel panico fa il suo dovere tremando: va verso il pericolo, balbetta in napoletano e gli
## scappa il bergamasco (indizio del segreto C3); da arrabbiato parla come un verbale.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Fermi tutti! Carabinieri! Cioè... fermi! Lei si metta al riparo, io vado... vado a vedere!", "Uè, uè, ma che è chesto?! Hanno sparato! Non mi fermi, sono in servizio! Purtroppo!"],
		"tira_dritto_morti": ["Un morto. Al corso era un manichino. Si scosti, devo... devo delimitare!", "Madonna d'o Carmine. Cioè... il sottoscritto procede. Tremando, ma procede!"],
		"tira_dritto_zombie": ["Alt! Documenti! Cioè... quello i documenti non li ha! Via, via, ci penso io! Pota, se ci penso!", "Soggetto ostile in centro abitato! Mama mia... cioè, mammà! Si scosti!"],
		"tira_dritto_terrore": ["Non adesso! Il sottoscritto è... è impegnato ad avere paura!", "Uè, mi lasci passare! Sono in servizio e mi tremano le gambe!"],
		"tira_dritto_rivede": ["Fermo là! Mani in vista! Non si avvicini, che stavolta la fondina la apro!", "Lei! Alt! È... è in stato di fermo! Appena smetto di tremare!"],
		"rivede_colpevole": ["È tornato! Tutti in casa! Carabinieri! Ci penso io! Credo!", "Eccolo! Cittadini, dentro! Uè, dentro, ho detto!"],
		"tira_dritto_fretta": ["Il sottoscritto è in servizio: {motivo}. Favorisca dopo.", "Non posso: {motivo}. Pattuglia, pattuglia!"],
		"tira_dritto_soccorso": ["Persona a terra! Largo, largo! Primo soccorso, come da manuale! Pagina... non me la ricordo!", "Mi faccia passare! C'è un ferito, e stavolta l'Arma arriva per prima!"],
		"tira_dritto_denuncia": ["Devo fare rapporto. Subito. A me stesso, e poi al comando!", "Vado a verbalizzare! Certi fatti non aspettano, e neanche il comando!"],
		"porta_terrore": ["La caserma è chiusa! Cioè, presidiata! Dall'interno! Si allontani!", "Chi va là? Non apro! Parola d'ordine! Non c'è una parola d'ordine! Vada via!"],
		"scappa_dal_dialogo": ["Mi scusi! Emergenza! Uè, devo andare!", "Si sospende il colloquio! Il dovere chiama! E pure la paura!"],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}. Mi scusi se tengo la mano sulla fondina. È che non si stacca.", "Ah, è Lei. Si dà atto che l'ho riconosciuta. Oggi riconosco tutti due volte.", "{saluto}. Ho scritto il rapporto con la mano che ballava. Non si legge niente."],
		"come_va@scosso": ["Ho telefonato a mammà e le ho detto che andava tutto bene. Ha capito dalla voce.", "Come va... mi tremano ancora i polsi. Un carabiniere non dovrebbe. Ma chi me lo doveva dire, quassù."],
		"chiacchiera@scosso": ["Volevo il caso grosso. Mannaggia a me e a quando l'ho detto.", "Stanotte ronda doppia. Con la luce accesa. E la porta della caserma chiusa a chiave. Dall'interno."],
		"congedo@scosso": ["Vada. E rientri subito, per cortesia. È un ordine. Gentile, ma un ordine."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Dica. Che oggi fa freddo fuori e pure dentro.", "Eh. {saluto}. Il sottoscritto è presente. Di corpo.", "{saluto}. [[Mannaggia, oggi non è cosa|Oggi poche parole, mi creda]]."],
		"come_va@bassa": ["Male. Si dà atto: male.", "Ho guardato la cartolina del mare per mezz'ora. Faccia Lei.", "Mah. Un altro giorno quassù. E sono già troppi."],
		"congedo@bassa": ["Arrivederci. Proceda pure. Io resto qua a prendere freddo.", "Sì, sì. Stia bene. Almeno uno dei due.", "Vada. Il verbale di oggi è corto: niente, e pure triste."],

		# con chi gli ha fatto un torto: verbale al massimo
		"saluto@nemico": ["Lei. Si dà atto che il sottoscritto La tiene d'occhio.", "{saluto}. Formalmente. Nella sostanza, favorisca i documenti.", "Uè. Ancora in giro? Si ricordi che il registro ce l'ho io."],
		"come_va@nemico": ["Le domande, qua, le faccio io.", "Il sottoscritto sta come sta. Lei, piuttosto, dove stava ieri sera?", "Si dà atto che non rispondo. A Lei, niente confidenze."],
		"congedo@nemico": ["Può andare. Per ora. E resti a disposizione.", "Arrivederci. Si dà atto che l'ho salutata senza piacere.", "Circolare, circolare. E piano coi passi falsi."],

		# giornate buone
		"saluto@alta": ["Uè, {saluto}! Oggi ce sta 'o sole! Cioè, c'è il sole. Pure quassù!", "{saluto}, {saluto}! Si dà atto che è una bella giornata. Lo metto a verbale!", "Oh! {saluto}. Stasera offro la pizza. Surgelata, ma col cuore!"],
		"chiacchiera@alta": ["Stamattina cantavo 'Torna a Surriento' sotto la doccia. L'acqua era fredda, ma io no."],
		"come_va@alta": ["Bene assai! Oggi manco il freddo mi fa niente.", "Benissimo. Mammà ha chiamato e ha detto che è fiera. Di cosa non lo so, ma è fiera."],
		"congedo@alta": ["Arrivederci, e stia bene! Si dà atto: con affetto.", "Vada, vada! E se vede il mare, me lo saluti!"],

		# compagne delle battute che avevano una sola variante per lo stato
		"accusa_basta@nemico": ["Si chiude qua. Un'altra parola e La accompagno in caserma. A piedi, che fa pure freddo."],
		"minaccia_sfida@nemico": ["Uè, ci provi. Il sottoscritto ha paura di tante cose, ma di Lei no."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Uè! Chi ha sparato?! Fermi tutti!", "Colpo d'arma da fuoco! Mannaggia!"],
		"riflesso_rumore": ["Chi va là? Carabinieri!", "Uè, cos'è stato? Annoto."],
		"riflesso_caduta": ["Uè! Che è caduto?", "Rumore sospetto. Cioè, è cascata una cosa."],
		"riflesso_a_terra": ["Uè! Tutto a posto?! Non si muova!", "Persona a terra! Largo, largo!"],
	}
