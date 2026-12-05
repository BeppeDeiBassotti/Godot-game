extends RefCounted
## I segreti di cuccurullo, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"reperti", &"cuccurullo", {
			"title": "I reperti che spariscono", "vague_title": "L'armadio dei reperti", "kind": Secret.Kind.DARK,
			"description": "La cocaina dell'armadio dei reperti la sta finendo lui, una riga alla volta.",
			"fact_verb": &"embezzled", "fact_object": &"reperti",
			"told_as": "{s} la cocaina dei reperti se la tira lui",
			"vague_as": ["L'appuntato tira su col naso un po' troppo"],
			"stake": 90.0, "cover": "Il naso cola per il freddo, qui si gela.",
			"aftermath": [&"perde_posto", &"giustizia"],
		}, [
			S.evidence(&"registro_corretto", &"registro_corretto", &"caserma", 55.0, "Il registro dei reperti: i grammi sono corretti a penna, ogni settimana un po' meno."),
			S.place(&"sacchetto_leggero", &"sacchetto_leggero", &"caserma", 25.0, "Il sacchetto dei reperti è mezzo vuoto, e il sigillo è rifatto."),
			S.witnessed(&"tira_su", &"sniffare", &"caserma", 40.0, "L'appuntato, chino sulla scrivania, e non stava scrivendo."),
		]),
		S.secret(&"punizione", &"cuccurullo", {
			"title": "L'appuntato è quassù per punizione", "vague_title": "Perché l'appuntato è qui", "kind": Secret.Kind.SMALL,
			"description": "L'hanno mandato quassù per punizione: a Napoli ha arrestato per sbaglio il nipote del questore. Alla madre scrive che è maresciallo e comanda una stazione grande.",
			"fact_verb": &"lied_about_self", "fact_object": &"punizione",
			"told_as": "{s} è quassù per punizione, e alla madre scrive che è maresciallo",
			"vague_as": ["L'appuntato l'hanno punito"],
			"stake": 55.0, "cover": "Ho chiesto io la montagna, per l'aria.",
			"aftermath": [&"vergogna"],
		}, [
			S.evidence(&"foglio_di_trasferimento", &"foglio_di_trasferimento", &"caserma", 55.0, "Un foglio di trasferimento: \"per motivi disciplinari\"."),
			S.place(&"lettere_a_mamma", &"lettere_a_mamma", &"casa_cuccurullo", 30.0, "Brutte copie di lettere: \"Cara mammà, qui comando quaranta uomini.\""),
			S.testimony(&"rosa@punizione", &"rosa", 20.0, "Rosa: l'appuntato a casa scrive cose che qui non si vedono."),
		]),
		S.secret(&"bergamo", &"cuccurullo", {
			"title": "L'appuntato è di Bergamo", "vague_title": "L'accento dell'appuntato", "kind": Secret.Kind.ABSURD,
			"description": "Non è napoletano: è di Bergamo. L'accento l'ha imparato dai film, perché pensava che un carabiniere napoletano fosse più simpatico. Mammà al telefono risponde in bergamasco.",
			"fact_verb": &"lied_about_self", "fact_object": &"bergamo",
			"told_as": "{s} non è napoletano: è di Bergamo, e l'accento l'ha imparato dai film",
			"vague_as": ["L'appuntato non è napoletano"],
			"stake": 25.0, "cover": "Napoli nel cuore, sempre.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"carta_d_identita_appuntato", &"carta_d_identita_appuntato", &"casa_cuccurullo", 60.0, "La carta d'identità dell'appuntato: nato a Treviglio, provincia di Bergamo."),
			S.overheard(&"telefonata_con_mamma", &"telefonata_con_mamma", 40.0, "Al telefono con mammà l'appuntato parla bergamasco stretto."),
			S.told(&"di_dove_sei@bergamo", &"di_dove_sei", 15.0, "Di Napoli l'appuntato conosce solo le cose che si vedono nei film."),
		]),
	]
