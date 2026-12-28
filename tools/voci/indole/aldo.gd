extends RefCounted
## Desideri, paure, regali e il grido del panico di Aldo (Fears, Panic, WishTalk, GiftTalk):
## parla come un manifesto affisso. Si aggiungono a tools/voci/aldo.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Un'ordinanza. Una! Che la gente legga, capisca e rispetti. Con un timbro come si deve, magari.", "Dunque: che il timbro venga nitido e che il paese obbedisca. Il primo dipende dall'inchiostro. Il secondo, da voi."],
		"desiderio_medio": ["Una targa d'ottone sulla facciata. Comune di Pianvecchio. Che chi arriva la legga, e non faccia altre domande.", "La targa nuova, in ottone. L'ho già misurata. Di notte, per non creare aspettative."],
		"desiderio_no": ["Il sindaco non ha desideri. Ha un programma.", "Ebbene, presenti domanda scritta. In duplice copia."],
		"confida_paura": ["Glielo dico da uomo, non da sindaco: le divise. Uno le saluta, stringe la mano, e intanto si chiede chi le ha mandate.", "I funzionari. Quelli che arrivano senza telefonare e chiedono di vedere le carte. Le carte, capisce? Tutte."],
		"confida_paura_no": ["Un amministratore non teme. Al più, rinvia.", "Paura? La si metta all'ordine del giorno. Ultimo punto."],
		"regalo_sogno": ["Un timbro! E che impugnatura! Con questo un'ordinanza non è più un foglio: è legge.", "Ma questo è un atto di alta sensibilità istituzionale! Lo inauguro subito. Mi dia un foglio. Uno qualunque."],
		"regalo_odia": ["Lo tolga dalla mia scrivania. La seduta è sciolta.", "No. Assolutamente no. E non se ne faccia parola. Né oggi né mai."],
		"panico_inizio": ["Tutti dentro! Ordinanza urgente! Io vado per primo a verificare!", "Mantenere la calma! Io la mantengo da casa! Dentro!"],
	}
