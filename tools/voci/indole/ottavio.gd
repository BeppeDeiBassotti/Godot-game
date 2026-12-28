extends RefCounted
## Desideri, paure, regali e il grido del panico di Ottavio (Fears, Panic, WishTalk, GiftTalk):
## una frase, una pausa, il nome di Ginevra. Si aggiungono a tools/voci/ottavio.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Che Ginevra mangi. Le mele le mangia. Le carote anche. Il fieno lo guarda.", "Una mela. Per lei. Quando mastica fa un rumore che mi calma."],
		"desiderio_medio": ["Che Ernesto mi dica: entra. Gli porto la posta da anni. Fino alla porta. Dentro c'è odore di minestra.", "Un invito. Da Ernesto. Una sedia in più non costa. Ma non si chiede."],
		"desiderio_no": ["Mh. Che non piova sulla posta.", "Niente. Ginevra dice niente."],
		"confida_paura": ["Il fuoco. Anche nel camino degli altri. Guardo e torno indietro. Poi Otto mi tira la manica.", "Le fiamme. Non chiedere. Una volta ho guardato troppo a lungo."],
		"confida_paura_no": ["No.", "Chiedi a Ginevra. Lei non te lo dice."],
		"regalo_sogno": ["Per Ginevra. ...Hai pensato a lei. Nessuno pensa a lei.", "Mangia. Guarda, mangia. Grazie. Da tutti e due."],
		"regalo_odia": ["No. Toglila. Toglila dalle mani.", "Quella no. Via. Non la tocco."],
		"panico_inizio": ["Ginevra. Dietro di me. Otto, qui.", "Alla stalla. Prima le bestie. Poi io."],
		"paura_fuoco": ["Spegni. ...Spegni.", "No. La fiamma no. Ginevra, non guardare."],
	}
