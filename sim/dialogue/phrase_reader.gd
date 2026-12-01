class_name PhraseReader
extends RefCounted
## Chi traduce una frase scritta dal giocatore in un Claim. È solo un traduttore: non
## decide se la frase è vera, credibile o furba (quello è ClaimJudge). La versione di
## serie è KeywordReader, che cerca parole chiave. Un'altra (per esempio un modello
## linguistico) è una sottoclasse con lo stesso read(): si mette in
## DialogueSession.reader e il resto del gioco non cambia.

## Quello che il lettore deve sapere del mondo per riconoscere nomi e posti.
class Lexicon:
	extends RefCounted
	## id dell'abitante -> nome da mostrare.
	var names: Dictionary = {}
	## id dei luoghi che esistono.
	var places: Array[StringName] = []
	## Il padrone della cosa di cui si parla ("lui", "il padrone").
	var owner: StringName = &""
	## Chi ascolta ("lei", "tu").
	var listener: StringName = &""
	## L'ora adesso (0..24), per "stamattina" e "ieri sera".
	var hour: float = 12.0


## Da sovrascrivere. Restituisce sempre un Claim (vuoto se non ha capito niente).
func read(text: String, _lexicon: Lexicon) -> Claim:
	var c := Claim.new()
	c.text = text
	return c
