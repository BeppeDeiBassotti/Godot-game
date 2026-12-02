class_name Claim
extends RefCounted
## Un'affermazione del giocatore su una cosa che ha addosso: cosa sostiene (una mossa
## di Challenge), dove, quando e chi c'entra. È il punto d'incontro tra le parole e la
## simulazione: una riga già scritta, una frase battuta a mano letta da PhraseReader, o
## domani un modello linguistico producono tutti un Claim, e a giudicarlo è sempre e
## solo ClaimJudge con quello che l'abitante sa. Vedi docs/schede/11_dialoghi.md, sezione 2e.

## Ore fa per le parole del tempo (le usano il lettore e le righe già scritte).
const JUST_NOW := 0.5
const LONG_AGO := 2000.0
## Come si chiama ogni atto quando si mostra al giocatore com'è stata capita la frase.
const ACT_WORDS := {
	&"come_va": "chiedi come va", &"cosa_fai": "chiedi cosa fa", &"novita": "chiedi le novità", &"congedo": "saluti",
	&"insulto": "un insulto", &"scusa": "chiedi scusa", &"scherzo": "una battuta", &"complimento": "un complimento",
	&"schietto": "parli chiaro", &"chiede_dove": "chiedi dov'è", &"chiede_opinione": "chiedi cosa ne pensa",
	&"chiede_rapporto": "chiedi in che rapporti sono", &"chiede_posto": "chiedi di un posto", &"verifica": "chiedi se è vero",
	&"scopo": "chiedi cosa vuole dalla vita", &"racconta": "racconti una voce", &"entrare": "chiedi di entrare",
	&"favore": "chiedi un favore", &"si": "dici di sì", &"no": "dici di no", &"minaccia": "una minaccia",
	&"calma": "cerchi di calmarlo", &"accusa": "un'accusa", &"parolaccia": "una parolaccia", &"flirt": "fai il filo", &"fuori_tema": "non c'entra niente",
	&"compra": "vuoi comprare", &"vende": "vuoi vendere", &"offerta": "fai un'offerta",
}

## Challenge.Move, oppure -1 se la frase non dice cosa sostiene.
var move: int = -1
## Il luogo nominato (id), &"" se non l'ha detto.
var place: StringName = &""
## Quante ore fa dice che è successo; -1 se non l'ha detto.
var hours_ago: float = -1.0
## Le parole del tempo come le ha dette ("ieri sera"), per i testi.
var when_text: String = ""
## La persona nominata (chi gliel'avrebbe dato), &"" se nessuna.
var who: StringName = &""
## Ha detto di non ricordare.
var forgot: bool = false
## La frase com'era.
var text: String = ""
## Che tipo di frase è (PhraseActs): per le frasi che non parlano di una cosa d'altri.
var act: StringName = &""
## La cifra nominata, in euro (-1 se nessuna): "ti do 5 euro".
var amount: int = -1
## Con che tono è detta (PhraseActs.POLITE / NEUTRAL / ROUGH), &"" se non si sa.
var tone: StringName = &""
## Quanto ne è sicuro chi l'ha letta (0..1).
var confidence: float = 1.0


static func make(p_move: int, p_place: StringName = &"", p_hours_ago: float = -1.0, p_when: String = "", p_who: StringName = &"") -> Claim:
	var c := Claim.new()
	c.move = p_move
	c.place = p_place
	c.hours_ago = p_hours_ago
	c.when_text = p_when
	c.who = p_who
	return c


func has_where() -> bool:
	return place != &""


func has_when() -> bool:
	return hours_ago >= 0.0


## Vero se non dice niente di utilizzabile.
func is_empty() -> bool:
	return act == &"" and move < 0 and not has_where() and not has_when() and who == &"" and not forgot


## Cosa ha capito chi ascolta, in poche parole ("trovato · in piazza · ieri"): per F3,
## per i test e per far vedere al giocatore come è stata letta la sua frase.
func summary(names: Dictionary = {}) -> String:
	var parts: PackedStringArray = []
	if move < 0 and act != &"":
		parts.append(String(ACT_WORDS.get(act, act)))
	match move:
		Challenge.Move.FOUND: parts.append("trovato")
		Challenge.Move.GIVEN: parts.append("ricevuto")
		Challenge.Move.MINE: parts.append("è tuo")
		Challenge.Move.RETURN: parts.append("lo rendi")
		Challenge.Move.REFUSE: parts.append("non rispondi")
	if who != &"":
		parts.append("da %s" % MemoryText.name_of(who, names))
	if has_where():
		parts.append(place_phrase(place, names))
	if when_text != "":
		parts.append(when_text)
	if forgot:
		parts.append("non ricordi")
	return " · ".join(parts)


## "in piazza", "a casa di Rosa": il luogo detto con la preposizione.
static func place_phrase(place_id: StringName, names: Dictionary = {}) -> String:
	if AskAbout.PLACES.has(place_id):
		return AskAbout.PLACES[place_id][1]
	var id := String(place_id)
	if id.begins_with("casa_"):
		var owner := StringName(id.trim_prefix("casa_"))
		return "a casa mia" if owner == &"giocatore" else "a casa di %s" % MemoryText.name_of(owner, names)
	return "a " + MemoryText.pretty(place_id)
