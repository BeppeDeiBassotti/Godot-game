extends RefCounted
## Desideri, paure, regali e il grido del panico di Toni (Fears, Panic, WishTalk, GiftTalk):
## proverbi e pause, le bestie prima dei cristiani. Si aggiungono a tools/voci/toni.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Un campanaccio per la Bianchina. Il suo non canta più. E una capra che non si sente è una capra persa.", "Mh. Un campanaccio nuovo. Quello vecchio l'ha fatto mio padre. Anche lui, ormai, si sente poco."],
		"desiderio_medio": ["Una lettera. Da chiunque. Anche sbagliata. Tanto la leggo lo stesso.", "Che il postino salga con qualcosa per me. Tre anni che sale e scuote la testa. Chi aspetta non è mai solo, dicono. Dicono."],
		"desiderio_no": ["Mh. Erba e sole. Il resto è roba da valle.", "Chi racconta la fame non mangia prima."],
		"confida_paura": ["Il bosco, di notte. Non le bestie. Quello che le bestie sentono. Quando la Bianchina gira le orecchie e non c'è vento, io chiudo.", "Le luci lassù, tra i larici. Vanno piano e non fanno rumore. Il lupo almeno lo capisci."],
		"confida_paura_no": ["Mh. Del dente che non fa più male.", "La paura guarda chi la guarda. Io guardo le capre."],
		"regalo_sogno": ["Senti che voce. Senti. La Bianchina con questo la sentono fino in Francia. ...Dio te lo renda.", "Bronzo buono. Mh. Uno così non lo compravo da quando eravamo in due."],
		"regalo_odia": ["No. Quella roba no. Riportala dov'era.", "Mh. Certe cose si lasciano dove stanno. Portala via, e non chiedere."],
		"panico_inizio": ["Bianchina! In baita! Muoversi!", "Dentro le bestie! Poi noi! Via!"],
	}
