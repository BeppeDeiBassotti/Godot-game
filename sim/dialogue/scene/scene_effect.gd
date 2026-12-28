class_name SceneEffect
extends Resource
## Una conseguenza di una scena scritta a mano (scheda 19), come dato. Una scena non
## cambia niente da sola: i suoi effetti sono RICHIESTE che chi fa girare la scena
## esegue passando dalle porte che ci sono già (R6): un ricordo con RumorBus.report(),
## un oggetto con Inventory.transfer(), i soldi con Money.pay(). Così quello che succede
## in una scena pesa, gira e si salva come ogni altra cosa del paese.

## L'abitante ricorda "giocatore `key` lui" con peso `amount` (o `subject` `key` `object`
## se scritti): da lì stima, voci e legge fanno il resto.
const REMEMBER := &"remember"
## Stima / fiducia dell'abitante (o di `subject`, se scritto) per il giocatore, in modo
## duraturo (`amount`). Vale anche per sospetto e umore: `subject` = un altro abitante.
const REGARD := &"regard"
const TRUST := &"trust"
## Sospetto in più o in meno (`amount`).
const SUSPICION := &"suspicion"
## Spinta passeggera all'umore dell'abitante (`amount`).
const MOOD := &"mood"
## Il giocatore impara il fatto `key` (PlayerKnowledge; apre argomenti e righe).
const LEARN := &"learn"
## Il giocatore prende l'indizio `key` (Clue.id) come cosa detta in faccia.
const CLUE := &"clue"
## Un segno per le scene: `key` vale da qui in poi (SceneBook.flags).
const FLAG := &"flag"
## L'abitante dà al giocatore un oggetto del tipo `key` / il giocatore lo dà a lui.
const GIVE := &"give"
const TAKE := &"take"
## Soldi: `amount` euro dall'abitante al giocatore (negativo: dal giocatore a lui).
const PAY := &"pay"
## L'abitante si dà l'obiettivo `key` (GoalDefinition tra i suoi favori o obiettivi).
const GOAL := &"goal"
## L'abitante racconta al giocatore il fatto `subject` `key` `object`: una voce che ora
## il giocatore può ripetere, verificare, portare all'appuntato.
const RUMOR := &"rumor"
## Un patto sul segreto `key` (SecretBook): `text` = "silenzio" o "ricatto".
const PACT := &"pact"
## L'abitante da qui in poi vuole qualcosa dal giocatore: intenzione `key` (Intention).
const INTENT := &"intent"

## Un fatto del paese, non solo tra il giocatore e l'abitante: `subject` `key` `object`
## con peso `amount`, saputo da chi è in `text` (id separati da spazi; "presenti" = chi
## è lì, "paese" = tutti). Da lì gira come ogni voce.
const FACT := &"fact"
## Quelli in `text` vengono a sapere il segreto `key`.
const REVEAL := &"reveal"
## La stima tra due abitanti, `subject` e `object`, cambia di `amount` da tutte e due le parti.
const BETWEEN := &"between"
## Chi è dentro il segreto `key` sospende la sua attività nascosta per `amount` giorni.
const PAUSE := &"pause"
## Il padrone del segreto `key` da qui in poi lo negherà sempre.
const DENY := &"deny"
## Il giocatore salda i suoi debiti con l'abitante, più `amount` per cento di interessi.
const SETTLE := &"settle"
## L'abitante lascia il paese per sempre: `text` = dove va (Departures).
const DEPART := &"depart"
## Una conseguenza che arriva dopo: `later` si esegue tra `amount` giorni, o alle 11 del
## prossimo giorno della settimana scritto in `text`.
const LATER := &"later"

const KINDS: Array[StringName] = [REMEMBER, REGARD, TRUST, SUSPICION, MOOD, LEARN, CLUE, FLAG, GIVE, TAKE, PAY, GOAL, RUMOR, PACT, INTENT,
	FACT, REVEAL, BETWEEN, PAUSE, DENY, SETTLE, DEPART, LATER]
## Gli effetti che restano nel paese quando la finestra si chiude. Ogni finale di una
## scena deve averne almeno uno (SceneCheck): una scena che non lascia niente è un filmato.
const LASTING: Array[StringName] = [REMEMBER, REGARD, TRUST, LEARN, CLUE, GIVE, TAKE, PAY, GOAL, RUMOR, PACT, INTENT,
	FACT, REVEAL, BETWEEN, DENY, SETTLE, DEPART]

@export var kind: StringName
@export var key: StringName = &""
@export var amount: float = 0.0
@export var subject: StringName = &""
@export var object: StringName = &""
@export var text: String = ""
## Con LATER: la conseguenza che arriverà.
@export var later: SceneEffect


static func make(effect_kind: StringName, effect_key: Variant = &"", value: float = 0.0) -> SceneEffect:
	var e := SceneEffect.new()
	e.kind = effect_kind
	if effect_key is float or effect_key is int:
		e.amount = float(effect_key)
	else:
		e.key = StringName(effect_key)
		e.amount = value
	return e


func is_lasting() -> bool:
	return LASTING.has(kind)


## La richiesta piatta da eseguire o da salvare.
func to_request() -> Dictionary:
	var q := {"kind": kind, "key": key, "amount": amount, "subject": subject, "object": object, "text": text}
	if later != null:
		q["later"] = later.to_request()
	return q


## La richiesta riletta da un salvataggio (i nomi tornano StringName, i numeri float).
static func request_from(d: Dictionary) -> Dictionary:
	var q := {"kind": StringName(d.get("kind", "")), "key": StringName(d.get("key", "")), "amount": float(d.get("amount", 0.0)),
		"subject": StringName(d.get("subject", "")), "object": StringName(d.get("object", "")), "text": String(d.get("text", ""))}
	if d.has("later"):
		q["later"] = request_from(d["later"])
	return q
