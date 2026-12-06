extends RefCounted
## I segreti di rosa, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"posta_aperta", &"rosa", {
			"title": "Rosa apre la posta di tutti", "vague_title": "La posta in ritardo", "kind": Secret.Kind.SMALL,
			"description": "La posta del paese passa dall'osteria, e lei la apre col vapore della moka prima di consegnarla. È così che sa tutto.",
			"fact_verb": &"snoops", "fact_object": &"posta_aperta",
			"told_as": "{s} apre la posta di tutti col vapore della moka",
			"vague_as": ["Rosa legge le cartoline", "Rosa sa sempre tutto prima"],
			"stake": 55.0, "cover": "La corriera l'ha portata tardi.",
			"aftermath": [&"vergogna", &"smette", &"giustizia"],
		}, [
			S.item(&"lettere_altrui@posta_aperta", &"lettere_altrui", 60.0, "Lettere indirizzate a mezzo paese, aperte col vapore e richiuse con cura.", true),
			S.place(&"moka_senza_caffe", &"moka_senza_caffe", &"osteria", 25.0, "All'osteria la moka è sul fuoco, ma dentro non c'è caffè."),
			S.place(&"buste_incollate_due_volte", &"buste_incollate_due_volte", &"osteria", 25.0, "Le buste che passano dall'osteria sono incollate due volte."),
			S.testimony(&"chiara@posta_aperta", &"chiara", 20.0, "Chiara: la sua posta arriva sempre con giorni di ritardo, e sgualcita."),
		]),
		S.secret(&"malattia_rosa", &"rosa", {
			"title": "Rosa è malata", "vague_title": "Le gite di Rosa", "kind": Secret.Kind.DARK,
			"description": "È malata, grave, e non l'ha detto a Gigi. Fa i conti per vendere l'osteria e lasciarlo sistemato. Il mercoledì non va dalla sarta: va in ospedale a Torino.",
			"fact_verb": &"odd_habit", "fact_object": &"malattia_rosa",
			"told_as": "{s} è malata, grave, e non l'ha detto a nessuno",
			"vague_as": ["Rosa vuole vendere l'osteria", "Rosa sta male"],
			"known_by": [&"ettore"],
			"stake": 55.0, "cover": "Vado a Torino dalla sarta.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"cartella_di_rosa", &"cartella_di_rosa", &"ambulatorio", 55.0, "In ambulatorio la cartella di Rosa: esami di Torino, e non sono buoni."),
			S.place(&"pastiglie_nel_cassetto", &"pastiglie_nel_cassetto", &"casa_rosa", 30.0, "Nel cassetto di Rosa, sotto i tovaglioli, scatole di pastiglie."),
			S.item(&"offerta_societa@malattia_rosa", &"offerta_societa", 20.0, "Un'offerta per comprare l'osteria, firmata ma non spedita."),
			S.testimony(&"ettore@malattia_rosa", &"ettore", 20.0, "Ettore, di Rosa: \"Segreto professionale.\" Ma ha abbassato gli occhi."),
		]),
		S.secret(&"agnolotti", &"rosa", {
			"title": "Gli agnolotti sono surgelati", "vague_title": "La cucina dell'osteria", "kind": Secret.Kind.ABSURD,
			"description": "I famosi agnolotti della casa sono surgelati: li compra a scatoloni da un grossista, e la Pina glieli fa arrivare di notte.",
			"fact_verb": &"lied_about_self", "fact_object": &"agnolotti",
			"told_as": "{s} gli agnolotti della casa li compra surgelati",
			"vague_as": ["All'osteria qualcosa non è fatto in casa"],
			"known_by": [&"pina"],
			"stake": 55.0, "cover": "La pasta la tiro io la mattina presto.",
			"aftermath": [&"nega_per_sempre", &"vergogna"],
		}, [
			S.evidence(&"scatoloni_bertoldi", &"scatoloni_bertoldi", &"osteria", 60.0, "In fondo alla dispensa dell'osteria, scatoloni \"Agnolotti Bertoldi, surgelati\"."),
			S.place(&"ordine_nel_quaderno", &"ordine_nel_quaderno", &"negozio", 30.0, "Nel quaderno della Pina un ordine fisso: \"Bertoldi, 6 scatoloni, per R., di notte\"."),
			S.testimony(&"pina@agnolotti", &"pina", 30.0, "La Pina: certi scatoloni per l'osteria arrivano col buio."),
		]),
	]
