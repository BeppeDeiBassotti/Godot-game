extends RefCounted
## I segreti di giulia, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"promozione_finta", &"giulia", {
			"title": "Giulia è stata licenziata", "vague_title": "Il lavoro di Giulia", "kind": Secret.Kind.SMALL,
			"description": "Dice di essere stata promossa e di lavorare da qui. L'hanno licenziata.",
			"fact_verb": &"lied_about_self", "fact_object": &"promozione_finta",
			"told_as": "{s} non è stata promossa: a Milano l'hanno licenziata",
			"vague_as": ["Giulia è tornata perché a Milano le è andata male"],
			"stake": 25.0, "cover": "Lavoro da remoto, mi hanno promossa.",
			"aftermath": [&"sollievo"],
		}, [
			S.item(&"lettera_licenziamento@promozione_finta", &"lettera_licenziamento", 60.0, "\"Siamo spiacenti di comunicarle la cessazione del rapporto di lavoro.\"", true),
			S.witnessed(&"stessa_pagina", &"portatile", &"piazzetta", 25.0, "Il portatile di Giulia è aperto sempre sulla stessa pagina."),
			S.told(&"come_va_il_lavoro@promozione_finta", &"come_va_il_lavoro", 20.0, "Del lavoro Giulia parla al passato, e se ne accorge."),
		]),
		S.secret(&"giallo", &"giulia", {
			"title": "Il giallo di Giulia", "vague_title": "Il libro di Giulia", "kind": Secret.Kind.ABSURD,
			"description": "Scrive un romanzo giallo ambientato a Pianvecchio, con i nomi veri. L'assassino è Ernesto.",
			"fact_verb": &"odd_habit", "fact_object": &"giallo",
			"told_as": "{s} scrive un giallo su Pianvecchio con i nomi veri, e l'assassino è Ernesto",
			"vague_as": ["Giulia scrive di noi", "Giulia dice che Ernesto ha ammazzato qualcuno"],
			"stake": 25.0, "cover": "È una tesi sulla montagna.",
			"aftermath": [&"scena", &"sollievo"],
		}, [
			S.evidence(&"capitoli_stampati", &"capitoli_stampati", &"casa_giulia", 60.0, "Nel cassetto di Giulia i capitoli di un giallo: \"Il vecchio Ernesto pulì il martello nella neve.\""),
			S.witnessed(&"scrive_e_guarda", &"scrivere", &"piazzetta", 25.0, "Giulia scrive guardando la gente della piazza, e chiude il quaderno se ti avvicini."),
			S.told(&"cosa_scrivi@giallo", &"cosa_scrivi", 20.0, "\"Una tesi sulla montagna.\" Ma la tesi ha dei dialoghi."),
		]),
		S.secret(&"viale_monza", &"giulia", {
			"title": "Viale Monza", "vague_title": "Perché Giulia è tornata", "kind": Secret.Kind.DARK,
			"description": "A Milano, una notte, ha investito un ciclista ed è scappata. Lui è ancora in coma. È per questo che è tornata.",
			"fact_verb": &"ran_over", "fact_object": &"viale_monza",
			"told_as": "{s} a Milano ha investito un ciclista ed è scappata",
			"vague_as": ["Giulia a Milano ha combinato qualcosa"],
			"stake": 90.0, "cover": "Avevo bisogno d'aria.",
			"aftermath": [&"giustizia", &"vergogna"],
		}, [
			S.evidence(&"ritaglio_viale_monza", &"ritaglio_viale_monza", &"casa_giulia", 55.0, "Un ritaglio di giornale: \"Pirata della strada in viale Monza, ciclista in coma\". La data è di una settimana prima del suo ritorno."),
			S.place(&"lettere_dell_avvocato", &"lettere_dell_avvocato", &"casa_giulia", 30.0, "Lettere di un avvocato di Milano, non aperte."),
			S.witnessed(&"paura_della_bicicletta", &"spaventarsi", &"piazzetta", 20.0, "Quando passa una bicicletta Giulia si irrigidisce e guarda da un'altra parte."),
			S.told(&"perche_sei_tornata@viale_monza", &"perche_sei_tornata", 15.0, "\"Avevo bisogno d'aria.\" Le tremava la voce."),
		]),
		# vecchie bozze (storia scartata): le nominano ancora gli argomenti dei dialoghi;
		# vanno via quando gli argomenti vengono riscritti sulla storia approvata
		S.draft(&"nonno_miniera", &"giulia", "Giulia indaga sul nonno morto in miniera", "Giulia fa troppe domande sulla miniera",
			"Suo nonno morì nell'incidente in miniera e lei sta indagando. Ha perso il lavoro a Milano e non lo dice.", [
			S.item(&"taccuino_giulia@nonno_miniera", &"taccuino_giulia", 35.0, ""),
			S.item(&"foto_nonno@nonno_miniera", &"foto_nonno", 35.0, ""),
			S.item(&"lettera_licenziamento@nonno_miniera", &"lettera_licenziamento", 35.0, ""),
		]),
	]
