extends RefCounted
## Le battute in più di Chiara per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/chiara.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"{chi}! {saluto}! Che bella sorpresa, no?",
			"Oh, {chi}. Ti vedo bene. Soggetto, verbo, complimento.",
			"Ciao, {chi}! Tutto bene? Dimmi di sì, che oggi ho bisogno di buone notizie.",
			"{chi}! Aspetta, ti saluto come si deve: {saluto}.",
		],
		"tra_saluto_amico": [
			"{chi}! Che bello! Ho finito un romanzo e devo parlarne con qualcuno.",
			"Oh, {chi}! Ti pensavo proprio adesso. Giuro, non è retorica.",
			"{chi}! Vieni, che ti devo leggere una frase. Una sola.",
			"Eccoti, {chi}! Oggi sei la prima cosa bella della giornata, no?",
		],
		"tra_saluto_coppia": [
			"{chi}... ciao. Avevo una frase pronta. Era bella. Non me la ricordo.",
			"Eccoti, {chi}. Ho riletto il tuo biglietto. Tre volte. Va bene, quattro.",
		],
		"tra_congedo": [
			"Vado, {chi}! I temi non si correggono da soli, purtroppo.",
			"A dopo, {chi}. E copriti, che parli già col naso chiuso.",
			"Ciao, {chi}! Punto e a capo.",
			"Scappo, {chi}. Ci vediamo in piazza, no?",
		],
		"tra_tempo_sereno": [
			"Che azzurro, {chi}. Nessun aggettivo gli sta dietro.",
			"Sole, {chi}! Oggi porto i ragazzi a contare le montagne.",
		],
		"tra_tempo_velato": [
			"Nuvoloso, {chi}. Giornata da tè e da romanzi russi.",
			"Che cielo spento, {chi}. Sembra un tema lasciato a metà.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Oggi la valle è una pagina bianca.",
			"Che nebbia, {chi}. Ho perso il filo e anche la strada.",
		],
		"tra_sera": [
			"Già sera, {chi}. E io ho ancora una pila di quaderni così.",
			"Che luce, {chi}, quando scende. La più bella della giornata, no?",
		],
		"tra_notte": [
			"{chi}? Non dormi nemmeno tu? Io leggevo. Poi ho smesso di leggere.",
			"A quest'ora, {chi}? Di notte la valle sembra un'altra frase.",
		],
		"tra_impegno": [
			"Perdonami, {chi}: {impegno}. E sono in ritardo, come sempre.",
			"Dopo, {chi}, promesso. Tra poco ho da fare: {impegno}.",
		],
		"tra_due_parole": [
			"Ho trovato un tema con diciotto virgole di fila, {chi}. Quasi poesia.",
			"Ho finito il gesso, {chi}. Scrivo col dito sulla polvere.",
			"Oggi un verso mi gira in testa e non so più di chi è.",
			"Il mappamondo della scuola ha ancora paesi che non esistono più.",
			"Mi è venuta voglia di rileggere tutto da capo, {chi}. Tutto.",
			"La stufa dell'aula fa più fumo che caldo, no?",
			"Un congiuntivo giusto, stamattina. Uno. Ho quasi applaudito.",
			"{chi}, tu cosa leggevi, a vent'anni? Poi me lo dici.",
			"Ho trovato un fiore secco in un libro. Chissà di chi era.",
			"Certi giorni insegno, {chi}. Certi altri faccio la guardia.",
		],
	}
