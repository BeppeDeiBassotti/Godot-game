extends RefCounted
## I segreti di toni (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"bosco_di_notte", &"toni", "Tóni vede Michele nel bosco di notte", "Tóni di notte vede qualcosa dalla baita",
			"Di notte, dalla baita, vede Michele che gira da solo per il bosco. Non l'ha mai detto a nessuno, nemmeno a Ernesto."),
	]
