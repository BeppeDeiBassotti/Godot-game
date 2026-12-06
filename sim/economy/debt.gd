class_name Debt
extends RefCounted
## Un debito: chi deve quanto a chi, da quando, per cosa (docs/sistemi/oggetti_ed_economia.md,
## "Debiti e prestiti"). Dati semplici e salvabili; li tiene il DebtBook
## (WorldState.debts), le regole sono in DebtRules. Riferimenti per id (R7).

## I due tipi: la roba segnata sul quaderno di una bottega, e i soldi prestati.
const TAB := &"conto"
const LOAN := &"prestito"
## Quante righe del quaderno si tengono per debito (le ultime).
const MAX_LINES := 8

## Dato dal DebtBook, stabile tra i salvataggi.
var id: int = 0
var debtor: StringName
var creditor: StringName
var kind: StringName = TAB
## Quanto resta da dare, in euro interi.
var amount: int = 0
## Quanto è stato segnato o prestato in tutto, e quanto è già tornato.
var total: int = 0
var paid: int = 0
## Ore di gioco: da quando esiste, e entro quando va saldato.
var since: float = 0.0
var due: float = 0.0
## Quante volte chi deve avere gliel'ha ricordato, e l'ultima (ore di gioco, -1 = mai).
var reminders: int = 0
var last_reminder: float = -1.0
## Chi deve avere ha smesso di aspettare: niente più credito, e lo dice in giro.
var defaulted: bool = false
## Le righe del quaderno: {"day": giorno, "amount": euro, "what": per cosa}.
var lines: Array[Dictionary] = []


## È scaduto a `now`?
func is_overdue(now: float) -> bool:
	return amount > 0 and now >= due


## Da quanti giorni è scaduto (0 se non lo è).
func days_overdue(now: float) -> float:
	return maxf(0.0, now - due) / 24.0


## Aggiunge una riga al quaderno (per cosa era).
func note(day: int, euros: int, what: String) -> void:
	lines.append({"day": day, "amount": euros, "what": what})
	while lines.size() > MAX_LINES:
		lines.pop_front()


func to_dict() -> Dictionary:
	return {
		"id": id, "debtor": String(debtor), "creditor": String(creditor), "kind": String(kind),
		"amount": amount, "total": total, "paid": paid, "since": since, "due": due,
		"reminders": reminders, "last_reminder": last_reminder, "defaulted": defaulted,
		"lines": lines.duplicate(true),
	}


static func from_dict(d: Dictionary) -> Debt:
	var x := Debt.new()
	x.id = int(d.get("id", 0))
	x.debtor = StringName(String(d.get("debtor", "")))
	x.creditor = StringName(String(d.get("creditor", "")))
	x.kind = StringName(String(d.get("kind", TAB)))
	x.amount = int(d.get("amount", 0))
	x.total = int(d.get("total", x.amount))
	x.paid = int(d.get("paid", 0))
	x.since = float(d.get("since", 0.0))
	x.due = float(d.get("due", 0.0))
	x.reminders = int(d.get("reminders", 0))
	x.last_reminder = float(d.get("last_reminder", -1.0))
	x.defaulted = bool(d.get("defaulted", false))
	for l: Variant in d.get("lines", []):
		if l is Dictionary:
			x.lines.append({"day": int(l.get("day", 0)), "amount": int(l.get("amount", 0)), "what": String(l.get("what", ""))})
	return x
