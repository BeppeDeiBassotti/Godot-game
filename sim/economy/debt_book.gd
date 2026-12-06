class_name DebtBook
extends RefCounted
## Il registro dei debiti del paese (WorldState.debts, sezione `debiti` del
## salvataggio): chi deve quanto a chi, chi ha perso il credito con chi e come si è
## comportato in passato. Solo stato e conti semplici; quando si fa credito, quando si
## sollecita e quando si perde la pazienza lo dice DebtRules. I soldi non passano di
## qui: li muove solo Money.pay() (R6).

## id -> Debt (solo quelli aperti: uno saldato esce e resta nei precedenti).
var debts: Dictionary = {}
var _next_id := 1
## "creditore|debitore" -> ora di gioco da cui non gli fa più credito.
var cut: Dictionary = {}
## "creditore|debitore" -> {"paid": saldati in tempo, "late": saldati tardi, "lost": mai visti}.
var records: Dictionary = {}
## id -> ora di gioco dell'ultima volta che ha chiesto un prestito (R10).
var asked: Dictionary = {}
## I debiti di partenza sono già stati scritti (una volta per partita).
var seeded := false


static func pair(creditor: StringName, debtor: StringName) -> String:
	return "%s|%s" % [creditor, debtor]


## Segna `amount` euro che `debtor` deve a `creditor`. Un conto o un prestito già
## aperto tra gli stessi due cresce (la scadenza resta quella di prima); se no nasce un
## debito nuovo che scade a `due`. Restituisce il debito, o null se la cifra non ha senso.
func open(debtor: StringName, creditor: StringName, amount: int, kind: StringName, now: float, due: float, what: String = "") -> Debt:
	if amount <= 0 or debtor == &"" or creditor == &"" or debtor == creditor:
		return null
	var d := find(debtor, creditor, kind)
	if d == null:
		d = Debt.new()
		d.id = _next_id
		_next_id += 1
		d.debtor = debtor
		d.creditor = creditor
		d.kind = kind
		d.since = now
		d.due = due
		debts[d.id] = d
	d.amount += amount
	d.total += amount
	d.note(int(now / 24.0) + 1, amount, what)
	return d


## Il debito aperto di quel tipo tra i due (null se non c'è).
func find(debtor: StringName, creditor: StringName, kind: StringName) -> Debt:
	for d: Debt in debts.values():
		if d.debtor == debtor and d.creditor == creditor and d.kind == kind:
			return d
	return null


## Tutti i debiti aperti di `debtor` verso `creditor` (conto e prestito), i più vecchi prima.
func between(debtor: StringName, creditor: StringName) -> Array[Debt]:
	var out: Array[Debt] = []
	for d: Debt in debts.values():
		if d.debtor == debtor and d.creditor == creditor:
			out.append(d)
	out.sort_custom(func(a: Debt, b: Debt) -> bool: return a.id < b.id)
	return out


func of_debtor(id: StringName) -> Array[Debt]:
	var out: Array[Debt] = []
	for d: Debt in debts.values():
		if d.debtor == id:
			out.append(d)
	out.sort_custom(func(a: Debt, b: Debt) -> bool: return a.id < b.id)
	return out


func of_creditor(id: StringName) -> Array[Debt]:
	var out: Array[Debt] = []
	for d: Debt in debts.values():
		if d.creditor == id:
			out.append(d)
	out.sort_custom(func(a: Debt, b: Debt) -> bool: return a.id < b.id)
	return out


## Quanto `debtor` deve a `creditor` in tutto.
func owed(debtor: StringName, creditor: StringName) -> int:
	var sum := 0
	for d: Debt in debts.values():
		if d.debtor == debtor and d.creditor == creditor:
			sum += d.amount
	return sum


## Quanto deve in giro `id`, e quanto deve avere.
func owed_by(id: StringName) -> int:
	var sum := 0
	for d: Debt in debts.values():
		if d.debtor == id:
			sum += d.amount
	return sum


func owed_to(id: StringName) -> int:
	var sum := 0
	for d: Debt in debts.values():
		if d.creditor == id:
			sum += d.amount
	return sum


## Ha a che fare con qualche debito? (per non fare conti a vuoto a ogni tick)
func involves(id: StringName) -> bool:
	for d: Debt in debts.values():
		if d.debtor == id or d.creditor == id:
			return true
	return false


## Sono tornati `amount` euro di `d` (i soldi li ha già mossi Money.pay). Se è
## saldato esce dal registro e finisce nei precedenti: in tempo, o tardi se era
## scaduto. Restituisce true se è chiuso.
func pay_down(d: Debt, amount: int, now: float) -> bool:
	var part := clampi(amount, 0, d.amount)
	d.amount -= part
	d.paid += part
	if d.amount > 0:
		return false
	_record(d.creditor, d.debtor, "late" if (d.defaulted or now > d.due) else "paid")
	debts.erase(d.id)
	return true


## `creditor` non fa più credito a `debtor`, e il debito è segnato come non pagato.
func default_on(d: Debt, now: float) -> void:
	d.defaulted = true
	cut[pair(d.creditor, d.debtor)] = now


func is_cut(creditor: StringName, debtor: StringName) -> bool:
	return cut.has(pair(creditor, debtor))


## Gli rifà credito (ha saldato tutto).
func restore(creditor: StringName, debtor: StringName) -> void:
	cut.erase(pair(creditor, debtor))


## Il debito non tornerà più (chi doveva è morto, o è stato condonato): esce dal
## registro. `lost` = va nei precedenti come soldi mai visti.
func write_off(d: Debt, lost: bool) -> void:
	if lost:
		_record(d.creditor, d.debtor, "lost")
	debts.erase(d.id)


## Chi deve avere è cambiato (l'eredità): il debito passa a `heir`.
func pass_on(d: Debt, heir: StringName) -> void:
	var same := find(d.debtor, heir, d.kind)
	if same != null and same != d:
		same.amount += d.amount
		same.total += d.total
		same.lines.append_array(d.lines)
		debts.erase(d.id)
	else:
		d.creditor = heir


## I precedenti di `debtor` con `creditor`: {"paid", "late", "lost"}.
func record_of(creditor: StringName, debtor: StringName) -> Dictionary:
	var r: Dictionary = records.get(pair(creditor, debtor), {})
	return {"paid": int(r.get("paid", 0)), "late": int(r.get("late", 0)), "lost": int(r.get("lost", 0))}


func _record(creditor: StringName, debtor: StringName, what: String) -> void:
	var key := pair(creditor, debtor)
	var r: Dictionary = records.get(key, {"paid": 0, "late": 0, "lost": 0})
	r[what] = int(r.get(what, 0)) + 1
	records[key] = r


## Per F3: "bill deve 23 € a rosa (conto, scaduto da 12 g, senza credito) · ...".
func describe(now: float) -> String:
	if debts.is_empty():
		return "nessuno deve niente a nessuno"
	var parts: Array[String] = []
	var ids := debts.keys()
	ids.sort()
	for id: int in ids:
		parts.append(describe_one(debts[id], now))
	return " · ".join(parts)


func describe_one(d: Debt, now: float) -> String:
	var state := "scade tra %.0f g" % maxf(0.0, (d.due - now) / 24.0)
	if d.defaulted:
		state = "non pagato, senza credito"
	elif d.is_overdue(now):
		state = "scaduto da %.0f g, %d sollecit%s" % [d.days_overdue(now), d.reminders, "o" if d.reminders == 1 else "i"]
	return "%s deve %s a %s (%s, %s)" % [d.debtor, Money.text(d.amount), d.creditor, d.kind, state]


func to_dict() -> Dictionary:
	var list: Array = []
	var ids := debts.keys()
	ids.sort()
	for id: int in ids:
		list.append((debts[id] as Debt).to_dict())
	return {"debts": list, "next_id": _next_id, "cut": cut.duplicate(), "records": records.duplicate(true),
		"asked": SaveCodec.plain(asked), "seeded": seeded}


func load_dict(d: Dictionary) -> void:
	debts.clear()
	cut.clear()
	records.clear()
	asked.clear()
	_next_id = 1
	for raw: Variant in d.get("debts", []):
		if raw is Dictionary:
			var x := Debt.from_dict(raw)
			if x.id > 0 and x.amount > 0:
				debts[x.id] = x
				_next_id = maxi(_next_id, x.id + 1)
	_next_id = maxi(_next_id, int(d.get("next_id", 1)))
	var saved_cut: Dictionary = d.get("cut", {})
	for k: Variant in saved_cut:
		cut[String(k)] = float(saved_cut[k])
	var saved_records: Dictionary = d.get("records", {})
	for k: Variant in saved_records:
		var r: Dictionary = saved_records[k]
		records[String(k)] = {"paid": int(r.get("paid", 0)), "late": int(r.get("late", 0)), "lost": int(r.get("lost", 0))}
	asked = SaveCodec.floats_by_id(d.get("asked", {}))
	seeded = bool(d.get("seeded", false))
