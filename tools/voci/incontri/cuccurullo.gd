extends RefCounted
## Le battute in più di Cuccurullo per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/cuccurullo.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"{chi}. {saluto}. Niente da segnalare?",
			"Uè, {chi}. Cioè: {saluto}. Mi è scappato.",
			"{saluto}, {chi}. Si circola, si circola. Scherzo.",
			"{chi}. La vedo in regola. Lo metto a verbale.",
		],
		"tra_saluto_amico": [
			"{chi}! Uè! Con Lei tolgo pure il berretto.",
			"Oh, {chi}! Che piacere. Oggi niente verbali, solo due chiacchiere.",
			"{chi}! Venga, Le racconto di mammà. Ha telefonato pure ieri.",
			"Eccola, {chi}! Finalmente una faccia amica. Qui salutano tutti da lontano.",
		],
		"tra_saluto_coppia": [
			"{chi}. Si dà atto che sono contento. Molto.",
			"Eccola, {chi}. Ho fatto la ronda due volte, per passare di qua.",
		],
		"tra_congedo": [
			"Stia bene, {chi}. E chiuda la porta, la sera.",
			"La lascio, {chi}. Il giro non si fa da solo.",
			"Arrivederci, {chi}. Qualunque cosa, un fischio.",
			"Vado, {chi}. Se vede qualcosa di strano, non faccia l'eroe: chiami.",
		],
		"tra_tempo_sereno": [
			"Sole, {chi}. Però freddo. Qui pure il sole è in servizio ridotto.",
			"Bella giornata, {chi}. Quasi quasi sembra marzo a casa mia.",
		],
		"tra_tempo_velato": [
			"Nuvole, {chi}. Quassù il cielo fa come gli pare, senza permesso.",
			"Coperto, {chi}. Mammà dice che devo mettere la maglia di lana. Ha ragione.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Ronda a orecchio, oggi.",
			"Che nebbia, {chi}. Ho fermato un cespuglio. Era in regola.",
		],
		"tra_sera": [
			"Si fa sera, {chi}. Giro di controllo e poi la minestra.",
			"Buio, {chi}. A quest'ora al paese mio si esce. Qui si rientra.",
		],
		"tra_notte": [
			"{chi}. A quest'ora. Si dà atto. Tutto a posto?",
			"Di notte, {chi}? Vada a casa, faccia il piacere. Qua ci penso io.",
		],
		"tra_impegno": [
			"Con permesso, {chi}: {impegno}. Orario di servizio.",
			"Un'altra volta, {chi}. Tra poco ho da fare: {impegno}, e io sono puntuale.",
		],
		"tra_due_parole": [
			"Mammà mi ha spedito i taralli, {chi}. Sono arrivati in polvere.",
			"Oggi zero denunce. Si dà atto. Ieri pure.",
			"Ho lucidato gli stivali, {chi}. Dieci minuti e sono di nuovo fango.",
			"Il caffè della macchinetta è un reato, {chi}. Ma non ho il modulo.",
			"Ho sentito un rumore, prima. Era il mio stomaco. Caso chiuso.",
			"Uè, {chi}, ma quassù la primavera è prevista?",
			"Ho riempito un verbale per sbaglio. Adesso devo trovare il fatto.",
			"La radio della caserma prende solo una stazione. Liscio.",
			"Mi sono scottato la lingua col ragù, {chi}. Ne valeva la pena.",
			"Il freddo mi entra pure nella pistola d'ordinanza, {chi}.",
		],
	}
