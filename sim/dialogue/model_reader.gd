class_name ModelReader
extends KeywordReader
## Il lettore con il mini-modello: l'atto e il tono li dice PhraseModel (capisce molti
## più modi di dire delle parole chiave e regge gli errori di battitura); chi, dove e
## quando restano alle tabelle di KeywordReader, che per nomi e posti sono esatte.
## Se il modello non c'è o non è sicuro, vale quello che hanno capito le parole chiave.

## Sotto questa sicurezza il modello non viene ascoltato.
const SURE := 0.55
## Sopra questa vince anche quando le parole chiave dicono altro.
const VERY_SURE := 0.8

## Atti che costano cari se capiti male: servono quasi certezze.
const RISKY: Array[StringName] = [PhraseActs.THREAT, PhraseActs.INSULT, PhraseActs.ACCUSE, PhraseActs.FLIRT]

var model: PhraseModel


func _init(p_model: PhraseModel = null) -> void:
	model = p_model


func read(text: String, lexicon: PhraseReader.Lexicon) -> Claim:
	var c := super.read(text, lexicon)
	if model == null or not model.is_ready() or PhraseActs.TRADE.has(c.act):
		return c  # comprare e vendere il modello non li conosce ancora: valgono le parole chiave
	var res := model.classify(for_model(text, lexicon))
	var act: StringName = res["act"]
	var sure: float = res["confidence"]
	c.tone = res["tone"]
	if act == &"" or sure < SURE:
		return c
	if c.act != &"" and c.act != act and sure < VERY_SURE:
		return c
	if RISKY.has(act) and sure < VERY_SURE:
		return c
	c.act = act
	c.confidence = sure
	c.move = int(PhraseActs.MOVES.get(act, -1))
	return c


## La frase come la vuole il modello: normalizzata e con "xnome" al posto dei nomi
## degli abitanti (così vale per chiunque, anche per un abitante nuovo).
static func for_model(text: String, lexicon: PhraseReader.Lexicon) -> String:
	var t := " %s " % normalise(text)
	var calls: Array[String] = []
	for id: StringName in lexicon.names:
		calls.append(normalise(String(lexicon.names[id])))
		calls.append(normalise(String(id).replace("_", " ")))
	calls.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for n in calls:
		if n != "":
			t = t.replace(" %s " % n, " xnome ")
	return t.strip_edges()
