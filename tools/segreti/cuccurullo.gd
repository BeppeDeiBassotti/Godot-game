extends RefCounted
## I segreti di cuccurullo (bozze spostate da tools/build_npcs.gd: il thread dei dati le riscrive).

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.draft(&"punizione", &"cuccurullo", "L'appuntato è quassù per punizione", "L'appuntato non è quello che scrive a casa",
			"L'hanno mandato quassù per punizione, dopo un pasticcio a Napoli. Alla madre scrive che è maresciallo e che comanda una stazione grande."),
		S.draft(&"reperti", &"cuccurullo", "I reperti che spariscono", "L'armadio dei reperti si svuota",
			"La cocaina dell'armadio dei reperti la sta finendo lui, una riga alla volta.", [
			S.item(&"cocaina@reperti", &"cocaina", 35.0, ""),
		]),
	]
