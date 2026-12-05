extends RefCounted
## I segreti di ottavio (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"lampada", &"ottavio", "La lampada della miniera nascosta in stalla", "Ottavio nasconde qualcosa in stalla",
			"Sostiene che Ginevra gli dice delle cose, spesso vere. Ha trovato in miniera una lampada con un nome inciso e la tiene nascosta in stalla."),
	]
