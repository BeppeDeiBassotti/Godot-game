extends RefCounted
## Le battute in più di Gigi per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/gigi.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Ohé, {chi}! Sempre in giro, eh?",
			"{chi}! Fermo lì: ne ho una nuova. Nuova per te.",
			"Oh, {chi}. {saluto}! Che si dice?",
			"Ohé, {chi}. Hai la faccia di chi ha bisogno di ridere.",
		],
		"tra_saluto_amico": [
			"{chi}! Campione! Qua la mano.",
			"Ohé, {chi}! Giusto te. Sai quella dei due cacciatori?",
			"Ecco {chi}! Con te la giornata gira meglio, eh eh.",
			"{chi}! Vieni qua, che ti racconto cos'è successo ieri al banco.",
		],
		"tra_saluto_coppia": [
			"{chi}! Stavo giusto pensando a te. E al sugo. Ma prima a te.",
			"Eccola! Guarda che oggi ho fatto il bravo. Chiedi in giro.",
		],
		"tra_congedo": [
			"Vado, {chi}. I bicchieri non si asciugano da soli.",
			"Ciao, {chi}! La fine te la racconto domani.",
			"Ohé, scappo. Se la Rosa chiede, non mi hai visto.",
			"Stammi bene, {chi}. E ridi, che non costa.",
		],
		"tra_tempo_sereno": [
			"Che sole, {chi}! Oggi ride anche il campanile.",
			"Bella giornata, {chi}. Ai miei tempi con un cielo così si tirava di boccia.",
		],
		"tra_tempo_velato": [
			"Nuvole, {chi}. Giornata da minestra e carte.",
			"Grigio, {chi}. Il cielo ha la faccia della Rosa a fine mese, eh eh.",
		],
		"tra_tempo_nebbia": [
			"Che nebbia, {chi}! Ho detto buongiorno tre volte allo stesso muro.",
			"Nebbia, {chi}. Buona per chi deve dei soldi, eh eh.",
		],
		"tra_sera": [
			"Viene sera, {chi}. Tra poco il banco si riempie. Di tre persone.",
			"Buio, {chi}. L'ora delle carte.",
		],
		"tra_notte": [
			"Ohé, {chi}! A quest'ora? Io non riesco a dormire. Tu che scusa hai?",
			"{chi}, di notte in giro. Non lo dico a nessuno. Cioè, alla Rosa sì.",
		],
		"tra_impegno": [
			"Ohé, {chi}, dopo: {impegno}. Mi aspettano.",
			"Non posso, campione. Tra poco ho da fare: {impegno}. La barzelletta resta in caldo.",
		],
		"tra_due_parole": [
			"Ieri a carte ho vinto, {chi}. Poi ho perso. Ma prima ho vinto.",
			"Sai perché la mucca non gioca a briscola? Eh eh. Te lo dico domani.",
			"Ho rotto un bicchiere, {chi}. Alla Rosa ho detto che era già rotto.",
			"Ai miei tempi, {chi}, la neve arrivava al primo piano. Adesso arriva e si scusa.",
			"La trota della settimana scorsa cresce, {chi}. Ogni volta che la racconto.",
			"Ho una scarpa che fa rumore, senti. Pare che mi applaude, eh eh.",
			"Ho assaggiato il sugo della Rosa. Tre volte, per essere sicuro.",
			"{chi}, tu ce l'hai una barzelletta corta? Le mie sono tutte lunghe.",
			"Stamattina ho spazzato il cortile. Un angolo. Quello che si vede.",
			"Ohé, ieri uno ha pagato il conto. Abbiamo messo la data sul muro.",
		],
	}
