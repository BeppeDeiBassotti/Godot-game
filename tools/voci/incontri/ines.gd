extends RefCounted
## Le battute in più di Ines per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/ines.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Oh, {chi}! {saluto}. Sei di corsa anche tu?",
			"{chi}! Ti vedo bene. Mangi, almeno?",
			"Ciao, {chi}. Che novità ci sono? Io nessuna, come sempre.",
			"{saluto}, {chi}! Guarda che mani, ho appena finito il bucato.",
		],
		"tra_saluto_amico": [
			"{chi}! Oh, meno male. Una faccia amica.",
			"Eccoti, {chi}! Ho fatto la torta. Te ne tengo una fetta, va bene?",
			"{chi}! Fermati due minuti, che ti racconto.",
			"Oh, {chi}! Proprio oggi che avevo voglia di ridere.",
		],
		"tra_saluto_coppia": [
			"Eccoti. Guarda che ti ho visto, eh, che facevi il giro largo.",
			"{chi}. Vieni qui. Hai la sciarpa storta, come sempre.",
		],
		"tra_congedo": [
			"Vado, {chi}. Ho il sugo sul fuoco.",
			"Ciao, {chi}. Passa a trovarmi, che non passi mai.",
			"Scappo, {chi}, che Michele sarà già a casa.",
			"Ci vediamo, {chi}. E mangia, che sei un chiodo.",
		],
		"tra_tempo_sereno": [
			"Che sole, {chi}! Oggi asciuga tutto in un'ora.",
			"Bel tempo, {chi}. Apro le finestre e faccio girare l'aria.",
		],
		"tra_tempo_velato": [
			"Nuvole, {chi}. Il bucato lo stendo in cucina, va'.",
			"Tempo matto, {chi}. Né si lava né si stende.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Ho chiamato Michele tre volte e non lo vedevo a due passi.",
			"Che nebbia, {chi}. Entra nelle ossa e nei panni.",
		],
		"tra_sera": [
			"Viene buio, {chi}. Devo mettere su la cena.",
			"Sera, {chi}. Chissà dov'è Michele, a quest'ora.",
		],
		"tra_notte": [
			"{chi}? A quest'ora? Io prendevo un po' d'aria.",
			"Di notte, {chi}. Hai visto qualcuno, venendo? No, niente. Era per dire.",
		],
		"tra_impegno": [
			"Dopo, {chi}, va bene? Adesso ho da fare: {impegno}.",
			"Non posso, {chi}. Tra poco ho da fare: {impegno}, e chi lo fa se non io?",
		],
		"tra_due_parole": [
			"Ho rammendato gli stessi calzini tre volte, {chi}. Ormai sono solo rammendo.",
			"Ho perso un ditale. Lo ritroverò nella minestra, vedrai.",
			"Le uova oggi sono piccole, {chi}. Le galline protestano.",
			"Ernesto ha aggiustato la porta. Adesso non si apre più.",
			"Sono stufa di patate, {chi}. Ma ho solo patate.",
			"Mi canta in testa una canzone e non so più le parole.",
			"Ho lavato i vetri, {chi}. Adesso si vede quanto è sporco fuori.",
			"Ho provato una ricetta nuova. L'ha mangiata il maiale. Contento, lui.",
			"Certe volte mi siedo un minuto, {chi}. E poi mi alzo, va bene.",
			"La marmellata non si è rappresa. La chiamo sciroppo.",
		],
	}
