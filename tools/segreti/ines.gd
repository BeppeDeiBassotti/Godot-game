extends RefCounted
## I segreti di ines (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"copre_michele", &"ines", "Ines sa delle notti di Michele", "Ines non parla volentieri di Michele",
			"Sa che Michele esce di notte e va nel bosco, e lo sa anche Ernesto. Fanno finta tutti e due che sia un bambino normale e non ne parlano con nessuno."),
	]
