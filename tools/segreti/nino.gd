extends RefCounted
## I segreti di nino, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"papa_carabiniere", &"nino", {
			"title": "Nino crede che suo padre sia l'appuntato", "vague_title": "Il papà di Nino", "kind": Secret.Kind.ABSURD,
			"description": "Non sa chi è suo padre e ha deciso che è l'appuntato. Lo segue, gli fa il saluto, lo dice agli altri.",
			"fact_verb": &"odd_habit", "fact_object": &"papa_carabiniere",
			"told_as": "{s} è convinto che suo padre sia l'appuntato",
			"vague_as": ["Nino dice che il papà è un carabiniere"],
			"stake": 25.0, "cover": "Me l'ha detto un uccellino.",
			"aftermath": [&"vergogna"],
		}, [
			S.evidence(&"disegno_papa_carabiniere", &"disegno_papa_carabiniere", &"casa_pina", 55.0, "Un disegno di Nino: \"io e papà carabiniere\"."),
			S.witnessed(&"nino_marcia", &"seguire_appuntato", &"piazzetta", 30.0, "Nino marcia dietro l'appuntato e gli fa il saluto."),
			S.told(&"chi_e_tuo_papa@papa_carabiniere", &"chi_e_tuo_papa", 30.0, "Nino dice che suo papà porta la divisa."),
		]),
		S.secret(&"spia_di_rosa", &"nino", {
			"title": "Nino fa la spia per Rosa", "vague_title": "Le caramelle di Nino", "kind": Secret.Kind.SMALL,
			"description": "Rosa lo paga in caramelle per sapere cosa si dice in negozio. La mamma non lo sa.",
			"fact_verb": &"odd_habit", "fact_object": &"spia_di_rosa",
			"told_as": "{s} racconta a Rosa quello che si dice in negozio, per una caramella",
			"vague_as": ["Rosa sa tutto quello che si dice in negozio"],
			"known_by": [&"rosa"],
			"stake": 25.0, "cover": "Me le ha regalate la Rosa perché sono bravo.",
			"aftermath": [&"smette", &"scena"],
		}, [
			S.evidence(&"carte_di_caramelle", &"carte_di_caramelle", &"casa_pina", 50.0, "Sotto il letto di Nino un mucchio di carte delle caramelle dell'osteria."),
			S.witnessed(&"nino_alla_finestra", &"fare_la_spia", &"osteria", 35.0, "Nino alla finestra dell'osteria parla con Rosa e prende una caramella."),
			S.testimony(&"rosa@spia_di_rosa", &"rosa", 30.0, "Rosa: quello che si dice in negozio lei lo sa, e non dice come."),
		]),
		S.secret(&"statua_rotta", &"nino", {
			"title": "La mano di Santa Barbara l'ha rotta Nino", "vague_title": "La mano della santa", "kind": Secret.Kind.SMALL,
			"description": "Ha rotto lui la mano della statua di Santa Barbara in chiesa, e la colpa se l'è presa Michele senza dire niente.",
			"fact_verb": &"odd_habit", "fact_object": &"statua_rotta",
			"told_as": "{s} ha rotto la mano della statua di Santa Barbara, e la colpa l'ha presa Michele",
			"vague_as": ["In chiesa la statua si è rotta di notte"],
			"known_by": [&"michele"],
			"stake": 25.0, "cover": "È caduta da sola.",
			"aftermath": [&"rimedia"],
		}, [
			S.evidence(&"dito_di_gesso", &"dito_di_gesso", &"casa_pina", 55.0, "Nella scatola dei tesori di Nino c'è un dito di gesso."),
			S.place(&"mano_incollata", &"mano_incollata", &"chiesa", 25.0, "La mano della statua di Santa Barbara è incollata male, e le manca un dito."),
			S.testimony(&"michele@statua_rotta", &"michele", 35.0, "Michele, della statua: \"Non sono stato io.\" E basta."),
		]),
	]
