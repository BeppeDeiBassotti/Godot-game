extends RefCounted
## Le battute in più di Nino per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/nino.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"{chi}! Ciao! Guarda cosa ho trovato!",
			"Ciao {chi}! Sai che ho corso fino a qui?",
			"Oh, {chi}! Ciao! Hai una caramella?",
			"{chi}! Ciao! Indovina cosa ho visto!",
		],
		"tra_saluto_amico": [
			"{chi}! Evviva! Facciamo una gara?",
			"{chi}! Vieni! Ti faccio vedere un posto segreto!",
			"Ciao {chi}! Con te gioco meglio che con tutti. Non dirlo agli altri!",
			"{chi}! Ho un sasso nuovo. È bellissimo!",
		],
		"tra_congedo": [
			"Ciao {chi}! Corro!",
			"Devo andare! La mamma mi chiama!",
			"Ciao ciao! Dopo ti racconto!",
			"Vado, {chi}! Chi arriva ultimo è un asino!",
		],
		"tra_tempo_sereno": [
			"Che sole, {chi}! Vado alla fontana!",
			"Oggi c'è caldo, {chi}! Quasi!",
		],
		"tra_tempo_velato": [
			"Uffa, {chi}, è tutto grigio.",
			"Se piove salto nelle pozzanghere. La mamma non vuole.",
		],
		"tra_tempo_nebbia": [
			"{chi}! Con la nebbia sono un fantasma! Uuuh!",
			"Che nebbia! {chi}, mi vedi? Io ti vedo!",
		],
		"tra_sera": [
			"È già buio, {chi}. Uffa, io volevo giocare ancora.",
			"{chi}, la mamma dice che col buio si torna a casa.",
		],
		"tra_notte": [
			"{chi}! Non riuscivo a dormire. Tu?",
			"È notte, {chi}! Si vedono tutte le stelle!",
		],
		"tra_impegno": [
			"Non posso, {chi}! Adesso ho da fare: {impegno}. Uffa.",
			"Dopo, {chi}! Tra poco ho da fare: {impegno}!",
		],
		"tra_due_parole": [
			"{chi}, lo sai che le formiche non dormono mai? Forse!",
			"Mi dondola un dente! Guarda! Guarda!",
			"Ho saltato tre gradini tutti insieme!",
			"Da grande guido la corriera. O faccio il pirata.",
			"{chi}, quanto fa mille più mille? Io lo so!",
			"Ho dato un nome a un sasso. Si chiama Piero.",
			"Uffa, la mamma dice che le caramelle finiscono. Non è vero!",
			"So fischiare! Senti! ...Aspetta, prima mi veniva.",
			"{chi}, secondo te i pesci bevono?",
			"Mi sono sbucciato il ginocchio e non ho pianto. Quasi!",
		],
	}
