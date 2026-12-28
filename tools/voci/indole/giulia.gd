extends RefCounted
## Desideri, paure, regali e il grido del panico di Giulia (Fears, Panic, WishTalk, GiftTalk):
## ironia davanti, il resto dietro. Si aggiungono a tools/voci/giulia.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Un capitolo al giorno. Cioè, un foglio. Ok, una riga che non faccia schifo. Mi basta quella.", "Carta, penna e una mattina senza cancellare tutto. Tipo un miracolo, ma piccolo."],
		"desiderio_medio": ["Una buona notizia. Da una persona che non sta qui. No, non me la racconto addosso, è che... aspetto una telefonata, ecco.", "Che il telefono suoni e che, per una volta, sia una cosa bella. Cioè. Lascia stare. È complicato."],
		"desiderio_no": ["Un cappuccino con la schiuma e il wifi. Next question.", "Boh, tipo, che non mi facciano domande? Ironia della sorte."],
		"confida_paura": ["Le biciclette. Ridi pure. Tutti ridono. Io quando ne sento una frenare devo sedermi.", "Le bici, ok? E non chiedermi perché, che divento antipatica. Più del solito."],
		"confida_paura_no": ["Della tesi. Prossima.", "Paura io? Ho vissuto a Milano, dai."],
		"regalo_sogno": ["Per scrivere? Per me? Ok, adesso non ho più scuse. Ti odio. Grazie.", "No, cioè, wow. Stasera il capitolo lo finisco davvero. Se fa schifo è colpa tua."],
		"regalo_odia": ["No. Portala via. Non... portala via e basta.", "Ma che ti è venuto in mente? No. No, no. Non la voglio neanche vicino."],
		"panico_inizio": ["No no no! Via! Io devo andare via!", "Scappate! Non state lì a guardare, scappate!"],
		"paura_biciclette": ["Quella... la puoi mettere via? Per favore. Dietro qualcosa. Dove non la vedo.", "Non venire avanti con quella. Ti giuro, non venire avanti."],
	}
