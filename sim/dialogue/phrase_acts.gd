class_name PhraseActs
extends RefCounted
## Gli "atti": cosa vuole fare il giocatore con una frase scritta a mano. Sono le
## etichette che un PhraseReader mette in Claim.act (le stesse su cui è addestrato il
## mini-modello: tools/frasi/genera_frasi.py). Un atto nuovo: una costante qui, i suoi
## modelli nel generatore, e un caso in FreeTalk.route().

# Rispondere di una cosa d'altri (le mosse di Challenge).
const FOUND := &"trovato"
const GIVEN := &"ricevuto"
const MINE := &"mio"
const RETURN := &"rendo"
const REFUSE := &"rifiuto"
# Due chiacchiere.
const HOW_ARE_YOU := &"come_va"
const WHAT_DOING := &"cosa_fai"
const NEWS := &"novita"
const GOODBYE := &"congedo"
const INSULT := &"insulto"
const SORRY := &"scusa"
const JOKE := &"scherzo"
const PRAISE := &"complimento"
const BLUNT := &"schietto"
# Domande.
const ASK_WHERE := &"chiede_dove"
const ASK_OPINION := &"chiede_opinione"
const ASK_BOND := &"chiede_rapporto"
const ASK_PLACE := &"chiede_posto"
const VERIFY := &"verifica"
const LIFE_GOAL := &"scopo"
# Voci, richieste, risposte.
const TELL := &"racconta"
const ENTER := &"entrare"
const FAVOUR := &"favore"
const YES := &"si"
const NO := &"no"
# Mettere pressione o toglierla.
const THREAT := &"minaccia"
## Una minaccia sul serio ("Ti ammazzo"), solo dalla riga di "Cambia registro…": è una
## minaccia vera anche a mani vuote (PressTalk.VERB_THREAT).
const DEATH_THREAT := &"minaccia_morte"
const CALM := &"calma"
const ACCUSE := &"accusa"
# Parole grosse e parole dolci.
const SWEAR := &"parolaccia"
const FLIRT := &"flirt"
const OFF_TOPIC := &"fuori_tema"
# Commercio (TradeTalk). Per ora li riconoscono solo le parole chiave: il mini-modello
# non li conosce ancora (ModelReader non li sovrascrive, vedi TRADE).
const BUY := &"compra"
const SELL := &"vende"
const OFFER := &"offerta"
const TRADE: Array[StringName] = [BUY, SELL, OFFER]

## Atto -> mossa di Challenge.
const MOVES := {
	FOUND: Challenge.Move.FOUND, GIVEN: Challenge.Move.GIVEN, MINE: Challenge.Move.MINE,
	RETURN: Challenge.Move.RETURN, REFUSE: Challenge.Move.REFUSE,
}
## Toni.
const POLITE := &"cortese"
const NEUTRAL := &"neutro"
const ROUGH := &"brusco"


static func for_move(move: int) -> StringName:
	for act: StringName in MOVES:
		if MOVES[act] == move:
			return act
	return &""
