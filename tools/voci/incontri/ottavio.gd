extends RefCounted
## Le battute in più di Ottavio per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/ottavio.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"{chi}. 'Giorno.",
			"Eh, {chi}. Si cammina.",
			"{chi}. Per te niente, oggi. Meglio così.",
			"'Giorno, {chi}. Otto ti ha sentito prima di me.",
		],
		"tra_saluto_amico": [
			"{chi}. Bene che ci sei.",
			"Oh, {chi}. Fermati. Ginevra chiedeva di te.",
			"{chi}. Ho una cartolina. Non è per te. Ma è bella.",
			"Eh, {chi}. Con te parlo volentieri. Poco, ma volentieri.",
		],
		"tra_saluto_coppia": [
			"{chi}. Ho fatto il giro lungo. Per passare di qui.",
			"Eh. {chi}. Otto scodinzola. Io pure, dentro.",
		],
		"tra_congedo": [
			"Vado, {chi}. La borsa pesa.",
			"Ciao. Ginevra aspetta.",
			"Mh. A domani, {chi}. Stesso giro.",
			"Vado. La posta non cammina da sola.",
		],
		"tra_tempo_sereno": [
			"Sole, {chi}. Si cammina bene.",
			"Bella giornata. Otto corre avanti.",
		],
		"tra_tempo_velato": [
			"Nuvole, {chi}. Metto la cerata sulla borsa.",
			"Cambia. Ginevra l'ha sentito ieri.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Il giro lo faccio a memoria.",
			"Nebbia. Otto va avanti e abbaia. Io seguo.",
		],
		"tra_sera": [
			"Sera, {chi}. Giro finito.",
			"Buio. Si torna. Ginevra ha fame.",
		],
		"tra_notte": [
			"{chi}. Notte. Otto ha sentito qualcosa.",
			"A quest'ora, {chi}. Mh. Non chiedo.",
		],
		"tra_impegno": [
			"Non adesso, {chi}. {impegno}.",
			"Dopo, {chi}. Tra poco ho da fare: {impegno}.",
		],
		"tra_due_parole": [
			"Una lettera senza mittente, {chi}. Capita.",
			"Mh. Ho bucato la borsa. Ci passa giusto una cartolina.",
			"Otto ha seppellito qualcosa. Non chiedo.",
			"Ginevra oggi non mi parla. Avrà ragione.",
			"Ho le scarpe nuove, {chi}. Fanno male. Le vecchie erano amiche.",
			"Trecento gradini al giorno. Li ho contati una volta. Basta.",
			"Solo pubblicità, oggi. La consegno lo stesso.",
			"Un francobollo storto, {chi}. Bello.",
			"Mh. Un cancello che cigola. Lo riconosco a occhi chiusi.",
			"Otto ha paura del gatto. Non dirlo in giro.",
		],
	}
