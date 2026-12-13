extends RefCounted
## I segreti di bill, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"figlio_del_sindaco", &"bill", {
			"title": "Bill è il figlio del sindaco", "vague_title": "Chi è Bill", "kind": Secret.Kind.DARK,
			"description": "Si chiama Guglielmo Ferraris: è il figlio di Aldo. Il padre l'ha cacciato di casa dieci anni fa, e ora fa finta di non conoscerlo. Bill è tornato in paese per fargli vergogna.",
			"fact_verb": &"hides_kin", "fact_object": &"figlio_del_sindaco",
			"told_as": "{s} si chiama Guglielmo Ferraris: è il figlio del sindaco, che fa finta di non conoscerlo",
			"vague_as": ["Bill è di qui", "Il sindaco conosce Bill"],
			"involved": [&"aldo"],
			"known_by": [&"don_livio"],
			"stake": 90.0, "cover": "Sono di passaggio, capo.",
			"aftermath": [&"scena", &"vergogna"],
		}, [
			S.evidence(&"carta_d_identita_bill", &"carta_d_identita_bill", &"riparo_bill", 55.0, "Nel sacco a pelo di Bill una carta d'identità scaduta: Ferraris Guglielmo, nato a Pianvecchio."),
			S.place(&"foto_di_un_ragazzo", &"foto_di_un_ragazzo", &"casa_aldo", 30.0, "Nel cassetto del sindaco la foto di un ragazzo: ha gli occhi di Bill."),
			S.told(&"papa_da_ubriaco@figlio_del_sindaco", &"papa_da_ubriaco", 30.0, "Da ubriaco, Bill ha chiamato il sindaco \"papà\"."),
			S.testimony(&"don_livio@figlio_del_sindaco", &"don_livio", 25.0, "Don Livio: \"Quel ragazzo ha una casa, qui. Solo che è chiusa a chiave.\""),
		]),
		S.secret(&"lattina", &"bill", {
			"title": "La lattina di Bill", "vague_title": "La lattina di Bill", "kind": Secret.Kind.SMALL,
			"description": "Ha una figlia di sei anni in affido a Torino. Mette da parte le monete in una lattina per il suo compleanno e le manda un disegno ogni settimana.",
			"fact_verb": &"odd_habit", "fact_object": &"lattina",
			"told_as": "{s} ha una figlia in affido a Torino, e mette via le monete per lei",
			"vague_as": ["Bill ha dei soldi nascosti"],
			"known_by": [&"don_livio"],
			"stake": 55.0, "cover": "Spiccioli per la roba, capo.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"lattina_alla_fermata", &"lattina_alla_fermata", &"fermata", 50.0, "Dietro la panca della fermata una lattina di monete, con un biglietto: \"per Sofia, 6 anni\"."),
			S.place(&"disegni_di_bill", &"disegni_di_bill", &"riparo_bill", 30.0, "Sotto la tettoia, disegni a pastello: un cane, una casa, \"papà ti pensa\"."),
			S.testimony(&"don_livio@lattina", &"don_livio", 30.0, "Don Livio: Bill ha qualcuno a cui pensare, a Torino."),
		]),
		S.secret(&"toma_di_bill", &"bill", {
			"title": "La toma la mangia Bill", "vague_title": "Chi mangia la toma", "kind": Secret.Kind.ABSURD,
			"description": "È lui che ogni notte si mangia la toma che Tóni lascia per il Lungo.",
			"fact_verb": &"odd_habit", "fact_object": &"toma_di_bill",
			"told_as": "{s} ogni notte si mangia la toma che Tóni lascia per il Lungo",
			"vague_as": ["Il Lungo mangia la toma di Tóni"],
			"stake": 25.0, "cover": "Io? Formaggio? Mai, capo.",
			"aftermath": [&"sollievo", &"scena"],
		}, [
			S.witnessed(&"prende_la_toma", &"prendere_toma", &"alpeggio", 60.0, "Di notte Bill sale al sasso, prende la toma e la mangia tornando giù."),
			S.evidence(&"briciole_di_toma", &"briciole_di_toma", &"riparo_bill", 40.0, "Sotto la tettoia di Bill, croste di toma con il marchio dell'alpeggio di Tóni."),
			S.told(&"sai_di_formaggio@toma_di_bill", &"sai_di_formaggio", 20.0, "Bill sa di formaggio, e dice che è il sapone."),
		]),
	]
