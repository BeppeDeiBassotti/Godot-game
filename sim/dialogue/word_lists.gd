class_name WordLists
extends Resource
## Le parole che il giocatore scrive e che fanno scattare una parolaccia o un insulto.
## Stanno in `data/dialogue/parole.tres`, che si cambia dalla scheda «Dialoghi» →
## «Parole» dell'editor. Ogni parola si cerca nella frase già normalizzata (minuscole,
## senza accenti né punteggiatura) e vale anche dentro una parola più lunga: «stronz»
## prende stronzo, stronza, stronzate. Uno spazio davanti o dietro (nell'editor «_»)
## vuol dire "parola intera da quel lato": «porco » non prende «porcospino».
##
## swears   parolacce dette così, non contro chi ascolta (CrudeTalk.swear)
## insults  insulti a chi ascolta (PhraseActs.INSULT)
## vulgar   parole che fanno di un insulto un insulto pesante (CrudeTalk.is_vulgar),
##          e rendono volgare un nome che il giocatore si dà
## Il mini-modello delle frasi riconosce gli insulti anche senza queste parole; le
## parole qui valgono sempre quando il modello non è sicurissimo del contrario.

const PATH := "res://data/dialogue/parole.tres"

const DEFAULT_SWEARS: Array[String] = ["cazzo", "merda", "minchia", "porca ", "porco ", "mannaggia", "che palle"]
const DEFAULT_INSULTS: Array[String] = [
	"idiota", "stupido", "cretino", "imbecille", "antipatic", "a quel paese", "scemo", "rimbambit", "stronz",
	"coglione", "vaffanculo", "bastardo", "testa di cazzo", "pezzo di merda", "a cagare", "fottiti",
]
const DEFAULT_VULGAR: Array[String] = [
	"stronz", "coglion", "cazzo", "merda", "vaffa", "fanculo", "in culo", "bastard", "puttan", "troia", "zoccola",
	"cagare", "fottiti", "si fotta", "carogna", "porco", "deficiente", "rincoglionit",
]

@export var swears: Array[String] = []
@export var insults: Array[String] = []
@export var vulgar: Array[String] = []

static var _current: WordLists


## Gli elenchi in uso: il file di dati se c'è, se no quelli di serie.
static func current() -> WordLists:
	if _current == null:
		var r: Resource = load(PATH) if ResourceLoader.exists(PATH) else null
		_current = r as WordLists if r is WordLists else defaults()
	return _current


## Per i test e per l'editor: usa questi elenchi (null = rileggi il file).
static func use(lists: WordLists) -> void:
	_current = lists


static func defaults() -> WordLists:
	var w := WordLists.new()
	w.swears = DEFAULT_SWEARS.duplicate()
	w.insults = DEFAULT_INSULTS.duplicate()
	w.vulgar = DEFAULT_VULGAR.duplicate()
	return w


## Pulisce un elenco scritto a mano: minuscole, niente righe vuote né doppie; gli spazi
## ai lati restano (vogliono dire "parola intera").
static func clean(words: Array) -> Array[String]:
	var out: Array[String] = []
	for raw: Variant in words:
		var w := String(raw).to_lower()
		var lead := w.begins_with(" ")
		var trail := w.ends_with(" ")
		var core := KeywordReader.normalise(w)
		if core == "":
			continue
		var final := (" " if lead else "") + core + (" " if trail else "")
		if not out.has(final):
			out.append(final)
	return out


## La parola trovata in `normalised` (già passata da KeywordReader.normalise), o "".
static func find_in(normalised: String, words: Array[String]) -> String:
	var t := " %s " % normalised
	for w in words:
		var core := w.strip_edges()
		if core == "":
			continue
		if t.contains((" " if w.begins_with(" ") else "") + core + (" " if w.ends_with(" ") else "")):
			return core
	return ""
