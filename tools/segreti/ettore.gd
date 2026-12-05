extends RefCounted
## I segreti di ettore (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"specializzazione", &"ettore", "Il diploma del dottore è di suo cugino", "Il diploma in ambulatorio ha qualcosa che non va",
			"Non ha mai finito la specializzazione: il diploma appeso in ambulatorio è di suo cugino, che ha lo stesso nome."),
	]
