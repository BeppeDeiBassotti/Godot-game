extends RefCounted
## I segreti di ines, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"amante_che_non_ce", &"ines", {
			"title": "L'amante che non c'è", "vague_title": "Ines e le notti di Ernesto", "kind": Secret.Kind.ABSURD,
			"description": "Crede che Ernesto, il martedì e il sabato notte, vada da un'altra donna. Prova a seguirlo ma si ferma sempre al ponte, perché ha paura del buio.",
			"fact_verb": &"odd_habit", "fact_object": &"amante_che_non_ce",
			"told_as": "{s} crede che il marito abbia l'amante, e di notte prova a seguirlo",
			"vague_as": ["L'Ines crede che il marito abbia l'amante", "Ernesto ha l'amante"],
			"known_by": [&"rosa"],
			"stake": 25.0, "cover": "Non riuscivo a dormire, ho fatto due passi.",
			"aftermath": [&"gelosia", &"sollievo"],
		}, [
			S.evidence(&"lista_di_nomi", &"lista_di_nomi", &"casa_ernesto", 50.0, "Nella scatola del cucito una lista di nomi di donne, quasi tutti con una croce sopra."),
			S.told(&"hai_visto_mio_marito@amante_che_non_ce", &"hai_visto_mio_marito", 30.0, "Ines ti ha chiesto se hai visto suo marito con qualcuno."),
			S.witnessed(&"ines_al_ponte", &"seguire_marito", &"piazzetta", 30.0, "Ines di notte segue Ernesto fino al ponte, poi torna indietro."),
			S.testimony(&"rosa@amante_che_non_ce", &"rosa", 30.0, "Rosa: l'Ines è convinta che Ernesto abbia un'altra."),
		]),
		S.secret(&"gia_sposata", &"ines", {
			"title": "Ines era già sposata", "vague_title": "La vita di Ines prima", "kind": Secret.Kind.DARK,
			"description": "A ventidue anni ha sposato un uomo a Genova ed è scappata. Non ha mai divorziato: il matrimonio con Ernesto non vale.",
			"fact_verb": &"bigamy", "fact_object": &"gia_sposata",
			"told_as": "{s} era già sposata a Genova e non ha mai divorziato",
			"vague_as": ["L'Ines è scappata da qualcuno, a Genova", "L'Ines ha un figlio a Genova"],
			"stake": 90.0, "cover": "Sono venuta su da Genova per lavorare, non avevo nessuno.",
			"aftermath": [&"gelosia", &"rompe_coppia", &"giustizia"],
		}, [
			S.evidence(&"foto_di_nozze", &"foto_di_nozze", &"casa_ernesto", 60.0, "Nel doppiofondo della scatola del cucito, una foto di nozze: Ines giovane con un altro uomo."),
			S.place(&"lettera_avvocato_genova", &"lettera_avvocato_genova", &"osteria", 35.0, "Una lettera di un avvocato di Genova per Ines, passata dall'osteria."),
			S.testimony(&"don_livio@gia_sposata", &"don_livio", 20.0, "Don Livio: su Ines c'è una cosa che non può dire, e si vede che gli pesa."),
			S.told(&"prima_di_pianvecchio@gia_sposata", &"prima_di_pianvecchio", 20.0, "Quando le chiedi di Genova, Ines cambia discorso troppo in fretta."),
		]),
		S.secret(&"nonna_cesira", &"ines", {
			"title": "Nonna Cesira è Ines", "vague_title": "Chi è Nonna Cesira", "kind": Secret.Kind.ABSURD,
			"description": "La \"Nonna Cesira\" della rubrica di cucina sulla rivista che tutti leggono è lei, e vince premi con le ricette che copia da Rosa. Rosa odia Nonna Cesira.",
			"fact_verb": &"lied_about_self", "fact_object": &"nonna_cesira",
			"told_as": "{s} è la Nonna Cesira della rivista, e le ricette le copia da Rosa",
			"vague_as": ["Qualcuno in paese scrive sulla rivista"],
			"known_by": [&"pina"],
			"stake": 25.0, "cover": "Io quella rivista la leggo e basta.",
			"aftermath": [&"scena", &"sollievo"],
		}, [
			S.evidence(&"assegno_cesira", &"assegno_cesira", &"casa_ernesto", 55.0, "Un assegno di un premio di cucina intestato a \"Cesira\", in casa di Ines."),
			S.place(&"buste_cesira", &"buste_cesira", &"negozio", 25.0, "In negozio arrivano buste per \"Nonna Cesira, fermo posta Pianvecchio\"."),
			S.place(&"rivista_segnata", &"rivista_segnata", &"casa_ernesto", 20.0, "La rivista aperta sulla rubrica di Nonna Cesira, con le correzioni a matita."),
			S.testimony(&"pina@nonna_cesira", &"pina", 35.0, "La Pina: gli assegni di Nonna Cesira li ritira sempre la stessa persona."),
		]),
		# vecchie bozze (storia scartata): le nominano ancora gli argomenti dei dialoghi;
		# vanno via quando gli argomenti vengono riscritti sulla storia approvata
		S.draft(&"copre_michele", &"ines", "Ines sa delle notti di Michele", "Ines non parla volentieri di Michele",
			"Sa che Michele esce di notte e va nel bosco, e lo sa anche Ernesto. Fanno finta tutti e due che sia un bambino normale e non ne parlano con nessuno."),
	]
