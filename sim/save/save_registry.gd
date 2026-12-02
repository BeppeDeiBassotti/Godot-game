class_name SaveRegistry
extends RefCounted
## Il registro dei salvataggi: ogni sistema registra una sezione con il suo nome, una
## funzione che restituisce i suoi dati (Dictionary) e una che li rimette a posto.
## Il registro non sa niente di gioco: raccoglie le sezioni in un unico Dictionary
## e al caricamento le richiama in ordine (`order` più basso = prima).
##
## Per aggiungere un sistema (bisogni del giocatore, soldi, ...):
##   SaveSystem.register(&"soldi", _salva_soldi, _carica_soldi, 60)
## dove `_salva_soldi() -> Dictionary` e `_carica_soldi(d: Dictionary) -> void`.
## Una sezione che manca in un salvataggio vecchio viene caricata con {}: il
## caricatore deve usare d.get("campo", predefinito).

## Versione della forma del file: sale di 1 quando cambia (vedi migrate()).
const FORMAT := 1

## id -> {save: Callable, load: Callable, order: int}
var _sections: Dictionary = {}


func register(id: StringName, saver: Callable, loader: Callable, order: int = 100) -> void:
	_sections[id] = {"save": saver, "load": loader, "order": order}


func has(id: StringName) -> bool:
	return _sections.has(id)


## Le sezioni nell'ordine di caricamento.
func ordered() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _sections:
		ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var oa: int = _sections[a]["order"]
		var ob: int = _sections[b]["order"]
		return oa < ob if oa != ob else String(a) < String(b))
	return ids


## Tutto il salvataggio: intestazione `header` più una voce per sezione, già "piatta" per JSON.
func collect(header: Dictionary = {}) -> Dictionary:
	var sections := {}
	for id in ordered():
		var data: Variant = (_sections[id]["save"] as Callable).call()
		sections[String(id)] = SaveCodec.plain(data if data is Dictionary else {})
	var out := header.duplicate()
	out["format"] = FORMAT
	out["sections"] = sections
	return out


## Rimette a posto ogni sezione registrata. Restituisce un messaggio d'errore, o "".
func apply(data: Dictionary) -> String:
	var format := int(data.get("format", 0))
	if format > FORMAT:
		return "Il salvataggio è di una versione più nuova del gioco."
	data = migrate(data)
	var sections: Dictionary = data.get("sections", {})
	for id in ordered():
		var part: Variant = sections.get(String(id), {})
		(_sections[id]["load"] as Callable).call(part if part is Dictionary else {})
	return ""


## Porta un salvataggio vecchio alla forma di oggi, un salto alla volta.
## Per il formato 2: `if int(data.format) == 1: data = _from_1_to_2(data)`.
static func migrate(data: Dictionary) -> Dictionary:
	return data
