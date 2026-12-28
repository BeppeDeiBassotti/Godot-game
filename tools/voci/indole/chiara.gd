extends RefCounted
## Desideri, paure, regali e il grido del panico di Chiara (Fears, Panic, WishTalk, GiftTalk):
## corregge anche quando trema. Si aggiungono a tools/voci/chiara.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Una lettera che aspetto da mesi. E nell'attesa un libro nuovo: i miei li so così bene che ormai li correggo.", "Qualcosa da leggere che non abbia già letto due volte. E che arrivasse la posta. Congiuntivo di speranza."],
		"desiderio_medio": ["Rimettere a posto la scuola. L'armadio, i conti, tutto. Vorrei poter dire: ecco, non manca più niente.", "Che a giugno la scuola fosse in ordine. In tutto. Non chiedermi cosa intendo per tutto, per favore."],
		"desiderio_no": ["Che nessuno scrivesse 'qual è' con l'apostrofo. Sarebbe già molto.", "Un desiderio? Te lo do come tema: due colonne, entro lunedì. Comincia tu."],
		"confida_paura": ["Una faccia che non conosco, in piazza, di notte. Sotto il lampione, ferma. È sempre qualcuno che aspetta la corriera. Quasi sempre.", "Il buio quando torno a casa. Conto i passi come i bambini. Ai bambini però dico che non c'è niente da temere."],
		"confida_paura_no": ["Dei compiti in classe. Sì, anche io.", "Ma che domanda. Non sono mica una delle mie alunne."],
		"regalo_sogno": ["Questo non ce l'ho! Non l'ho mai letto! Sai che stanotte non dormo, vero? Ed è colpa tua, e ti ringrazio!", "Un libro nuovo! 'I libri li rispettano chi li legge'... no, la citazione era un'altra. Che importa. Grazie!"],
		"regalo_odia": ["Soldi? No. No, ti prego. Perché proprio a me? Chi ti ha detto di darmeli?", "Mettili via. Subito. Non sono... non è una cosa da scherzarci."],
		"panico_inizio": ["Bambini! Con me! In fila, per mano, subito!", "I bambini! Dove sono i bambini? Venite qui da me!"],
	}
