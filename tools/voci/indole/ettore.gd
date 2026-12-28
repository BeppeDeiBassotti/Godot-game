extends RefCounted
## Desideri, paure, regali e il grido del panico di Ettore (Fears, Panic, WishTalk, GiftTalk):
## si fa la diagnosi mentre parla. Si aggiungono a tools/voci/ettore.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Una giornata senza sintomi. Una sciarpa asciutta, la gola calda, il polso a settanta. Non chiedo la guarigione. Solo una tregua.", "Svegliarmi e non avere niente. Niente! Sarebbe preoccupante anche quello, ma vorrei provare."],
		"desiderio_medio": ["Invitare a cena la maestra. Per... motivi alimentari. Ha un colorito che andrebbe seguito. Da vicino.", "Una cena. Con Chiara. Ho già pronte tre scuse mediche e nessuna regge."],
		"desiderio_no": ["Un termosifone in ogni stanza. E silenzio. Il silenzio fa bene alla pressione.", "Il mio desiderio è che Lei respiri da un'altra parte. Senza offesa: è profilassi."],
		"confida_paura": ["Il sangue. Sì, lo so. Un medico. Lo guardo, soccorro, e poi mi siedo prima di cadere. Finora mi sono sempre seduto in tempo.", "I morti. Hanno un'aria così... definitiva. E le armi, che li producono. Vede, mi sudano le mani solo a dirlo."],
		"confida_paura_no": ["Delle correnti d'aria. E guardi, quella finestra è aperta.", "Un clinico non ha paura. Ha un quadro generale."],
		"regalo_sogno": ["Una sciarpa! Lana vera? Senta come protegge la trachea! Io La nomino... La nomino paziente preferito.", "Per la mia gola? Ma è commovente. Sto meglio. Non lo dicevo dal novantotto."],
		"regalo_odia": ["Allontani quella cosa! Pollini, umori, chissà che altro! Eccì! Vede? Vede?", "No, no, via dalle mie mani. È un ricettacolo. Ora devo lavarmi due volte."],
		"panico_inizio": ["Il cuore! Il mio, intendo! Fatemi passare!", "Aiuto! Un medico! No, sono io! Aiuto lo stesso!"],
		"paura_sangue": ["C'è sangue? Non lo guardo. Lo... lo guardo. Mi reggete, un momento?", "Rosso. È rosso. Va bene. Respiro. Uno, due. Arrivo."],
	}
