extends RefCounted
## I segreti di chiara (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"trasferimento", &"chiara", "La maestra ha chiesto il trasferimento", "La maestra aspetta una lettera",
			"Ha chiesto il trasferimento in città e aspetta la lettera, che passa per le mani di Rosa."),
	]
