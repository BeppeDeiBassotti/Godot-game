extends RefCounted
## Desideri, paure, regali e il grido del panico di Gigi (Fears, Panic, WishTalk, GiftTalk):
## scherza finché può, poi non può più. Si aggiungono a tools/voci/gigi.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Vincere un giovedì, campione. Uno! Ai miei tempi vincevo sempre. Cioè, una volta.", "Un mazzo nuovo e un giovedì fortunato. Il mazzo si compra. Il giovedì, vai a sapere."],
		"desiderio_medio": ["Che la cassa torni. Tutta, al primo colpo, per un mese. Non è una barzelletta. Magari lo fosse.", "Un mese di conti che tornano. La Rosa conterebbe, sorriderebbe, e io dormirei. Eh, bello."],
		"desiderio_no": ["Che qualcuno rida alla mia, campione! Quella della trota la sai?", "Cosa mi farebbe piacere? Una pensione, un'amaca e una suocera muta. Eh eh. No, lascia stare."],
		"confida_paura": ["Le armi, campione. Non le guardo neanche nei film. E le divise. Uno in divisa mi saluta e io comincio a pensare a cosa ho fatto. E qualcosa trovo sempre.", "Ti dico la verità, e non ridere. Se sento uno sparo le gambe vanno da sole. Io resto lì, e loro sono già a casa."],
		"confida_paura_no": ["Di finire le barzellette, campione!", "La Rosa col mattarello. Eh eh. Ma scherzo. Poco."],
		"regalo_sogno": ["Ohé! Nuovo nuovo, ancora con la carta! Giovedì ti dedico la prima mano. Cioè, se vinco. Se perdo la dedico al dottore.", "Un mazzo che il dottore non ha mai visto! Campione, tu mi cambi la vita. O almeno il giovedì."],
		"regalo_odia": ["Un pupazzetto? Per... per chi? Io non ho bambini. Perché, chi dice che ho bambini? Tienilo, tienilo.", "Ma no, cosa me ne faccio. Un giocattolo si dà a un figlio, e io... no. Portalo via, campione."],
		"panico_inizio": ["Ohé! Non è una barzelletta! Giù! Giù tutti!", "Io mi nascondo! Fatelo anche voi, che siamo in tempo!"],
	}
