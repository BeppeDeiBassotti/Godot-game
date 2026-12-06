extends RefCounted
## I segreti di pina, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"quaderno_debiti", &"pina", {
			"title": "Il quaderno doppio della Pina", "vague_title": "I conti della Pina", "kind": Secret.Kind.SMALL,
			"description": "Ha due quaderni dei debiti: quello vero e quello che mostra, dove aggiunge un dieci per cento inventato.",
			"fact_verb": &"swindles", "fact_object": &"quaderno_debiti",
			"told_as": "{s} tiene due quaderni dei debiti e su quello che mostra aggiunge il dieci per cento",
			"vague_as": ["La Pina sbaglia i conti a suo favore"],
			"stake": 55.0, "cover": "Sono gli interessi, tesoro, li fanno tutti.",
			"aftermath": [&"rimedia", &"vergogna", &"giustizia"],
		}, [
			S.evidence(&"due_quaderni", &"due_quaderni", &"negozio", 65.0, "Sotto il banco due quaderni dei debiti: stessi nomi, cifre diverse."),
			S.told(&"quanto_ti_devo@quaderno_debiti", &"quanto_ti_devo", 25.0, "Il conto che ti fa la Pina è più alto di quello che ricordavi."),
			S.place(&"somme_a_matita", &"somme_a_matita", &"negozio", 20.0, "Su un foglietto accanto alla cassa, somme rifatte a matita con un \"+10\"."),
		]),
		S.secret(&"bruno_non_torna", &"pina", {
			"title": "Bruno non torna", "vague_title": "Dov'è Bruno", "kind": Secret.Kind.DARK,
			"description": "Il marito Bruno, l'autista della corriera, se n'è andato tre anni fa, quando ha scoperto che Nino non era suo. Lei dice a tutti che è sempre in giro con la corriera.",
			"fact_verb": &"lied_about_self", "fact_object": &"bruno_non_torna",
			"told_as": "il marito di {s} se n'è andato tre anni fa e non torna",
			"vague_as": ["Bruno ha un'altra famiglia in pianura", "Bruno è morto"],
			"known_by": [&"gigi"],
			"stake": 55.0, "cover": "È in giro con la corriera, torna la settimana prossima.",
			"aftermath": [&"vergogna", &"sollievo"],
		}, [
			S.evidence(&"giacca_di_bruno", &"giacca_di_bruno", &"casa_pina", 50.0, "La giacca da autista di Bruno sull'attaccapanni, coperta da tre anni di polvere."),
			S.place(&"orario_della_corriera", &"orario_della_corriera", &"fermata", 30.0, "Alla fermata, tra i nomi degli autisti, nessun Bruno."),
			S.testimony(&"gigi@bruno_non_torna", &"gigi", 25.0, "Gigi: Bruno, in paese, non si vede da un pezzo."),
			S.told(&"quando_torna_bruno@bruno_non_torna", &"quando_torna_bruno", 20.0, "\"La settimana prossima.\" La Pina lo dice da tre anni."),
		]),
		S.secret(&"vincita", &"pina", {
			"title": "La Pina ha vinto al Superenalotto", "vague_title": "La Pina ha i soldi", "kind": Secret.Kind.ABSURD,
			"description": "Due anni fa ha vinto quattrocentomila euro al Superenalotto. Continua a tenere il negozio e a rincorrere i debiti da due euro perché non sa cos'altro fare.",
			"fact_verb": &"odd_habit", "fact_object": &"vincita",
			"told_as": "{s} ha vinto quattrocentomila euro al Superenalotto e non l'ha detto a nessuno",
			"vague_as": ["La Pina ha un tesoro sotto il pavimento"],
			"stake": 55.0, "cover": "Arriviamo a fine mese per miracolo.",
			"aftermath": [&"sollievo", &"scena"],
		}, [
			S.evidence(&"schedina_incorniciata", &"schedina_incorniciata", &"negozio", 60.0, "Dietro il calendario del negozio, una schedina incorniciata con sei numeri cerchiati."),
			S.place(&"lettere_della_banca", &"lettere_della_banca", &"casa_pina", 30.0, "Lettere di una banca di Torino, \"gestione patrimoni\", indirizzate alla Pina."),
			S.testimony(&"rosa@vincita", &"rosa", 20.0, "Rosa: alla Pina la banca scrive un po' troppo spesso."),
		]),
	]
