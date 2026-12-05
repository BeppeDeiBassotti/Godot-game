extends RefCounted
## I segreti di bill (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"lattina", &"bill", "La lattina di Bill", "Bill mette via delle monete",
			"Le monete dell'elemosina non le spende tutte: una parte la mette in una lattina sotto il sacco a pelo, e non dice per chi."),
	]
