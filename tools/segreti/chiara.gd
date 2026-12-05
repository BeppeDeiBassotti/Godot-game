extends RefCounted
## I segreti di chiara, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"trasferimento", &"chiara", {
			"title": "La maestra ha chiesto il trasferimento", "vague_title": "La lettera della maestra", "kind": Secret.Kind.SMALL,
			"description": "Ha chiesto il trasferimento in città. La risposta, accettata, è arrivata da settimane, ma Rosa l'ha tenuta nel cassetto: senza maestra la scuola chiude e l'osteria perde clienti.",
			"fact_verb": &"lied_about_self", "fact_object": &"trasferimento",
			"told_as": "{s} ha chiesto il trasferimento in città, e la risposta ce l'ha Rosa nel cassetto",
			"vague_as": ["La maestra se ne va"],
			"known_by": [&"rosa"],
			"stake": 55.0, "cover": "Io qui sto benissimo.",
			"aftermath": [&"scena"],
		}, [
			S.evidence(&"lettera_del_provveditorato", &"lettera_del_provveditorato", &"osteria", 60.0, "Nel cassetto dell'osteria una lettera del provveditorato per Chiara: trasferimento accettato. È lì da settimane."),
			S.witnessed(&"chiede_della_posta", &"chiedere_posta", &"osteria", 20.0, "Chiara chiede ogni giorno se c'è posta per lei."),
			S.testimony(&"rosa@trasferimento", &"rosa", 30.0, "Rosa: \"La maestra sta bene dove sta.\" L'ha detto guardando il cassetto."),
		]),
		S.secret(&"fiamma_dolomiti", &"chiara", {
			"title": "Fiamma Dolomiti", "vague_title": "Fiamma Dolomiti", "kind": Secret.Kind.ABSURD,
			"description": "Scrive romanzi rosa piccanti con lo pseudonimo Fiamma Dolomiti. L'eroe dell'ultimo, \"Il margaro selvaggio\", è chiaramente Tóni.",
			"fact_verb": &"lied_about_self", "fact_object": &"fiamma_dolomiti",
			"told_as": "{s} è Fiamma Dolomiti, quella dei romanzi piccanti, e nell'ultimo c'è Tóni",
			"vague_as": ["La maestra legge libri sconci", "C'è un libro su Tóni"],
			"stake": 55.0, "cover": "Correggo bozze per una casa editrice.",
			"aftermath": [&"vergogna", &"sollievo"],
		}, [
			S.evidence(&"bozze_del_margaro", &"bozze_del_margaro", &"casa_maestra", 60.0, "A casa della maestra le bozze de \"Il margaro selvaggio\", corrette a mano con la sua scrittura. Dedica: \"a T.\""),
			S.place(&"scaffale_fiamma", &"scaffale_fiamma", &"negozio", 20.0, "In negozio uno scaffale di romanzi di Fiamma Dolomiti. Vanno via bene."),
			S.testimony(&"pina@fiamma_dolomiti", &"pina", 20.0, "La Pina: i libri di Fiamma Dolomiti arrivano in negozio prima che in città."),
			S.told(&"che_bozze_correggi@fiamma_dolomiti", &"che_bozze_correggi", 15.0, "Chiara sa a memoria una frase de \"Il margaro selvaggio\"."),
		]),
		S.secret(&"soldi_scuola", &"chiara", {
			"title": "I soldi della scuola", "vague_title": "I soldi della scuola", "kind": Secret.Kind.DARK,
			"description": "Gioca d'azzardo sul telefono, di notte, in piazza dove c'è campo. Ha debiti con gente di Torino che le scrive lettere di minaccia, e prende dal fondo della scuola.",
			"fact_verb": &"embezzled", "fact_object": &"soldi_scuola",
			"told_as": "{s} gioca d'azzardo e prende i soldi dal fondo della scuola",
			"vague_as": ["Mancano soldi alla scuola", "La maestra ha debiti"],
			"stake": 90.0, "cover": "Il gasolio è aumentato.",
			"aftermath": [&"giustizia", &"perde_posto", &"rimedia"],
		}, [
			S.evidence(&"registro_del_fondo", &"registro_del_fondo", &"scuola", 50.0, "Il registro del fondo della scuola non torna: prelievi piccoli, sempre di notte."),
			S.place(&"lettere_di_minaccia", &"lettere_di_minaccia", &"casa_maestra", 35.0, "Lettere da Torino: \"Ultimo avviso, professoressa.\""),
			S.witnessed(&"telefono_di_notte", &"giocare_al_telefono", &"piazzetta", 30.0, "A notte fonda Chiara è in piazza col telefono, e non sta telefonando."),
		]),
	]
