extends RefCounted
## Le battute in più di Giulia per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/giulia.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Ehi, {chi}! Tutto ok?",
			"Oh, {chi}! Ciao. Scusa, stavo cercando una tacca di segnale.",
			"{chi}! Ciao! Tipo, che ci fai qui?",
			"Ciao, {chi}. Aspetta, salvo e ti ascolto.",
		],
		"tra_saluto_amico": [
			"{chi}! Finalmente. Ho bisogno di parlare con un essere umano.",
			"Ehi, {chi}! Guarda che foto ho fatto stamattina.",
			"{chi}! Tipo, mi leggi nel pensiero. Ti stavo per cercare.",
			"Ciao, {chi}! Siediti, dai. Cinque minuti. Ok, dieci.",
		],
		"tra_saluto_coppia": [
			"Ehi, {chi}. Tipo, ti aspettavo. Ma con calma, eh.",
			"{chi}! Ok, non ridere: sono contenta di vederti.",
		],
		"tra_congedo": [
			"Vado, {chi}. Ho una consegna. Tipo, ieri.",
			"Ok, {chi}, scappo. Ci becchiamo in piazza.",
			"Ciao, {chi}! Se trovi segnale, dimmi dove.",
			"A dopo, {chi}. Cioè, a quando capita.",
		],
		"tra_tempo_sereno": [
			"Che cielo, {chi}. A Milano uno così non esiste.",
			"Sole! {chi}, oggi lavoro fuori. Cioè, ci provo.",
		],
		"tra_tempo_velato": [
			"Nuvoloso, {chi}. Tipo filtro triste.",
			"Coperto, {chi}. Giornata da felpa e cuffie.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Zero segnale e zero visibilità. Top.",
			"Che nebbia, {chi}. Tipo, ho paura del mio stesso portatile.",
		],
		"tra_sera": [
			"Già buio, {chi}. E io non ho combinato niente, tipo.",
			"Sera, {chi}. Qui alle sei è già notte fonda, cioè.",
		],
		"tra_notte": [
			"{chi}! Ok, mi hai fatto prendere un colpo.",
			"Anche tu in giro, {chi}? Io non dormo. Troppo silenzio, tipo.",
		],
		"tra_impegno": [
			"Dopo, {chi}, giuro: {impegno}. Sono già in ritardo.",
			"Non riesco, {chi}. Tra poco ho da fare: {impegno}. Ci aggiorniamo!",
		],
		"tra_due_parole": [
			"Una tacca, {chi}! Ah, no. Sparita.",
			"Mi si è aggiornato il portatile. Tipo, quattro ore. Quattro.",
			"Ho fatto cento foto al campanile. È venuto bene in una.",
			"Sono qui da un pezzo, {chi}, e ancora mi sveglia il gallo. Cioè, perché?",
			"Ho provato a ordinare una pizza. Hanno riso, tipo.",
			"Un cliente vuole il logo più grande, {chi}. Ma più piccolo.",
			"Ho parlato in videochiamata con la faccia bloccata. Meglio così, forse.",
			"Tipo, oggi ho guardato le montagne un'ora. Non so se conta come lavoro.",
			"Ho il caricatore che funziona solo se lo tieni piegato così.",
			"{chi}, tu quanto ci hai messo ad abituarti al silenzio?",
		],
	}
