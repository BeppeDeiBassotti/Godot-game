extends RefCounted
## Le battute degli stati d'animo di Ernesto: paura, fretta, scosso, giù di morale, rancore
## e giornate buone. Si aggiungono a tools/voci/ernesto.gd (tools/build_voices.gd).
## Nel panico non scappa: resta un attimo di pietra, poi fa muro davanti a casa.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato. Io vado dai miei. E <<Lei|tu>> non <<mi venga|venirmi>> dietro, neh.", "Fucilate. Boja. Dentro, Ines! Dentro, ho detto!"],
		"tira_dritto_morti": ["C'è un morto per terra. Ne ho visti, sotto. Sopra fa più brutto. <<Mi lasci|Lasciami>> passare.", "Un cristiano a terra, e <<Lei vuole|tu vuoi>> parlare. No. Michele! Dov'è il bambino?"],
		"tira_dritto_zombie": ["Quella roba è scesa in paese. Vado a prendere l'accetta. <<Si tolga|Togliti>>.", "Non è un cristiano, quello. A casa, neh. Tutti a casa."],
		"tira_dritto_terrore": ["Non adesso. Boja, non adesso.", "<<Mi lasci|Lasciami>> andare. Ho la casa da guardare."],
		"tira_dritto_rivede": ["Indietro. Un altro passo e l'accetta la uso per quello che non è legna.", "Via. Via, che qui non c'è niente per te."],
		"rivede_colpevole": ["È tornato! Ines, dentro! Chiudi e non aprire a nessuno!", "Eccolo lì. Dentro tutti, neh! A quello ci penso io."],
		"tira_dritto_fretta": ["Dopo. Adesso no: {motivo}.", "Ho da fare, neh: {motivo}. Le chiacchiere aspettano, il resto no."],
		"tira_dritto_soccorso": ["C'è uno a terra. <<Si levi|Levati>>, che sotto si impara a correre per questo.", "Largo! Un uomo a terra non si lascia. Mai."],
		"tira_dritto_denuncia": ["Vado dall'appuntato. Per una volta serve a qualcosa.", "C'è da avvertire quello in divisa. Dopo, neh."],
		"porta_terrore": ["Non apro. Dietro questa porta c'è la mia famiglia e davanti ci sono io. Via.", "Chi bussa adesso non è un amico. <<Vada|Vai>> via, boja!"],
		"scappa_dal_dialogo": ["Basta parole. Vado a casa. Subito.", "Zitto. Hai sentito? Io vado dai miei."],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}. Poche parole, oggi. Ho ancora l'orecchio teso.", "Mh. {saluto}. <<Guardi|Guarda>> le mani: neanche in miniera mi tremavano così.", "Ah, <<è Lei|sei tu>>. Dopo quello che è successo guardo due volte chi arriva."],
		"come_va@scosso": ["Come va. In piedi. Ma stanotte tengo l'accetta vicino al letto.", "Ho visto franare una galleria e ho dormito lo stesso. Stavolta no, neh."],
		"chiacchiera@scosso": ["Non è giornata da chiacchiere. Si sta in casa e si conta chi c'è.", "Sotto terra il pericolo lo senti arrivare: scricchiola. Qui sopra no. È peggio."],
		"congedo@scosso": ["<<Vada|Vai>>. E a casa presto, neh. Non è aria."],

		# giù di morale
		"saluto@bassa": ["Mh. {saluto}. Se <<ha|hai>> fretta, meglio.", "{saluto}. Oggi il legno non viene e la gente nemmeno. <<Dica|Di'>>.", "Cosa c'è. [[Corto, neh|In due parole]]."],
		"come_va@bassa": ["Male. E a dirlo non migliora.", "Come un ceppo storto: non lo raddrizzi, lo bruci.", "Va che ho settantaquattro anni e oggi li sento tutti. Boja."],
		"congedo@bassa": ["Sì. <<Vada|Vai>>.", "Mh. La porta è quella.", "Alla prossima. Se ne ho voglia."],

		# con chi gli ha fatto un torto
		"saluto@nemico": ["<<Lei|Tu>>. Qui non <<ha|hai>> niente da prendere.", "Mh. Ancora in giro. Io non dimentico, neh.", "Niente saluti. <<Dica|Di'>> cosa <<vuole|vuoi>> e poi la strada."],
		"come_va@nemico": ["A <<Lei|te>> non lo dico.", "Andava meglio prima che <<arrivasse Lei|arrivassi tu>>.", "Va che ho la memoria buona. Basta così."],
		"congedo@nemico": ["Ecco. Bravo. Cammina.", "E non <<passi|passare>> più davanti a casa mia.", "Via. E piano con le mani, in questo paese."],

		# giornate buone
		"saluto@alta": ["Cerea, cerea! Oggi il legno si taglia da solo. <<Venga|Vieni>> qua.", "{saluto}! <<Ha|Hai>> sentito che aria? Giornata da grappino, neh.", "Oh, <<guardi|guarda>> chi c'è. {saluto}. Oggi non mordo."],
		"chiacchiera@alta": ["Stamattina fischiavo. L'Ines ha chiesto se stavo male.", "Giornata buona. Il camoscio che intaglio ha perfino le orecchie dritte."],
		"come_va@alta": ["Bene, boja. E non lo dico spesso.", "Va che oggi le ginocchia non le sento. Segno buono o segno brutto, vedremo."],
		"congedo@alta": ["Cerea. E <<passi|passa>> stasera, che un goccio c'è.", "<<Vada|Vai>>, <<vada|vai>>. Ma <<torni|torna>>, neh."],

		# compagne delle battute che avevano una sola variante per lo stato
		"accusa_offeso@nemico": ["Proprio <<Lei|tu>>. Con quello che <<ha|hai>> fatto. <<Si guardi|Guardati>> le mani, prima delle mie."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Boja! Chi spara?", "Fucilata. Vicina."],
		"riflesso_rumore": ["Chi c'è, neh?", "Mh. Cos'era?"],
		"riflesso_caduta": ["Cos'è cascato?", "Boja, che botto."],
		"riflesso_a_terra": ["Oh! Su, su! Ti sei fatto male?", "Boja! È andato giù!"],
	}
