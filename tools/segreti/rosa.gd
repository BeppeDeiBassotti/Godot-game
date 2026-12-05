extends RefCounted
## I segreti di rosa (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"posta_aperta", &"rosa", "La posta aperta e l'osteria in vendita", "Rosa sa troppo della posta degli altri",
			"Apre la posta degli altri prima di consegnarla. Tratta di nascosto la vendita dell'osteria a una società che vuole riaprire la miniera.", [
			S.item(&"lettere_altrui@posta_aperta", &"lettere_altrui", 35.0, ""),
			S.item(&"offerta_societa@posta_aperta", &"offerta_societa", 35.0, ""),
		]),
	]
