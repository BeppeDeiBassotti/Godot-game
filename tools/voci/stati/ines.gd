extends RefCounted
## Le battute degli stati d'animo di Ines: paura, fretta, scossa, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/ines.gd (tools/build_voices.gd).
## Nel panico prima recupera Michele, poi si chiude a doppia mandata.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato! Michele! Michele, a casa, subito!", "Madonna santa, gli spari! Non adesso, devo trovare il bambino!"],
		"tira_dritto_morti": ["C'è un morto, Madonna santa, un morto! Fammi passare!", "Non guardare, non guardare... io vado a casa, e tu fai lo stesso!"],
		"tira_dritto_zombie": ["Ce n'è uno in paese! Michele! Dentro, dentro!", "Via, via, via! Quello cammina e non è vivo, Madonna santa!"],
		"tira_dritto_terrore": ["Non adesso, non adesso! Devo andare a casa!", "Madonna santa, Madonna santa... lasciami passare!"],
		"tira_dritto_rivede": ["Non mi toccare! Non ti avvicinare, che urlo!", "Stai lontano da me e da mio figlio! Lontano!"],
		"rivede_colpevole": ["È tornato! Michele, in casa! Ernesto! Ernesto!", "Eccolo! È lui! Chiudete tutto, Madonna santa!"],
		"tira_dritto_fretta": ["Non posso, scusa: {motivo}! Dopo!", "Di corsa, sono: {motivo}. Passa più tardi, eh!"],
		"tira_dritto_soccorso": ["C'è uno per terra! Spostati, che ogni minuto conta!", "Lasciami passare! C'è da tirare su un cristiano!"],
		"tira_dritto_denuncia": ["Devo correre dall'appuntato! Fammi passare!", "L'appuntato, dov'è l'appuntato? Non adesso, non adesso!"],
		"porta_terrore": ["Non apro! Ho messo le due mandate e il catenaccio! Vattene!", "Chi è? No, non lo voglio sapere! Via da questa porta!"],
		"scappa_dal_dialogo": ["Basta, basta! Devo prendere Michele!", "Madonna santa... no, io vado. Vado!"],

		# scossa: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}... scusa, ho ancora il cuore in gola.", "Ah, sei tu. Madonna santa, salto per niente, oggi.", "{saluto}. Parla piano, che ho i nervi a fior di pelle."],
		"come_va@scosso": ["Come vuoi che vada. Ho pulito la cucina tre volte per non pensarci.", "Tremo ancora. Guarda: non infilo neanche l'ago."],
		"chiacchiera@scosso": ["Oggi Michele non lo perdo di vista un minuto. Neanche mezzo.", "A Genova di paura ne ho avuta. Credevo di averla lasciata là."],
		"congedo@scosso": ["Vai, vai. E guardati intorno, per carità."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Non è giornata, te lo dico subito.", "Ah. {saluto}. Ho le mani nei panni e la testa altrove.", "Eh, {saluto}. [[Dimmi, ma in fretta|Cosa c'è, su]]."],
		"come_va@bassa": ["Va che pulisco. Quando pulisco così, non chiedere.", "Male, va. Ma i panni si lavano lo stesso.", "Lasciamo stare. Oggi non si ride, Madonna santa."],
		"congedo@bassa": ["Sì, ciao. Scusa, eh. Oggi sono storta.", "Vai pure. Io ho da sfregare.", "Ciao. Chiudi il cancello, per piacere."],

		# con chi le ha fatto un torto
		"saluto@nemico": ["Tu. Hai un bel coraggio a farti vedere.", "Niente saluti, bello. Io le cose me le ricordo.", "Ah, eccolo. Di' quello che devi e gira al largo."],
		"come_va@nemico": ["Andava bene finché non ti ho visto.", "A te cosa importa? Non siamo in confidenza, noi due.", "Va che ho la lingua lunga e oggi la tengo ferma. Ringrazia."],
		"congedo@nemico": ["Ecco, bravo. Fuori dai piedi.", "Vai, vai. E gira largo da casa mia.", "Ciao. E non salutarmi Michele."],

		# giornate buone
		"saluto@alta": ["{saluto}, caro! Senti che profumo? Ho fatto troppo sugo, come sempre.", "Oh, {saluto}! Oggi canto, e se stono pazienza.", "{saluto}! Che bella giornata, Madonna santa. Vieni, vieni."],
		"chiacchiera@alta": ["Stamattina cantavo e Michele mi ha guardata. Quasi sorrideva. Quasi!", "Ho cucinato per sei e siamo in tre. Ti porto un piatto, guai se dici di no.", "Oggi perfino Ernesto ha detto 'buono'. Una parola intera!"],
		"come_va@alta": ["Benissimo! Oggi la casa profuma e nessuno brontola.", "Bene, bene! Guarda che cielo. Quasi quasi sembra mare."],
		"congedo@alta": ["Ciao, caro! E passa a mangiare, che ce n'è.", "Vai, vai! E copriti, che l'aria inganna."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Madonna santa! Michele!", "Uno sparo! Dov'è il bambino?"],
		"riflesso_rumore": ["Chi è? Ernesto, sei tu?", "Madonna, cos'è stato?"],
		"riflesso_caduta": ["Cos'è caduto? Non in cucina, spero.", "Oh! Cos'era?"],
		"riflesso_a_terra": ["Oddio! Ti sei fatto male?", "Madonna santa, è caduto!"],
	}
