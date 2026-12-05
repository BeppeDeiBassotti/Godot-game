extends RefCounted
## I segreti di gigi, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"padre_nino", &"gigi", {
			"title": "Gigi è il padre di Nino", "vague_title": "Il papà di Nino (vero)", "kind": Secret.Kind.DARK,
			"description": "È il padre di Nino. La Pina lo sa, Rosa no. Ogni mese passa una busta di soldi alla Pina.",
			"fact_verb": &"fathered", "fact_object": &"padre_nino",
			"told_as": "{s} è il padre di Nino",
			"vague_as": ["Nino somiglia a qualcuno del paese", "La Pina ha avuto una storia"],
			"known_by": [&"pina"],
			"stake": 90.0, "cover": "Gli voglio bene come a un nipote.",
			"aftermath": [&"rompe_coppia", &"scena", &"vergogna"],
		}, [
			S.evidence(&"foto_gigi_bambino", &"foto_gigi_bambino", &"casa_rosa", 50.0, "Una foto di Gigi a nove anni: è identico a Nino."),
			S.evidence(&"riga_nel_quaderno", &"riga_nel_quaderno", &"negozio", 40.0, "Nel quaderno della Pina, ogni mese: \"G. — per N.\""),
			S.witnessed(&"busta_alla_pina", &"dare_busta", &"negozio", 30.0, "Gigi passa una busta alla Pina, senza comprare niente."),
			S.witnessed(&"caramelle_a_nino", &"regalare_a_nino", &"piazzetta", 15.0, "Gigi regala a Nino caramelle e monetine, e lo guarda a lungo."),
			S.testimony(&"pina@padre_nino", &"pina", 35.0, "La Pina, di Gigi e Nino, ha detto mezza frase e poi si è morsa la lingua."),
		]),
		S.secret(&"incasso_carte", &"gigi", {
			"title": "Gigi si gioca l'incasso", "vague_title": "La cassa dell'osteria", "kind": Secret.Kind.SMALL,
			"description": "Il giovedì si gioca a carte l'incasso della settimana, e lo perde con Ettore.",
			"fact_verb": &"gambles", "fact_object": &"incasso_carte",
			"told_as": "{s} il giovedì si gioca a carte l'incasso dell'osteria",
			"vague_as": ["All'osteria girano soldi alle carte"],
			"known_by": [&"ettore"],
			"stake": 55.0, "cover": "Ho pagato il fornitore in contanti.",
			"aftermath": [&"smette", &"scena"],
		}, [
			S.evidence(&"paghero_di_gigi", &"paghero_di_gigi", &"ambulatorio", 55.0, "Nel cassetto di Ettore dei pagherò firmati \"G.\""),
			S.place(&"cassa_che_non_torna", &"cassa_che_non_torna", &"osteria", 30.0, "Il venerdì la cassa dell'osteria non torna."),
			S.testimony(&"ettore@incasso_carte", &"ettore", 30.0, "Ettore: il giovedì Gigi punta più di quello che ha in tasca."),
		]),
		S.secret(&"grande_luigini", &"gigi", {
			"title": "Il Grande Luigini", "vague_title": "I sabati di Gigi", "kind": Secret.Kind.ABSURD,
			"description": "Un sabato al mese, quando dice di andare dal fratello malato, fa il prestigiatore ai matrimoni a Torino. Non ha nessun fratello. Le barzellette brutte le dice apposta.",
			"fact_verb": &"lied_about_self", "fact_object": &"grande_luigini",
			"told_as": "{s} non ha nessun fratello malato: a Torino fa il prestigiatore ai matrimoni",
			"vague_as": ["Gigi ha un'altra donna a Torino"],
			"stake": 25.0, "cover": "Vado da mio fratello che sta male.",
			"aftermath": [&"sollievo", &"gelosia"],
		}, [
			S.evidence(&"volantino_luigini", &"volantino_luigini", &"casa_rosa", 55.0, "Un volantino: \"Il Grande Luigini, magia per matrimoni e cresime\". La faccia è quella di Gigi."),
			S.place(&"cilindro_in_soffitta", &"cilindro_in_soffitta", &"casa_rosa", 30.0, "In soffitta un cilindro e un mazzo di carte truccato."),
			S.told(&"come_sta_tuo_fratello@grande_luigini", &"come_sta_tuo_fratello", 25.0, "Gigi del fratello malato non ricorda mai il nome uguale."),
		]),
	]
