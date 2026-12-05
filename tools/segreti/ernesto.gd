extends RefCounted
## I segreti di ernesto (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"miniera_1974", &"ernesto", "Ernesto e l'incidente del '74", "Ernesto non parla della miniera",
			"Era il caposquadra il giorno dell'incidente in miniera e ha coperto la verità. Di notte porta qualcosa all'ingresso della miniera.", [
			S.place(&"fiori_ingresso_miniera", &"fiori_ingresso_miniera", &"miniera", 35.0, "Fiori freschi all'ingresso della miniera."),
			S.item(&"lettera_ines@miniera_1974", &"lettera_ines", 35.0, ""),
			S.item(&"foto_squadra_1974@miniera_1974", &"foto_squadra_1974", 35.0, ""),
		]),
	]
