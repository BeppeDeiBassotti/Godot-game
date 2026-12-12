extends RefCounted
## Le battute degli stati d'animo di Tóni: paura, fretta, scosso, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/toni.gd (tools/build_voices.gd).
## Nel panico prende il bastone e si chiude in baita con le bestie; ha paura del Lungo.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Fucilate. Bianchina! Qui! Noi si sale, e tu arrangiati.", "Chi spara in paese ha la testa marcia. Io torno su. Fuori dai piedi."],
		"tira_dritto_morti": ["Un morto. Roba vostra, di paese, non mia. Lasciami salire.", "Dove c'è un morto arrivano i corvi e le divise. Io non sono nessuno dei due. Via."],
		"tira_dritto_zombie": ["Il Lungo... no. Peggio. Quello cammina. Bianchina, qui!", "È sceso dal bosco. L'avevo detto. Nessuno ascolta il margaro. Largo!"],
		"tira_dritto_terrore": ["Mh. No. Non adesso.", "Bianchina! Andiamo. Tu spostati."],
		"tira_dritto_rivede": ["Tu. Ho il bastone, ed è di frassino. Stai dove sei.", "Lontano dalle bestie e lontano da me. Chi fa del male una volta, lo rifà."],
		"rivede_colpevole": ["È tornato quello. Dentro, gente! Lupo in paese!", "Eccolo. Chiudete le stalle e le porte. Prima le stalle."],
		"tira_dritto_fretta": ["Le bestie. {motivo}. Dopo.", "Non ho tempo: {motivo}. Chi ha fretta non fa conversazione, fa strada."],
		"tira_dritto_soccorso": ["C'è uno a terra. Sposta. Anche una bestia caduta si tira su subito.", "Largo. Un cristiano per terra non si guarda, si alza."],
		"tira_dritto_denuncia": ["Devo dire una cosa a quello in divisa. Non mi piace. Si fa lo stesso.", "Scendo in caserma. Io. Pensa te cosa è successo."],
		"porta_terrore": ["Non apro. Ho il bastone, la capra e la testa dura. Via.", "Chi bussa alla baita a quest'ora o è il Lungo o è uno scemo. Via tutti e due."],
		"scappa_dal_dialogo": ["Basta. Senti le bestie? Vado.", "Mh. No. Bianchina, a casa!"],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["Bundì. Piano. Le bestie sono ancora tutte in un angolo.", "Mh. Sei tu. Oggi il bastone lo tengo in mano.", "{saluto}. Bianchina non mi si stacca dalle gambe. Quando fa così, è brutta."],
		"come_va@scosso": ["Il latte stamattina era poco. Le bestie spaventate non danno latte. Io neanche.", "Ho fumato due pipe e la mano trema uguale."],
		"chiacchiera@scosso": ["Capra che ha visto il lupo non mangia per tre giorni. Proverbio. Io sono al primo.", "Stanotte dormo in stalla, con le bestie. Loro sentono prima di me."],
		"congedo@scosso": ["Vai. E di notte stai sotto un tetto, tu."],

		# giù di morale
		"saluto@bassa": ["Mh. Bundì. E basta.", "Sei tu. Oggi la pipa è spenta. Capisci da te.", "Mh. [[Parla poco, che oggi ascolto meno|Di' e vai]]."],
		"come_va@bassa": ["Male. Come il fieno bagnato: non brucia e non nutre.", "Guardo il larice da lontano. Quando lo guardo, lasciami stare.", "Mh. Giornata storta. Anche Bianchina mi gira al largo."],
		"congedo@bassa": ["Mh. Vai. Occhio al sentiero.", "Sì. Ciao. Chiudi il cancello, che le bestie escono.", "Alla prossima. Se scendo."],

		# con chi gli ha fatto un torto
		"saluto@nemico": ["Tu. Mh. Il bastone ti saluta.", "Niente bundì per te. Chi sporca il pozzo, poi non ci beve.", "Ancora qui. Le bestie cattive almeno le vendi."],
		"come_va@nemico": ["A te non lo dico.", "Andava. Poi è arrivata la grandine. La grandine sei tu.", "Mh. Chiedilo alla capra. Neanche lei ti risponde."],
		"congedo@nemico": ["Via. E il sentiero della baita scordatelo.", "Cammina. Chi semina spine non vada scalzo.", "Mh. Fuori dai piedi."],

		# giornate buone
		"saluto@alta": ["Bundì, bundì! Oggi l'erba è alta e il margaro è contento.", "Oh! {saluto}. Senti Bianchina come bela? Canta. Canto anch'io, ma peggio.", "Bundì! Giornata buona. Cielo pulito, toma che viene, nessuno che rompe. Fino a te, ma tu passi."],
		"chiacchiera@alta": ["Oggi la toma è venuta tonda come la luna. Capita due volte l'anno."],
		"come_va@alta": ["Bene. Come la capra sul sale.", "Bon. Oggi non mi manca niente. Domani vediamo."],
		"congedo@alta": ["Ciao. E sali, una volta. C'è toma e c'è fuoco.", "Vai. Bianchina ti saluta. Io pure, toh."],

		# compagne delle battute che avevano una sola variante per lo stato
		"accusa_offeso@nemico": ["Mh. Senti chi parla. La volpe che conta le galline degli altri."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Fucilata. Bianchina, qui!", "Mh! Chi spara alle bestie?"],
		"riflesso_rumore": ["Chi gira? Mh.", "Cos'era? Non era vento."],
		"riflesso_caduta": ["Cascato qualcosa.", "Mh? Sasso?"],
		"riflesso_a_terra": ["Oh! Su, in piedi! Ti sei rotto?", "È andato giù come un vitello sul ghiaccio."],
	}
