extends RefCounted
## I segreti di ottavio, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"quarta_ginevra", &"ottavio", {
			"title": "La quarta Ginevra", "vague_title": "Ginevra", "kind": Secret.Kind.ABSURD,
			"description": "Ginevra, la capra che gli dice delle cose, è la quarta con quel nome. Ogni volta che una muore la sostituisce di nascosto con una uguale, per non perdere la voce.",
			"fact_verb": &"odd_habit", "fact_object": &"quarta_ginevra",
			"told_as": "la Ginevra di {s} è la quarta: ogni volta che muore la cambia con una uguale",
			"vague_as": ["Ottavio ha cambiato capra", "Ginevra non invecchia"],
			"stake": 25.0, "cover": "È sempre lei, guardala.",
			"aftermath": [&"vergogna"],
		}, [
			S.evidence(&"quattro_collari", &"quattro_collari", &"stalla", 55.0, "In stalla quattro collari uguali, con quattro date diverse."),
			S.item(&"foto_ginevra@quarta_ginevra", &"foto_ginevra", 25.0, "Nella vecchia foto Ginevra ha le macchie dall'altra parte."),
			S.testimony(&"toni@quarta_ginevra", &"toni", 20.0, "Tóni: una capra non campa trent'anni. Lui di capre ne sa."),
		]),
		S.secret(&"lettere_di_toni", &"ottavio", {
			"title": "Le lettere di Tóni nel fienile", "vague_title": "Il sacco nel fienile", "kind": Secret.Kind.SMALL,
			"description": "Da portalettere, le lettere per la baita di Tóni non le porta: la salita è lunga e Tóni gli sta antipatico. Le tiene in un sacco nel fienile. Tóni da anni crede che nessuno gli scriva più.",
			"fact_verb": &"snoops", "fact_object": &"lettere_di_toni",
			"told_as": "{s} le lettere di Tóni non le porta: le tiene in un sacco nel fienile",
			"vague_as": ["La posta si perde per strada"],
			"stake": 25.0, "cover": "Per la baita non è arrivato niente.",
			"aftermath": [&"rimedia", &"scena"],
		}, [
			S.evidence(&"sacco_di_lettere", &"sacco_di_lettere", &"stalla", 65.0, "Nel fienile un sacco di lettere ingiallite, tutte per \"Gallo Antonio, baita\". Le più vecchie hanno tre anni."),
			S.testimony(&"toni@lettere_di_toni", &"toni", 20.0, "Tóni: \"A me non scrive più nessuno, neanche la pensione.\""),
			S.told(&"posta_per_la_baita@lettere_di_toni", &"posta_per_la_baita", 20.0, "\"Per la baita non è arrivato niente.\" Ottavio l'ha detto prima che finissi la domanda."),
		]),
		S.secret(&"fuoco", &"ottavio", {
			"title": "Il fuoco di Ottavio", "vague_title": "Il passato di Ottavio", "kind": Secret.Kind.DARK,
			"description": "A diciott'anni ha dato fuoco alla cascina di suo padre, che lo picchiava. Il padre è morto nell'incendio. Ha fatto otto anni di carcere. Ernesto è stato l'unico a non voltargli le spalle.",
			"fact_verb": &"served_time", "fact_object": &"fuoco",
			"told_as": "{s} da ragazzo ha dato fuoco alla cascina di suo padre, che c'è morto, e ha fatto otto anni di carcere",
			"vague_as": ["Ottavio è stato in prigione", "Ottavio ha bruciato una casa"],
			"known_by": [&"ernesto"],
			"stake": 55.0, "cover": "Sono stato via per lavoro, in Svizzera.",
			"aftermath": [&"vergogna", &"sollievo"],
		}, [
			S.evidence(&"foglio_di_scarcerazione", &"foglio_di_scarcerazione", &"stalla", 55.0, "In stalla, in una scatola di latta, un foglio di scarcerazione a nome Zanetti Ottavio."),
			S.place(&"ritaglio_incendio", &"ritaglio_incendio", &"casa_ernesto", 30.0, "Nel baule di Ernesto un ritaglio: \"Brucia una cascina, muore il padrone. Fermato il figlio.\""),
			S.witnessed(&"evita_l_appuntato", &"cambiare_strada", &"piazzetta", 15.0, "Quando vede l'appuntato, Ottavio cambia strada."),
			S.testimony(&"ernesto@fuoco", &"ernesto", 30.0, "Ernesto: \"Ottavio ha già pagato. Più di quello che doveva.\""),
		]),
		# vecchie bozze (storia scartata): le nominano ancora gli argomenti dei dialoghi;
		# vanno via quando gli argomenti vengono riscritti sulla storia approvata
		S.draft(&"lampada", &"ottavio", "La lampada della miniera nascosta in stalla", "Ottavio nasconde qualcosa in stalla",
			"Sostiene che Ginevra gli dice delle cose, spesso vere. Ha trovato in miniera una lampada con un nome inciso e la tiene nascosta in stalla."),
	]
