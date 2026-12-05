extends RefCounted
## I segreti di don_livio (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"senza_fede", &"don_livio", "Il parroco che non crede più", "Don Livio e la campana: qualcosa non torna",
			"Non crede più in Dio da anni. Sa che la campana che suona da sola non è opera sua, ma lascia credere al miracolo.", [
			S.item(&"diario_parroco@senza_fede", &"diario_parroco", 35.0, ""),
			S.item(&"busta_offerte@senza_fede", &"busta_offerte", 35.0, ""),
		]),
	]
