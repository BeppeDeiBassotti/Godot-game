extends RefCounted
## Le battute in più di Ernesto per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/ernesto.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"{chi}. Cerea.",
			"Oh, {chi}. Sei in giro anche tu, neh.",
			"Mh. {chi}. {saluto}.",
			"{chi}. Come va la baracca?",
		],
		"tra_saluto_amico": [
			"{chi}! Cerea. Fermati un momento, neh.",
			"Oh, {chi}. Bene che ti vedo. Ho un pezzo di legno da mostrarti.",
			"{chi}. Mh. Con te due parole le faccio.",
			"Ecco {chi}. Boja, era ora che passavi.",
		],
		"tra_saluto_coppia": [
			"{chi}. Mh. Ti ho intagliato una cosa. Poi te la do.",
			"Oh, {chi}. Sei qui. Bene. Non farmi dire altro, neh.",
		],
		"tra_congedo": [
			"Vado, {chi}. Ho l'orto.",
			"Mh. Stammi bene, {chi}.",
			"Cerea, {chi}. A l'è ora.",
			"Ci vediamo, neh. Non fare tardi, che gela.",
		],
		"tra_tempo_sereno": [
			"Sole, {chi}. La terra si scalda. Poco, ma si scalda.",
			"Bella giornata, neh. Troppo bella. Non mi fido.",
		],
		"tra_tempo_velato": [
			"Si chiude, {chi}. Ritiro la legna.",
			"Nuvole da nord. Mh. Quelle non scherzano.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Si lavora a memoria, oggi.",
			"Boja, che nebbia. Non vedo la punta dei miei scarponi.",
		],
		"tra_sera": [
			"Viene buio, {chi}. Chiudo le bestie e chiudo io.",
			"Sera, neh. Un'altra è andata.",
		],
		"tra_notte": [
			"{chi}. A quest'ora si dorme. O si tace.",
			"Mh. Notte. Non mi hai visto, {chi}, e io non ho visto te.",
		],
		"tra_impegno": [
			"Dopo, {chi}. Mi tocca: {impegno}.",
			"Non adesso, neh. Tra poco ho da fare: {impegno}.",
		],
		"tra_due_parole": [
			"Ho un'accetta da affilare, {chi}. Taglia come un cucchiaio.",
			"Mh. I corvi oggi stanno zitti.",
			"Una volta la legna durava di più. O eravamo noi, neh.",
			"Ho trovato impronte vicino all'orto. Volpe. Forse.",
			"Il pero non si decide, {chi}. Un anno sì e tre no.",
			"Mh. Mi fa male il ginocchio buono. L'altro è già andato.",
			"Ho finito il manico della pala. Dura più di me, quello.",
			"Boja, i topi mi hanno mangiato le patate da semina.",
			"{chi}, tu la senti la montagna? Scricchiola, certe sere.",
			"Il porco ha più appetito che giudizio, neh.",
		],
	}
