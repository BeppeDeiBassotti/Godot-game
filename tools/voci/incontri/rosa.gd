extends RefCounted
## Le battute in più di Rosa per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/rosa.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"Oh, {chi}! {saluto}, tesoro! Come stai?",
			"{chi}! Fermati un attimo, che non ti vedo mai!",
			"Ciao, {chi}! Hai sentito l'ultima? No? Meglio, te la dico io.",
			"{chi}, tesoro! Che bella cera. Più o meno!",
		],
		"tra_saluto_amico": [
			"{chi}! Gesù Maria, finalmente! Ho una cosa che non sta più nella pelle!",
			"Tesoro! {chi}! Vieni qui, che oggi ho bisogno di te.",
			"Oh, {chi}! Siediti, che ti porto qualcosa. Siediti!",
			"{chi}! Tu sì che mi ascolti. Allora, senti questa.",
		],
		"tra_saluto_coppia": [
			"Eccoti, {chi}! Guarda che ti ho visto, prima. Ti ho visto!",
			"{chi}! Vieni qui. Hai fatto il bravo? Poi mi racconti.",
		],
		"tra_congedo": [
			"Scappo, {chi}! Ho il sugo sul fuoco. Il sugo!",
			"Ciao, tesoro! E se sai qualcosa, prima da me, eh!",
			"Vado, {chi}. L'osteria non si apre da sola. Magari!",
			"Ciao, {chi}! Stasera ti aspetto, non fare storie.",
		],
		"tra_tempo_sereno": [
			"Che sole, {chi}! Oggi stendo le tovaglie. Tutte!",
			"Bella giornata, tesoro! Stasera pienone. Cioè, sei persone.",
		],
		"tra_tempo_velato": [
			"Nuvole, {chi}. Giornata da polenta. Da polenta!",
			"Che grigio, tesoro. Uffa. Mi mette una malinconia.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}! Ho acceso l'insegna a mezzogiorno. A mezzogiorno!",
			"Che nebbia, tesoro. Oggi chi passa non lo riconosco. E mi dispiace!",
		],
		"tra_sera": [
			"Viene sera, {chi}! Corro, che tra poco arrivano.",
			"Buio, tesoro. L'ora buona. Per me, almeno!",
		],
		"tra_notte": [
			"{chi}! A quest'ora! Guarda che ti ho visto. Ti ho visto!",
			"Di notte, {chi}? Io chiudevo. Tu? No, dimmi, dimmi.",
		],
		"tra_impegno": [
			"Dopo, tesoro, dopo! Adesso ho da fare: {impegno}. Ma non scappare!",
			"Non posso, {chi}! Tra poco ho da fare: {impegno}. Uffa!",
		],
		"tra_due_parole": [
			"Mi è rimasto il minestrone, {chi}. Tanto! Tantissimo!",
			"Ho contato le sedie, tesoro. Ne manca una. Una!",
			"Ho cambiato le tovaglie e nessuno ha detto niente. Niente!",
			"Gigi ha lavato i piatti, {chi}. Li ho rilavati io.",
			"Mi è venuta in mente una cosa grossa, tesoro. E poi mi è passata. Uffa!",
			"Un bicchiere sbeccato porta fortuna. Io ne ho dodici, {chi}!",
			"Ho sentito una voce, stamattina. Era la radio. Peccato!",
			"Tesoro, ho i piedi che gridano. Che gridano!",
			"{chi}, gli agnolotti di oggi sono venuti storti. Buoni, ma storti.",
			"Qualcuno ha lasciato una sciarpa all'osteria. Indago io. Indago!",
		],
	}
