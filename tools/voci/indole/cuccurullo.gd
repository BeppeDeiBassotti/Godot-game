extends RefCounted
## Desideri, paure, regali e il grido del panico di Cuccurullo (Fears, Panic, WishTalk, GiftTalk):
## il regolamento da una parte, mammà dall'altra. Si aggiungono a tools/voci/cuccurullo.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Una giornata di sole. Una! Senza vento, senza neve, senza questo freddo che entra dal colletto. Una sciarpa, almeno.", "Uè, il sole. Quello vero, che ti siedi e ti scordi il nome. Qua il sole viene in visita e tiene fretta."],
		"desiderio_medio": ["Scoprire da dove arriva la roba che gira qua. È il caso mio, capisce? Quello che mi porta al mare con un grado in più.", "Il caso grosso. Ce l'ho sotto al naso, me lo sento. Il naso non mi... lasciamo stare il naso."],
		"desiderio_no": ["Informazione riservata. Non per segreto: per vergogna.", "Un caffè come si deve. Ma qua chi lo fa? Nessuno. Verbalizzi."],
		"confida_paura": ["Il freddo mi fa male, ma il bosco di notte, Maronna, quello mi fa paura. E a me tocca andarci. Con la torcia, da solo, e fischiando.", "Quelli che camminano là dentro. Ho fatto rapporto. Mi hanno risposto di riposare. E io la sera carico la pistola e prego a mammà."],
		"confida_paura_no": ["L'Arma non teme nulla. L'uomo dentro, si vedrà.", "Paura? Di mammà quando chiama e non rispondo. Mi creda, basta quella."],
		"regalo_sogno": ["Lana! E calda! Uè, Lei mi salva la vita. Lo scriva pure, che un appuntato si è commosso.", "Una sciarpa! Ma allora qualcuno se n'è accorto che qua si muore di freddo! Grazie, grazie assai."],
	}
