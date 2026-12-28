extends RefCounted
## Desideri, paure, regali e il grido del panico di Rosa (Fears, Panic, WishTalk, GiftTalk):
## tesoro a tutti, e intanto prende nota. Si aggiungono a tools/voci/rosa.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Il giornale prima degli altri, tesoro. Se una cosa la so per seconda, non è una notizia: è una minestra riscaldata.", "Una novità fresca fresca, con il caffè. C'è chi mangia i biscotti, io mangio quelle."],
		"desiderio_medio": ["Un'annata buona, tesoro. Di quelle che a dicembre conti i soldi e canti. Poi si vede. Poi una pensa a cosa vuole fare da grande.", "Mettere via qualcosa, quest'anno. Per una cosa mia. E non fare quella faccia, che prima o poi te la racconto."],
		"desiderio_no": ["A me? Ma che tu mi racconti qualcosa, tesoro! Comincia tu.", "Eh, tesoro, le mie voglie non le trovi sul listino."],
		"confida_paura": ["Il bosco di notte. Io ci sono nata, qui, e dopo il tramonto oltre gli alberi non ci sono mai andata. Quello che esce di là non è gente di Brissago, tesoro. Lo dico, ma non lo credo.", "Quelli che camminano là in fondo. Tutti ridono e poi tutti danno due mandate. Io almeno lo dico."],
		"confida_paura_no": ["Paura, io? Con quello che sento dietro quel banco? Figurati, tesoro.", "Di restare senza vino la domenica. Su, che altro bevi?"],
		"regalo_sogno": ["Fresco di stampa! E non l'ha letto ancora nessuno! Tesoro, tu da oggi sei di famiglia.", "Per me? Prima degli altri? Siediti, non dire niente, fammi leggere solo le morti e poi parliamo."],
		"regalo_odia": ["Un ricettario. A me. Tesoro, io ti ho dato da mangiare e tu mi porti un ricettario.", "Le ricette? Dimmi chi è che si lamenta della mia cucina. Il nome. Adesso."],
		"panico_inizio": ["Tutti da me! All'osteria! Correte, che poi sprango!", "Dentro! Dentro tutti! Tesoro, corri, l'osteria è qui!"],
	}
