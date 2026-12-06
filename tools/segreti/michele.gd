extends RefCounted
## I segreti di michele, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"gazza", &"michele", {
			"title": "La gazza di Michele", "vague_title": "Le cose sparite", "kind": Secret.Kind.ABSURD,
			"description": "Ha addomesticato una gazza che gli porta le cose luccicanti del paese: gli occhiali di riserva di Ettore, un ditale di Ines, una chiave di troppo. Stanno in una latta sotto il ponte.",
			"fact_verb": &"odd_habit", "fact_object": &"gazza",
			"told_as": "{s} ha una gazza che ruba le cose luccicanti, e lui le tiene sotto il ponte",
			"vague_as": ["In paese c'è un ladro di cose piccole"],
			"known_by": [&"nino"],
			"stake": 25.0, "cover": "Mh.",
			"aftermath": [&"rimedia"],
		}, [
			S.evidence(&"latta_sotto_il_ponte", &"latta_sotto_il_ponte", &"piazzetta", 60.0, "Sotto il vecchio carretto della piazza una latta piena di cose luccicanti: occhiali, un ditale, una chiave."),
			S.witnessed(&"gazza_sul_davanzale", &"chiamare_gazza", &"piazzetta", 30.0, "Una gazza prende una cosa da un davanzale e la porta a Michele."),
			S.testimony(&"nino@gazza", &"nino", 35.0, "Nino: Michele ha un uccello che gli porta i tesori."),
		]),
		S.secret(&"poesie", &"michele", {
			"title": "Le poesie di Michele", "vague_title": "Il quaderno di Michele", "kind": Secret.Kind.ABSURD,
			"description": "Parla benissimo. Scrive poesie perfette, una per ogni abitante, strane e precise. Il \"Mh.\" è una scelta.",
			"fact_verb": &"odd_habit", "fact_object": &"poesie",
			"told_as": "{s} scrive poesie su tutti quelli del paese, e parla benissimo quando vuole",
			"vague_as": ["Michele sa scrivere più della maestra"],
			"known_by": [&"chiara"],
			"stake": 25.0, "cover": "Mh.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"quaderno_nel_banco", &"quaderno_nel_banco", &"scuola", 60.0, "Nel banco di Michele un quaderno di poesie, una per ogni abitante."),
			S.testimony(&"chiara@poesie", &"chiara", 35.0, "Chiara: ha trovato un quaderno di Michele e non ci dorme la notte."),
			S.told(&"una_frase_intera@poesie", &"una_frase_intera", 20.0, "Michele ti ha detto una frase intera, e poi ha fatto finta di niente."),
		]),
		S.secret(&"disegno_miniera", &"michele", {
			"title": "Michele ha visto suo padre alla miniera", "vague_title": "Il disegno di Michele", "kind": Secret.Kind.SMALL,
			"description": "Ha visto suo padre di notte alla miniera, con la lanterna, e non l'ha detto a nessuno. L'ha solo disegnato.",
			"fact_verb": &"odd_habit", "fact_object": &"disegno_miniera",
			"told_as": "{s} ha visto suo padre di notte alla miniera e l'ha disegnato",
			"vague_as": ["Michele disegna i fantasmi della miniera"],
			"stake": 25.0, "cover": "È inventato.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"disegno_in_classe", &"disegno_in_classe", &"scuola", 55.0, "Il disegno appeso in classe: un uomo con la barba bianca dentro la montagna, con una luce."),
			S.told(&"chi_e_nel_disegno@disegno_miniera", &"chi_e_nel_disegno", 30.0, "Michele, del disegno, dice solo: \"È inventato.\""),
			S.place(&"matite_consumate", &"matite_consumate", &"casa_ernesto", 15.0, "In camera di Michele altre prove dello stesso disegno, sempre con la luce gialla."),
		]),
	]
