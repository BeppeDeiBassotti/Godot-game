extends RefCounted
## Le battute in più di Michele per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/michele.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Ciao.",
			"{chi}. Ciao.",
			"Ah. {chi}.",
			"(fa un cenno)",
		],
		"tra_saluto_amico": [
			"{chi}. Sei tu.",
			"Ciao, {chi}. Vieni a vedere una cosa.",
			"{chi}. Ho trovato un nido.",
			"Oh. {chi}. Bene.",
		],
		"tra_congedo": [
			"Vado.",
			"Ciao, {chi}.",
			"Devo andare. Ciao.",
			"Dopo, {chi}.",
		],
		"tra_tempo_sereno": [
			"Si vede lontano, oggi.",
			"C'è il sole. Le lucertole sono fuori.",
		],
		"tra_tempo_velato": [
			"Nuvole. Le rondini volano basse.",
			"Tra poco piove.",
		],
		"tra_tempo_nebbia": [
			"Nebbia. Si sentono i passi.",
			"Non si vede il bosco.",
		],
		"tra_sera": [
			"Viene buio.",
			"I pipistrelli sono già fuori.",
		],
		"tra_notte": [
			"Di notte è più bello.",
			"Non dire che mi hai visto, {chi}.",
		],
		"tra_impegno": [
			"Non posso, {chi}. {impegno}.",
			"Dopo. Adesso ho da fare: {impegno}.",
		],
		"tra_due_parole": [
			"Una lumaca ha attraversato la strada.",
			"C'era una piuma. L'ho tenuta.",
			"Il formicaio si è spostato, {chi}.",
			"Ho contato le finestre accese.",
			"Il torrente fa un rumore diverso oggi.",
			"Una volpe. Lontano.",
			"I sassi sotto sono bagnati.",
			"L'albero grande scricchiola.",
			"Ho trovato un guscio, {chi}. Vuoto.",
			"Senti? Niente. Ecco, quello.",
		],
	}
