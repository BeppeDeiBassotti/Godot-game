class_name SceneGate
extends Resource
## Una condizione di una scena scritta a mano (scheda 19): quando una scena può
## cominciare, quando una riga compare, cosa alza la percentuale di una prova.
## È un dato: legge solo cose che la simulazione sa già (stima, fiducia, cosa sa il
## giocatore, indizi, oggetti addosso, ricordi dell'abitante, ora, chi c'è intorno).
## Non legge il mondo: chi fa girare la scena le passa i VALORI (SceneFacts), così la
## stessa condizione si prova nei test con un dizionario scritto a mano.

## Numeri: valgono tra `at_least` e `at_most`.
const REGARD := &"regard"        ## la stima dell'abitante per il giocatore (-100..100)
const TRUST := &"trust"          ## la fiducia (-100..100)
const RAPPORT := &"rapport"      ## l'intesa (DialogueSession.rapport)
const SUSPICION := &"suspicion"  ## il sospetto
const MOOD := &"mood"            ## l'umore dell'abitante (0..100)
const HOUR := &"hour"            ## l'ora (se at_least > at_most scavalca la mezzanotte)
const DAY := &"day"              ## il giorno della partita, da 1
const MONEY := &"money"          ## gli euro in tasca al giocatore
const MONTH_DAY := &"month_day"  ## il giorno del mese (1..31)
## Elenchi: vale se `key` c'è.
const KNOWS := &"knows"          ## il giocatore sa il fatto `key` (PlayerKnowledge)
const CLUE := &"clue"            ## ha trovato l'indizio `key` (Clue.id)
const ITEM := &"item"            ## ha addosso un oggetto del tipo `key` (ItemDefinition.id)
const REMEMBERS := &"remembers"  ## l'abitante ricorda che il giocatore gli ha fatto `key` (verbo)
const FLAG := &"flag"            ## un segno lasciato da questa o da un'altra scena (SceneBook)
const ENDING := &"ending"        ## la scena "id_scena:finale" è finita così (SceneBook)
const PRESENT := &"present"      ## l'abitante `key` è lì e sente
const ROLE := &"role"            ## il ruolo dell'abitante adesso (RoleRules: lavoro, casa…)
const PLACE := &"place"          ## il luogo dove si parla
const STATE := &"state"          ## com'è il giocatore adesso: armato (arma in mano), solo (nessun altro sente)
const DENOUNCED := &"denounced"  ## il giocatore ha denunciato all'appuntato il segreto `key` (lo scrive QuestFacts, per le missioni)
## Tabelle chiave -> numero: vale se il numero di `key` sta tra `at_least` e `at_most`.
const SECRET := &"secret"        ## quanto il giocatore sa del segreto `key` (SecretRules.level: 0..3)
const BOND := &"bond"            ## la stima dell'abitante per la persona `key`
const DEBT := &"debt"            ## quanti euro il giocatore deve a `key` (DebtBook.owed)

const NUMBERS: Array[StringName] = [REGARD, TRUST, RAPPORT, SUSPICION, MOOD, HOUR, DAY, MONEY, MONTH_DAY]
const LISTS: Array[StringName] = [KNOWS, CLUE, ITEM, REMEMBERS, FLAG, ENDING, PRESENT, ROLE, PLACE, STATE, DENOUNCED]
const TABLES: Array[StringName] = [SECRET, BOND, DEBT]

@export var kind: StringName
@export var key: StringName = &""
@export var at_least: float = -INF
@export var at_most: float = INF
## Vale al contrario: "non sa", "non ha addosso", "non è presente".
@export var negate: bool = false
## Per le prove: di quanto alza (o abbassa) la percentuale quando vale, 0..1.
@export var bonus: float = 0.0
## Per le prove: come si chiama questo fattore sotto la finestra ("Hai la prova").
@export var label: String = ""
## Non vuoto = vale se vale almeno una di queste ("ha visto la lattina O i disegni");
## allora `kind` e `key` non contano. Lo scrivono le scene in Ink (SceneWords, " o ").
@export var any_of: Array[SceneGate] = []


static func make(gate_kind: StringName, gate_key: Variant = &"", least: float = -INF, most: float = INF) -> SceneGate:
	var g := SceneGate.new()
	g.kind = gate_kind
	if gate_key is float or gate_key is int:
		# SceneGate.make(REGARD, 20): per i numeri il secondo argomento è il minimo
		g.at_least = float(gate_key)
		g.at_most = least if least != -INF else INF
	else:
		g.key = StringName(gate_key)
		g.at_least = least
		g.at_most = most
	return g


## La stessa condizione rovesciata.
func no() -> SceneGate:
	negate = not negate
	return self


## La stessa condizione come fattore di una prova.
func boost(amount: float, text: String) -> SceneGate:
	bonus = amount
	label = text
	return self


## Vale con questi valori? `values`: tipo -> numero, elenco o tabella (SceneFacts).
## Un valore che manca conta come zero, elenco vuoto, tabella vuota.
func holds(values: Dictionary) -> bool:
	if not any_of.is_empty():
		for g in any_of:
			if g != null and g.holds(values):
				return not negate
		return negate
	return _holds(values) != negate


## Una condizione che vale se ne vale almeno una.
static func either(gates: Array[SceneGate]) -> SceneGate:
	var g := SceneGate.new()
	g.any_of = gates
	return g


## Una condizione che vale sempre (per i fattori fissi di una prova: "È orgoglioso").
static func always() -> SceneGate:
	return SceneGate.make(REGARD, -INF, INF)


func _holds(values: Dictionary) -> bool:
	var v: Variant = values.get(kind)
	if NUMBERS.has(kind):
		var n := float(v) if v != null else 0.0
		if kind == HOUR and at_least > at_most:
			return n >= at_least or n < at_most
		return n >= at_least and n <= at_most
	if LISTS.has(kind):
		if v is Array:
			for x: Variant in v:
				if StringName(x) == key:
					return true
			return false
		if v is Dictionary:
			return v.has(key) or v.has(String(key))
		return v != null and StringName(v) == key
	if TABLES.has(kind):
		var n := 0.0
		if v is Dictionary:
			n = float(v.get(key, v.get(String(key), 0.0)))
		var least := at_least if at_least != -INF else 1.0
		return n >= least and n <= at_most
	return false


## Tutte le condizioni valgono (un elenco vuoto vale sempre).
static func all_hold(gates: Array[SceneGate], values: Dictionary) -> bool:
	for g in gates:
		if g != null and not g.holds(values):
			return false
	return true
