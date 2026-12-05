extends RefCounted
## I segreti di giulia (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"nonno_miniera", &"giulia", "Giulia indaga sul nonno morto in miniera", "Giulia fa troppe domande sulla miniera",
			"Suo nonno morì nell'incidente in miniera e lei sta indagando. Ha perso il lavoro a Milano e non lo dice.", [
			S.item(&"taccuino_giulia@nonno_miniera", &"taccuino_giulia", 35.0, ""),
			S.item(&"foto_nonno@nonno_miniera", &"foto_nonno", 35.0, ""),
			S.item(&"lettera_licenziamento@nonno_miniera", &"lettera_licenziamento", 35.0, ""),
		]),
	]
