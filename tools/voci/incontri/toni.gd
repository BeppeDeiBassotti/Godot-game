extends RefCounted
## Le battute in più di Tóni per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/toni.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Bundì, {chi}.",
			"Oh, {chi}. Mh. Sei in giro.",
			"{chi}. Mh. Tutto bene, giù?",
			"Ehi, {chi}. Bianchina, saluta.",
		],
		"tra_saluto_amico": [
			"{chi}! Mh. Bene. Fermati.",
			"Oh, {chi}. Ti ho messo via un pezzo di toma. Buono.",
			"{chi}! Sei l'unica faccia che scendo a vedere volentieri.",
			"Bundì, {chi}! Mh. Bianchina ti ha riconosciuto prima di me.",
		],
		"tra_saluto_coppia": [
			"{chi}. Mh. Sono sceso apposta.",
			"Oh, {chi}. Ti ho portato dei fiori. Li ha mezzi mangiati la capra.",
		],
		"tra_congedo": [
			"Vado, {chi}. C'è da mungere.",
			"Mh. Torno su. Stammi bene.",
			"Ciao, {chi}. Quassù non aspetta nessuno, ma le bestie sì.",
			"Mh. A presto, {chi}. Se sali, porta il sale.",
		],
		"tra_tempo_sereno": [
			"Sole, {chi}. Le bestie stanno fuori fino a tardi.",
			"Mh. Bel cielo. Lassù si vede tutto il mondo.",
		],
		"tra_tempo_velato": [
			"Nuvole, {chi}. Mh. Le capre sono nervose.",
			"Coperto. Il vento ha girato. Acqua.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Conto le bestie col campanaccio.",
			"Mh. Nebbia. Oggi il pascolo non c'è. C'è solo il bianco.",
		],
		"tra_sera": [
			"Viene buio, {chi}. Devo salire.",
			"Mh. Sera. Le bestie sono già alla porta.",
		],
		"tra_notte": [
			"{chi}. Di notte. Mh. Hai sentito anche tu?",
			"A quest'ora, {chi}. Io guardo le bestie. Tu torna giù.",
		],
		"tra_impegno": [
			"Dopo, {chi}. Adesso ho da fare: {impegno}.",
			"Mh. Non posso, {chi}. Tra poco ho da fare: {impegno}.",
		],
		"tra_due_parole": [
			"Mh. Una capra ha imparato ad aprire il cancello.",
			"Bianchina ha mangiato un guanto. L'altro lo tengo in tasca.",
			"La toma nuova riposa, {chi}. Più di me.",
			"Mh. Ho sentito un campanaccio che non è dei miei.",
			"Mi si è rotto il bastone buono, {chi}. Ne cerco un altro. Ci vuole tempo.",
			"Lassù è una settimana che non parlo. Mh. Si sta bene.",
			"Il cane dorme e le capre fanno la guardia. Mh. Va così.",
			"Ho perso il coltello nel fieno, {chi}. Lo trova una bestia prima di me.",
			"Mh. Il latte oggi sa di timo.",
			"Boh. In piazza c'è troppa gente. Siamo in tre.",
		],
	}
