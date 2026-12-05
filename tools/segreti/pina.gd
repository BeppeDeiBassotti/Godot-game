extends RefCounted
## I segreti di pina (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"quaderno_debiti", &"pina", "Il quaderno dei debiti della Pina", "La Pina tiene un quaderno sotto il banco",
			"Tiene un quaderno con i debiti di tutti: chi le deve soldi e quanto. Sa che il padre di Nino è Gigi, il marito di Rosa, e lo tace."),
	]
