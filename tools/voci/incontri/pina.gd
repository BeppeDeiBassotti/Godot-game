extends RefCounted
## Le battute in più di Pina per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/pina.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Oh, {chi}! {saluto}. Tutto bene?",
			"{chi}! Guarda chi si vede. Ecco.",
			"{saluto}, {chi}. È arrivato il formaggio buono, per dire.",
			"Ciao, {chi}. Hai una faccia stanca, eh. Ecco, l'ho detto.",
		],
		"tra_saluto_amico": [
			"{chi}! Oh, che bello. Fermati, che ti devo dire una cosa.",
			"Eccoti, {chi}! Ti ho messo via il pane come piace a te.",
			"{chi}! Proprio oggi che avevo bisogno di due chiacchiere.",
			"Oh, {chi}! Vieni, vieni. Per te il banco è sempre aperto, ecco.",
		],
		"tra_saluto_coppia": [
			"Eccoti, {chi}. Ho chiuso cinque minuti prima. Per dire.",
			"{chi}. Oh. Ti ho tenuto da parte il meglio, ecco.",
		],
		"tra_congedo": [
			"Vado, {chi}. Ho la cassa da chiudere.",
			"Ciao, {chi}. Passa domani, che arriva la roba fresca.",
			"Scappo, {chi}. Nino sarà già lì che mi cerca.",
			"Ci vediamo, {chi}. E ricordati il latte, ecco.",
		],
		"tra_tempo_sereno": [
			"Bel sole, {chi}. Oggi la gente esce e compra.",
			"Che giornata, {chi}. Ho lavato la vetrina, guarda come brilla.",
		],
		"tra_tempo_velato": [
			"Nuvole, {chi}. Ritiro le cassette, per dire.",
			"Tempo incerto, {chi}. La gente non sa cosa comprare.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Il pane arriva tardi, vedrai.",
			"Che nebbia, {chi}. Ho acceso la luce in negozio alle dieci del mattino.",
		],
		"tra_sera": [
			"Viene sera, {chi}. Tiro giù la serranda e via.",
			"Buio, {chi}. Oggi in cassa poco. Ecco.",
		],
		"tra_notte": [
			"{chi}! A quest'ora? Io ho sentito un rumore e sono uscita.",
			"Di notte, {chi}? Guarda che domani lo so io e basta. Ecco.",
		],
		"tra_impegno": [
			"Dopo, {chi}. Adesso ho da fare: {impegno}, ecco.",
			"Non posso, {chi}. Tra poco ho da fare: {impegno}, e chi mi sostituisce?",
		],
		"tra_due_parole": [
			"Mi mancano due mele, {chi}. Le ho contate. Ecco.",
			"La bilancia segna due grammi in più. O in meno, per dire.",
			"Ho finito lo zucchero, {chi}. Lo dico a te, ma lo sapranno tutti.",
			"Nino ha mangiato le figurine. Cioè, le caramelle delle figurine. Spero.",
			"Ho trovato una moneta sotto il banco. Straniera, ecco.",
			"Ho spostato i barattoli, {chi}. Nessuno se n'è accorto. Nessuno.",
			"Mi hanno chiesto del caviale, una volta. Per dire.",
			"La vetrina la guardano tutti, {chi}. Entrare è un'altra cosa.",
			"Ho rifatto i conti tre volte. Tornano la seconda. Ecco.",
			"Il campanello della porta suona da solo, certe volte.",
		],
	}
