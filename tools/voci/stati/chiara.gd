extends RefCounted
## Le battute degli stati d'animo di Chiara: paura, fretta, scossa, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/chiara.gd (tools/build_voices.gd).
## Nel panico pensa ai bambini e li chiude in aula; da arrabbiata corregge la grammatica
## con gentilezza crudele; da nervosa usa congiuntivi perfetti.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato! Bambini, dentro! In fila, dentro!", "Erano spari! Non adesso, devo trovare Nino e Michele!"],
		"tira_dritto_morti": ["C'è una persona a terra... no, non guardare! E tenete lontani i bambini, vi prego!", "Un morto. Oddio. Io... devo andare a scuola, devo chiudere!"],
		"tira_dritto_zombie": ["Ce n'è uno in paese! Calma, calma, è tutto... non è niente sotto controllo! Corri!", "Via! Quella cosa non sta in nessun libro! In aula, tutti in aula!"],
		"tira_dritto_terrore": ["Non adesso! Ti prego, non adesso!", "Devo andare! Se tu sapessi... no, non c'è tempo per i congiuntivi!"],
		"tira_dritto_rivede": ["Stai lontano! Lontano dalla scuola e lontano da me!", "Tu! Qualcuno chiami l'appuntato! Subito!"],
		"rivede_colpevole": ["È tornato! Bambini, in aula! Chiudete tutto!", "Eccolo! È lui! Tutti dentro, presto, presto!"],
		"tira_dritto_fretta": ["Scusa, non posso: {motivo}! Dopo, dopo!", "Sono in ritardo: {motivo}. E una maestra in ritardo dà il cattivo esempio!"],
		"tira_dritto_soccorso": ["C'è qualcuno a terra! Spostati, ho fatto il corso di primo soccorso! Metà corso!", "Fammi passare! Qualcuno ha bisogno di aiuto!"],
		"tira_dritto_denuncia": ["Devo dirlo all'appuntato. Subito. È il mio dovere, e anche il tuo!", "Corro in caserma! Certe cose non si tacciono!"],
		"porta_terrore": ["Non apro! E chiunque tu sia, vergognati di bussare adesso!", "No! Vai via! Qui dentro non c'è niente, solo libri e paura!"],
		"scappa_dal_dialogo": ["Scusa, devo andare! I bambini! Devo vedere dove sono!", "Oddio. No. Basta. Vado!"],

		# scossa: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}. Scusa, ho la voce che trema. In classe ho finto bene, ma è finita la recita.", "Ah, sei tu. Meno male. Oggi sussulto a ogni porta.", "{saluto}. Ho contato i bambini dodici volte. Sono due. Li ho contati dodici volte."],
		"come_va@scosso": ["Vorrei che fosse stato un brutto sogno. Hai sentito? Congiuntivo perfetto. Sono nervosissima.", "Ho corretto i compiti e ho segnato giusto tutto. Non ho letto una riga."],
		"chiacchiera@scosso": ["Ho detto ai bambini che non era niente. Michele mi ha guardata e ha capito che mentivo.", "Nessun poeta mi viene in aiuto, oggi. Nemmeno a metà."],
		"congedo@scosso": ["Ciao. E vai dritto a casa, per favore. Lo dico come lo direi a loro."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Scusa, oggi l'entusiasmo è rimasto in cartella.", "Ah, {saluto}. Non badare a me: ho corretto troppi compiti e troppo pochi sogni.", "Ciao. [[Oggi la maestra è in castigo da sola|Oggi sono una frase senza verbo]]."],
		"come_va@bassa": ["Male, e sì: si dice 'male', non 'malamente'. Almeno questo lo so.", "Aspetto la posta. Aspetto sempre la posta. Poi non arriva.", "Uff. 'M'illumino'... no. Oggi no. Oggi niente."],
		"congedo@bassa": ["Ciao. Scusa la compagnia.", "Vai pure. Io resto qui con i miei quaderni rossi di errori.", "A domani. Domani sorrido, promesso. Con riserva."],

		# con chi le ha fatto un torto: gentilezza crudele
		"saluto@nemico": ["Oh. Tu. Prima si saluta, comunque. Lo si impara in prima.", "{saluto}. Lo dico perché sono educata. È una cosa che si insegna, sai?", "Ah. Vedo che la vergogna non era nel programma."],
		"come_va@nemico": ["Benissimo. E si dice 'come sta', a una persona che non ti stima.", "Meglio di te, direi. Ma è un confronto facile.", "Non te lo dico. Voce del verbo 'non meritare'."],
		"congedo@nemico": ["Arrivederci. Scritto tutto attaccato, e detto senza rimpianti.", "Vai pure. E ripassa le buone maniere: sei rimandato.", "Ciao. Nota sul registro: condotta insufficiente."],

		# giornate buone
		"saluto@alta": ["{saluto}! 'M'illumino d'immenso'! Oggi la dico intera, perché è corta e perché è vero!", "Oh, {saluto}! Che giornata! Vieni, vieni, che ti leggo una cosa bellissima!", "Ciao! Oggi i bambini hanno fatto zero errori. Zero! Be', Nino quattro. Ma con entusiasmo!"],
		"chiacchiera@alta": ["Oggi Michele ha alzato la mano. Non ha detto niente, ma l'ha alzata! È un inizio.", "Ho letto ad alta voce in classe e Nino è stato zitto per un'intera pagina. La letteratura fa miracoli.", "'Il più bello dei mari è quello che non navigammo.' Oggi me la ricordo tutta, e non la finisco apposta."],
		"come_va@alta": ["Benissimo! E 'benissimo' è un superlativo assoluto, quindi è proprio tanto.", "Splendidamente! Oggi perfino le doppie stanno al loro posto."],
		"congedo@alta": ["Ciao! E leggi qualcosa di bello, stasera. È un compito, ma piacevole!", "A presto! Oggi dieci e lode a tutti, anche a te!"],

		# compagne delle battute che avevano una sola variante per lo stato
		"cosa_fai@nemico": ["{sto}. E non è un invito a restare.", "{sto}. Voce del verbo 'non disturbare'.", "{sto}. E la ricreazione, per te, è finita."],
		"cosa_fai@bassa": ["{sto}. Piano, e senza voglia. Non farci caso.", "{sto}. O ci provo. Oggi le parole mi cadono dalle mani.", "{sto}. Non chiedermi di spiegarti perché: oggi non spiego."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Oddio! Bambini, dentro!", "Uno sparo! Non è un petardo, vero?"],
		"riflesso_rumore": ["Chi c'è? Rispondi, per favore.", "Cos'è stato? Punto interrogativo grosso."],
		"riflesso_caduta": ["Oh! Cos'è caduto?", "Se era la lavagna, piango."],
		"riflesso_a_terra": ["Ehi! Ti sei fatto male?!", "Oddio, è caduto! Piano, non muoverlo!"],
	}
