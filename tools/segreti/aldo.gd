extends RefCounted
## I segreti di aldo, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"comune_cancellato", &"aldo", {
			"title": "Il Comune che non esiste più", "vague_title": "Le carte del Comune", "kind": Secret.Kind.ABSURD,
			"description": "Pianvecchio è stato cancellato dalle carte della provincia anni fa per un errore. Lui non l'ha mai detto: le ordinanze non valgono niente, e i soldi del Comune vengono dalla miniera.",
			"fact_verb": &"lied_about_self", "fact_object": &"comune_cancellato",
			"told_as": "il Comune di Pianvecchio è stato cancellato da anni, e {s} fa finta di niente",
			"vague_as": ["Il Comune non ha più soldi", "Le multe non valgono"],
			"stake": 90.0, "cover": "La Provincia è lenta, le lettere arrivano a Domodossola.",
			"aftermath": [&"nega_per_sempre", &"scena"],
		}, [
			S.evidence(&"lettera_della_provincia", &"lettera_della_provincia", &"municipio", 60.0, "Nel cassetto chiuso del sindaco: \"Il Comune di Pianvecchio risulta soppresso.\" La lettera ha quindici anni."),
			S.place(&"timbro_fatto_a_mano", &"timbro_fatto_a_mano", &"municipio", 25.0, "Il timbro del Comune è intagliato in una patata di legno: fatto a mano."),
			S.testimony(&"rosa@comune_cancellato", &"rosa", 20.0, "Rosa: al Comune non arriva una lettera ufficiale da anni."),
			S.told(&"e_la_provincia@comune_cancellato", &"e_la_provincia", 15.0, "\"La Provincia è lenta.\" Il sindaco ha sudato."),
		]),
		S.secret(&"cavaliere", &"aldo", {
			"title": "Il Cavaliere per posta", "vague_title": "Il Cavaliere", "kind": Secret.Kind.SMALL,
			"description": "Il titolo di Cavaliere l'ha comprato per posta: quarantanove euro all'Ordine di San Bernardo del Monferrato, che non esiste.",
			"fact_verb": &"lied_about_self", "fact_object": &"cavaliere",
			"told_as": "{s} il titolo di Cavaliere l'ha comprato per posta, per quarantanove euro",
			"vague_as": ["Aldo non è Cavaliere"],
			"known_by": [&"pina"],
			"stake": 25.0, "cover": "Me l'hanno dato per meriti civili.",
			"aftermath": [&"nega_per_sempre"],
		}, [
			S.evidence(&"ricevuta_dell_ordine", &"ricevuta_dell_ordine", &"casa_aldo", 55.0, "Una ricevuta: \"Ordine di San Bernardo del Monferrato, diploma di Cavaliere, euro 49,00\"."),
			S.place(&"diploma_col_sigillo_storto", &"diploma_col_sigillo_storto", &"municipio", 25.0, "Il diploma di Cavaliere in municipio ha il sigillo storto e un errore di stampa."),
			S.testimony(&"pina@cavaliere", &"pina", 30.0, "La Pina: il pacco del Cavaliere l'ha ritirato lei, contrassegno."),
		]),
	]
