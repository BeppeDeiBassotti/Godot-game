extends RefCounted
## I segreti di ettore, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"specializzazione", &"ettore", {
			"title": "Il diploma del dottore è di suo cugino", "vague_title": "Il diploma del dottore", "kind": Secret.Kind.DARK,
			"description": "Non si è mai laureato: gli è mancato l'ultimo esame. Il diploma appeso in ambulatorio è di suo cugino, che si chiama come lui.",
			"fact_verb": &"fakes_profession", "fact_object": &"specializzazione",
			"told_as": "{s} non si è mai laureato: il diploma in ambulatorio è di suo cugino",
			"vague_as": ["Il dottore non è un dottore"],
			"stake": 90.0, "cover": "La specializzazione l'ho fatta a Pavia.",
			"aftermath": [&"perde_posto", &"nega_per_sempre", &"giustizia"],
		}, [
			S.evidence(&"lettera_del_cugino", &"lettera_del_cugino", &"casa_ettore", 55.0, "Una lettera: \"Caro Ettore, quando mi ridai la laurea? Tuo cugino Ettore.\""),
			S.place(&"diploma_anno_sbagliato", &"diploma_anno_sbagliato", &"ambulatorio", 35.0, "Sul diploma in ambulatorio l'anno di nascita è di dieci anni prima del suo."),
			S.told(&"dove_ti_sei_laureato@specializzazione", &"dove_ti_sei_laureato", 15.0, "\"A Pavia.\" La settimana scorsa era Torino."),
		]),
		S.secret(&"bara", &"ettore", {
			"title": "La bara del dottore", "vague_title": "Il ripostiglio dell'ambulatorio", "kind": Secret.Kind.ABSURD,
			"description": "Si è comprato la bara e la tiene nel ripostiglio dell'ambulatorio. Ogni tanto ci dorme dentro, per abituarsi.",
			"fact_verb": &"odd_habit", "fact_object": &"bara",
			"told_as": "{s} tiene una bara nel ripostiglio dell'ambulatorio, e ogni tanto ci dorme",
			"vague_as": ["Il dottore dorme in una bara"],
			"stake": 25.0, "cover": "È un armadio per le lenzuola.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"bara_nel_ripostiglio", &"bara_nel_ripostiglio", &"ambulatorio", 60.0, "Nel ripostiglio dell'ambulatorio c'è una bara, con dentro un cuscino e una coperta."),
			S.place(&"ricevuta_pompe_funebri", &"ricevuta_pompe_funebri", &"casa_ettore", 30.0, "Una ricevuta delle pompe funebri: \"modello Riposo, noce, consegna a domicilio\"."),
			S.witnessed(&"dorme_nella_bara", &"dormire_nella_bara", &"ambulatorio", 40.0, "Il dottore dorme nella bara, con le mani incrociate."),
		]),
		S.secret(&"carte_segnate", &"ettore", {
			"title": "Le carte segnate", "vague_title": "La fortuna del dottore", "kind": Secret.Kind.SMALL,
			"description": "Al giovedì vince perché bara: il mazzo è segnato. È così che Gigi perde l'incasso.",
			"fact_verb": &"swindles", "fact_object": &"carte_segnate",
			"told_as": "{s} alle carte del giovedì bara con un mazzo segnato",
			"vague_as": ["Alle carte qualcuno bara"],
			"stake": 55.0, "cover": "È statistica, caro.",
			"aftermath": [&"rimedia", &"scena"],
		}, [
			S.evidence(&"mazzo_segnato", &"mazzo_segnato", &"ambulatorio", 60.0, "Nella borsa del dottore un mazzo di carte con dei puntini d'ago sul dorso."),
			S.witnessed(&"lente_in_tasca", &"carte", &"osteria", 25.0, "Durante le carte il dottore tira fuori una lente \"per leggere\", ma non legge niente."),
			S.testimony(&"don_livio@carte_segnate", &"don_livio", 20.0, "Don Livio: il dottore vince troppo perché sia la Provvidenza."),
		]),
	]
