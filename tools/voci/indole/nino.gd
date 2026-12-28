extends RefCounted
## Desideri, paure, regali e il grido del panico di Nino (Fears, Panic, WishTalk, GiftTalk):
## dice tutto, tutto insieme. Si aggiungono a tools/voci/nino.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Una caramella! Anche due. La mamma le conta, ma se me la dai tu non è rubare, vero?", "Una caramella rossa. Quelle gialle le do a Michele, che tanto non le mangia."],
		"desiderio_medio": ["Un berretto da carabiniere! Vero, non di carta! Così l'appuntato mi fa fare i verbali!", "Voglio il berretto, come l'appuntato! Lui dice quando sono grande. Ma io sono già grande!"],
		"desiderio_no": ["Eh, un sacco di cose! Un cane, un elicottero, una caramella, un altro cane...", "Non te lo dico. Prima indovina!"],
		"confida_paura": ["La cantina. C'è buio che si muove. Non dirlo a Michele, che lui di notte va in giro e non ha paura di niente.", "Quando sgridano forte. La mamma non grida mai e allora quando grida vuol dire che è successo un guaio grande."],
		"confida_paura_no": ["Io? Di niente! ...Perché, c'è qualcosa?", "Dei fantasmi no! Dei cani grossi no! Cioè, un pochino."],
		"regalo_sogno": ["Tutte? Tutte tutte? TUTTE? Non lo dico alla mamma! Cioè, glielo dico, ma dopo!", "Le caramelle! Sei il più bravo del mondo! Una la mangio adesso e una adesso!"],
		"regalo_odia": ["Un libro? Ma è come fare i compiti! Che regalo è?", "No, dai. Con le pagine? Non ha neanche le figure. Tienilo tu."],
		"panico_inizio": ["Mammaaa!", "Aiuto! Ho paura! Mamma!"],
	}
