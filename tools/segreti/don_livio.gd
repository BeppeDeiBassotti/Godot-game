extends RefCounted
## I segreti di don_livio, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"gemello", &"don_livio", {
			"title": "Don Livio è suo fratello Lino", "vague_title": "Chi è Don Livio", "kind": Secret.Kind.ABSURD,
			"description": "Non è Don Livio: è Lino, il gemello. Il vero Livio nel 1998 è scappato in Argentina con una donna, e Lino ha preso il suo posto per non dare il dispiacere alla madre. Non ha mai creduto in Dio: la messa l'ha imparata dai libri.",
			"fact_verb": &"impersonates", "fact_object": &"gemello",
			"told_as": "{s} non è un prete: è il gemello Lino, e il vero Don Livio è in Argentina",
			"vague_as": ["Don Livio non è un prete vero", "Don Livio ha un fratello in America"],
			"stake": 90.0, "cover": "Il latino si dimentica, figliolo.",
			"aftermath": [&"perde_posto", &"vergogna", &"giustizia"],
		}, [
			S.evidence(&"lettera_da_buenos_aires", &"lettera_da_buenos_aires", &"casa_don_livio", 60.0, "Una lettera da Buenos Aires: \"Caro Lino, come va la mia parrocchia?\" Firmato: Livio."),
			S.item(&"foto_seminario@gemello", &"foto_seminario", 25.0, "Nella foto del seminario il giovane Livio scrive con la sinistra. Don Livio usa la destra."),
			S.witnessed(&"latino_sbagliato", &"celebrare", &"chiesa", 20.0, "A messa Don Livio sbaglia il latino, sempre negli stessi punti."),
			S.told(&"dove_hai_studiato@gemello", &"dove_hai_studiato", 20.0, "Del seminario Don Livio ricorda poco, e cambia discorso."),
		]),
		S.secret(&"lettere_alla_pina", &"don_livio", {
			"title": "Don Livio è innamorato della Pina", "vague_title": "Le lettere nel breviario", "kind": Secret.Kind.SMALL,
			"description": "È innamorato della Pina. Le scrive lettere che non spedisce, nascoste nel breviario.",
			"fact_verb": &"odd_habit", "fact_object": &"lettere_alla_pina",
			"told_as": "{s} è innamorato della Pina e le scrive lettere che non spedisce",
			"vague_as": ["Il prete scrive lettere a una donna"],
			"stake": 55.0, "cover": "Sono preghiere.",
			"aftermath": [&"vergogna"],
		}, [
			S.evidence(&"lettere_nel_breviario", &"lettere_nel_breviario", &"chiesa", 60.0, "Tra le pagine del breviario, lettere mai spedite: \"Cara Giuseppina…\""),
			S.witnessed(&"arrossisce", &"salutare", &"negozio", 25.0, "Quando passa la Pina, Don Livio arrossisce e sbaglia il saluto."),
			S.told(&"e_la_pina@lettere_alla_pina", &"e_la_pina", 25.0, "Se gli nomini la Pina, Don Livio perde il filo."),
		]),
		# vecchie bozze (storia scartata): le nominano ancora gli argomenti dei dialoghi;
		# vanno via quando gli argomenti vengono riscritti sulla storia approvata
		S.draft(&"senza_fede", &"don_livio", "Il parroco che non crede più", "Don Livio e la campana: qualcosa non torna",
			"Non crede più in Dio da anni. Sa che la campana che suona da sola non è opera sua, ma lascia credere al miracolo.", [
			S.item(&"diario_parroco@senza_fede", &"diario_parroco", 35.0, ""),
			S.item(&"busta_offerte@senza_fede", &"busta_offerte", 35.0, ""),
		]),
	]
