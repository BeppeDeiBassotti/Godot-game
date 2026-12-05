extends RefCounted
## I segreti di aldo (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"comune_cancellato", &"aldo", "Il Comune che non esiste più", "Le carte del sindaco hanno qualcosa di strano",
			"Pianvecchio è stato cancellato dalle carte della provincia anni fa per un errore, e lui non l'ha mai detto a nessuno: le ordinanze non valgono niente e lo stipendio se lo paga da solo."),
	]
