class_name DebtTerms
extends Resource
## I quaderni del paese (data/economia/quaderni.tres): chi tiene un quaderno dei
## debiti e fino a quanto segna, in quanti giorni si salda, chi non paga mai e i
## debiti che ci sono già quando il gioco comincia. È un dato, non codice: una
## bottega nuova che fa credito è una riga in `keepers`.

const PATH := "res://data/economia/quaderni.tres"

## id di chi tiene un quaderno -> euro che segna a uno che stima "il giusto"
## (quanto davvero lo decide DebtRules.credit_limit: stima, carattere, precedenti).
@export var keepers: Dictionary = {}
## Giorni per saldare il conto di una bottega, e per restituire un prestito.
@export var tab_days: int = 7
@export var loan_days: int = 5
## Il prestito più grosso che si fa tra paesani, in euro.
@export var loan_cap: int = 50
## Chi non restituisce mai niente, qualunque cosa gli si dica.
@export var never_pay: Array[StringName] = []
## Chi gonfia il conto che mostra: id -> frazione in più (il secondo quaderno della Pina).
@export var padding: Dictionary = {}
## I debiti di partenza: {"debtor", "creditor", "amount", "kind" (conto / prestito),
## "days_ago" (da quanti giorni), "days" (giorni per saldare, se diversi dal solito),
## "what", "defaulted" (ha già perso il credito)}.
@export var starting: Array[Dictionary] = []

static var _terms: DebtTerms


## I quaderni del gioco (caricati una volta).
static func default() -> DebtTerms:
	if _terms == null:
		_terms = load(PATH) as DebtTerms
		if _terms == null:
			_terms = DebtTerms.new()
	return _terms


## Quanto segna `id` a uno che stima il giusto (0 = non tiene un quaderno).
func keeper_limit(id: StringName) -> int:
	return int(keepers.get(id, keepers.get(String(id), 0)))


func is_keeper(id: StringName) -> bool:
	return keeper_limit(id) > 0


func never_pays(id: StringName) -> bool:
	return never_pay.has(id)


## Di quanto `id` gonfia il conto che mostra (0 = onesto).
func padding_of(id: StringName) -> float:
	return float(padding.get(id, padding.get(String(id), 0.0)))
