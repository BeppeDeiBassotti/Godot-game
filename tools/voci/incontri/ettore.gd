extends RefCounted
## Le battute in più di Ettore per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/ettore.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"{chi}. {saluto}. Ha una bella cera. Sospetta.",
			"Oh, {chi}. Mh. Quella tosse l'ha poi curata?",
			"{saluto}, {chi}. Non si avvicini troppo, che ho un principio di qualcosa.",
			"{chi}. Come va lo stomaco? Il mio, male, grazie.",
		],
		"tra_saluto_amico": [
			"{chi}! Mh. Lei mi fa bene come un ricostituente.",
			"Oh, {chi}! Venga, Le racconto il mio ultimo sintomo. È interessante.",
			"{chi}! Finalmente uno che sta in piedi da solo.",
			"Eccola, {chi}. Mh. A Lei la mano la do. Poi me la lavo, ma la do.",
		],
		"tra_saluto_coppia": [
			"{chi}. Mh. Il cuore mi fa un battito in più. Non è clinico.",
			"Eccola, {chi}. Oggi mi sento quasi bene. Sarà Lei.",
		],
		"tra_congedo": [
			"Vado, {chi}. Ho l'ambulatorio. E un dolore qui.",
			"Si riguardi, {chi}. Glielo dico da medico e da malato.",
			"La lascio, {chi}. Niente correnti d'aria, mi raccomando.",
			"Arrivederci, {chi}. Dorma otto ore. Io non ci riesco, ma Lei ci provi.",
		],
		"tra_tempo_sereno": [
			"Sole, {chi}. Vitamina D. Gratis, per ora.",
			"Bel tempo, {chi}. Aria secca: buona per i bronchi, pessima per la gola.",
		],
		"tra_tempo_velato": [
			"Nuvoloso, {chi}. Tempo da cervicale.",
			"Cambia il tempo, {chi}. Domani ho la sala d'aspetto piena. Cioè, tre persone.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Umidità al cento per cento. Le ossa ringraziano.",
			"Che nebbia, {chi}. Respiri col naso. Mh. Meglio se non respira.",
		],
		"tra_sera": [
			"Si fa buio, {chi}. Di sera la febbre sale. La mia, almeno.",
			"Sera, {chi}. Cena leggera, mi raccomando. Brodo.",
		],
		"tra_notte": [
			"{chi}, a quest'ora? Insonnia? Siamo in due.",
			"Di notte, {chi}? L'aria fredda fa male. Io sono fuori per un consulto. Mio.",
		],
		"tra_impegno": [
			"Mi scusi, {chi}: {impegno}. Il dovere, mh, prima dei dolori.",
			"Un'altra volta, {chi}. Tra poco ho da fare: {impegno}.",
		],
		"tra_due_parole": [
			"Mi sono misurato la pressione quattro volte, {chi}. Quattro numeri diversi.",
			"Mh. Ho una palpebra che trema. Da martedì.",
			"Ho finito lo sciroppo, {chi}. Lo avevo preso io.",
			"Stamattina respiravo benissimo. Mi sono preoccupato.",
			"Mh. Questo neo ieri non c'era. O era una briciola.",
			"Ho letto di una malattia rarissima, {chi}. Ho già due sintomi.",
			"Lo stetoscopio è gelato, {chi}. Me ne lamento io per primo.",
			"Mh. Starnutisco solo in piazza. È significativo.",
			"Ho dormito tre ore, {chi}. Le altre le ho passate a contarle.",
			"La minestra di ieri mi parla ancora. Mh.",
		],
	}
