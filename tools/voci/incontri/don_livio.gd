extends RefCounted
## Le battute in più di Don Livio per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/don_livio.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Oh, {chi}. {saluto}. Ehm. Tutto bene, a casa?",
			"{chi}! Pace e bene. Cioè, {saluto}.",
			"Ah, {chi}. Ti vedo bene. Ehm. Meglio di me, senz'altro.",
			"{saluto}, {chi}. Domenica ti aspetto, eh. Senza impegno. Cioè, con impegno.",
		],
		"tra_saluto_amico": [
			"{chi}! Oh, che gioia. Ehm. Dico davvero, non da prete.",
			"Eccoti, {chi}! Ho giusto bisogno di una faccia amica. Cioè, sempre.",
			"{chi}! Vieni, vieni. Ho del caffè in canonica. È vecchio, ma è benedetto.",
			"Oh, {chi}! Deo gratias. Ehm, grazie a Dio. Stavo parlando da solo.",
		],
		"tra_saluto_coppia": [
			"{chi}. Ehm. Buongiorno. Cioè, ciao. Controllavo il muro. Questo muro.",
			"Oh, {chi}. Ehm. Che sorpresa. Non ti aspettavo. Da mezz'ora.",
		],
		"tra_congedo": [
			"Vado, {chi}. Ho il breviario che mi aspetta. Ehm. E un po' di sonno arretrato.",
			"Il Signore ti accompagni, {chi}. Io arrivo fino alla chiesa.",
			"Ciao, {chi}. Ehm. Prega per me, che io prego per tutti e non basta mai.",
			"Allora, {chi}, ti lascio. La chiesa non si apre da sola.",
		],
		"tra_tempo_sereno": [
			"Che cielo, {chi}. Ehm. Oggi si prega meglio, col sole.",
			"Sereno, {chi}. Benedetto sole. Asciuga anche i muri della sacrestia.",
		],
		"tra_tempo_velato": [
			"Si copre, {chi}. Ehm. Il Signore oggi tira le tende.",
			"Cielo chiuso, {chi}. Porto dentro i fiori dell'altare, non si sa mai.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Ehm. Ho suonato la campana per farmi coraggio.",
			"Che nebbia, {chi}. Si vede a un palmo. Come nella fede, certi giorni.",
		],
		"tra_sera": [
			"Viene sera, {chi}. Ehm. L'ora del vespro. E dei pensieri.",
			"Buio, {chi}. Chiudo il portone. Ehm. Con tutti e due i giri.",
		],
		"tra_notte": [
			"{chi}! A quest'ora? Ehm. Io controllavo le candele. Sì, le candele.",
			"Notte, {chi}. Ehm. Chi non dorme ha qualcosa sulla coscienza. Io, per esempio, la gastrite.",
		],
		"tra_impegno": [
			"Ehm, {chi}, perdonami: {impegno}. Non posso mancare proprio io.",
			"Dopo, {chi}, dopo. Tra poco ho da fare: {impegno}, e sono già in ritardo. Ehm. Come sempre.",
		],
		"tra_due_parole": [
			"Ho perso gli occhiali, {chi}. Ehm. Li ho in testa, vero?",
			"Una candela mi è durata tre giorni. Ehm. Non dico miracolo, ma quasi.",
			"Stavo preparando la predica, {chi}. Ho il finale. Mi manca il resto.",
			"I topi mi hanno mangiato il registro dei battesimi. Ehm. Solo la lettera B.",
			"Ho provato l'organo, {chi}. Ehm. Mi scuso con tutti.",
			"Una colomba si è messa in sacrestia. Ehm. È un piccione, ma lascio credere.",
			"Ho dimenticato una cosa, {chi}. Ehm. Se la ricordo, te la dico.",
			"Stamattina ho parlato latino col gatto. Ehm. Ha annuito.",
			"L'acquasantiera era ghiacciata, {chi}. Ho dato una benedizione a secco.",
			"Ehm. Le offerte di domenica: due monete e un bottone.",
		],
	}
