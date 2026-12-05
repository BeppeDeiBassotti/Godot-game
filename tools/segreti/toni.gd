extends RefCounted
## I segreti di toni, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"canapaia", &"toni", {
			"title": "La canapa di Tóni è da vendere", "vague_title": "La canapaia di Tóni", "kind": Secret.Kind.SMALL,
			"description": "Coltiva molta più canapa di quella che fuma, e il resto lo dà a Bill da vendere.",
			"fact_verb": &"deals", "fact_object": &"canapaia",
			"told_as": "{s} coltiva canapa da vendere, e la vende Bill",
			"vague_as": ["Tóni vende erba"],
			"known_by": [&"bill"],
			"stake": 55.0, "cover": "È per le bestie, fa bene alle capre.",
			"aftermath": [&"smette", &"giustizia"],
		}, [
			S.evidence(&"cime_in_soffitta", &"cime_in_soffitta", &"baita_margaro", 55.0, "Nella soffitta della baita cime di canapa a seccare: troppe per un uomo solo."),
			S.place(&"canapaia_grande", &"canapaia_grande", &"canapaia", 25.0, "La canapaia di Tóni è grande come un campo di patate."),
			S.witnessed(&"sacchetto_a_bill", &"dare_sacchetto", &"riparo_bill", 35.0, "Tóni passa un sacchetto a Bill e prende dei soldi."),
			S.testimony(&"bill@canapaia", &"bill", 30.0, "Bill: la roba buona \"scende dall'alpeggio, capo\"."),
		]),
		S.secret(&"toma_per_il_lungo", &"toni", {
			"title": "La toma per il Lungo", "vague_title": "La toma sul sasso", "kind": Secret.Kind.ABSURD,
			"description": "Ogni sera lascia una fetta di toma al limite del bosco, per il Lungo, da quando ha visto delle luci sul sentiero della miniera. La mattina la toma non c'è più.",
			"fact_verb": &"odd_habit", "fact_object": &"toma_per_il_lungo",
			"told_as": "{s} ogni sera lascia una fetta di toma al limite del bosco, per il Lungo",
			"vague_as": ["Tóni dà da mangiare al Lungo"],
			"stake": 25.0, "cover": "È per le volpi.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"toma_sul_sasso", &"toma_sul_sasso", &"alpeggio", 50.0, "Al tramonto, su un sasso al limite del bosco, una fetta di toma su una foglia."),
			S.witnessed(&"lascia_la_toma", &"lasciare_toma", &"alpeggio", 35.0, "Tóni posa la toma sul sasso, si toglie il cappello e se ne va senza voltarsi."),
			S.told(&"le_luci_del_lungo@toma_per_il_lungo", &"le_luci_del_lungo", 30.0, "Tóni ti ha raccontato delle luci del Lungo sul sentiero della miniera."),
		]),
		S.secret(&"larice", &"toni", {
			"title": "Il larice di Tóni", "vague_title": "La moglie di Tóni", "kind": Secret.Kind.DARK,
			"description": "Tutti dicono che la moglie nel '79 è scappata con un francese. È morta cadendo dal dirupo durante una lite; lui l'ha seppellita sotto il larice dell'alpeggio e ha raccontato che era scappata.",
			"fact_verb": &"killed", "fact_object": &"larice",
			"told_as": "la moglie di {s} non è scappata in Francia: è morta durante una lite, e lui l'ha seppellita sotto il larice",
			"vague_as": ["La moglie di Tóni non è mai arrivata in Francia"],
			"stake": 90.0, "cover": "È scappata con un francese nel '79.",
			"aftermath": [&"giustizia", &"nega_per_sempre"],
		}, [
			S.evidence(&"fede_sotto_il_larice", &"fede_sotto_il_larice", &"alpeggio", 60.0, "Scavando sotto il larice dell'alpeggio: una fede d'oro, e non solo quella."),
			S.witnessed(&"mai_sotto_il_larice", &"evitare_larice", &"alpeggio", 20.0, "Tóni fa il giro largo: sotto quel larice non si siede mai."),
			S.told(&"tua_moglie_ti_scrive@larice", &"tua_moglie_ti_scrive", 20.0, "Dalla Francia, in quarant'anni, neanche una cartolina."),
		]),
		# vecchie bozze (storia scartata): le nominano ancora gli argomenti dei dialoghi;
		# vanno via quando gli argomenti vengono riscritti sulla storia approvata
		S.draft(&"bosco_di_notte", &"toni", "Tóni vede Michele nel bosco di notte", "Tóni di notte vede qualcosa dalla baita",
			"Di notte, dalla baita, vede Michele che gira da solo per il bosco. Non l'ha mai detto a nessuno, nemmeno a Ernesto."),
	]
