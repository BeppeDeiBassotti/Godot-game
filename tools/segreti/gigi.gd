extends RefCounted
## I segreti di gigi (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"padre_nino", &"gigi", "Gigi è il padre di Nino", "Gigi guarda Nino in un modo strano",
			"È il padre di Nino, il figlio della Pina. Rosa non lo sa. E il giovedì si gioca a carte, di nascosto, l'incasso della settimana."),
	]
