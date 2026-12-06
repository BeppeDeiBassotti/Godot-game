class_name WorldDebts
extends RefCounted
## Aiutante di WorldState (come WorldLaw): i debiti in paese. Collega le regole pure
## (DebtRules) e il registro (DebtBook, in WorldState.debts) alle menti, ai ricordi
## (RumorBus.report) e alle battute dette ad alta voce (RumorBus.lines_spoken).
##
## - check(): a ogni tick della sua mente un abitante salda quello che può a chi ha
##   davanti, ricorda i soldi a chi glieli deve, perde la pazienza con chi è sparito
##   e, se è a secco, chiede un prestito a chi è lì con lui.
## - on_death(): un morto non paga e non incassa; i suoi crediti vanno al coniuge.
## Le porte per il giocatore (farsi segnare, chiedere e fare un prestito, saldare)
## sono le funzioni di DebtRules sullo stesso registro.

## Ogni quante ore di gioco una mente fa i conti (R10: non a ogni tick).
const CHECK_EVERY := 0.25

var _w: Node  # WorldState
## id -> ora di gioco dell'ultimo giro di conti (non si salva).
var _last_check := {}


func _init(world: Node) -> void:
	_w = world


func _book() -> DebtBook:
	return _w.debts


## A ogni tick della mente di `mind` (vedi sopra).
func check(mind: NpcMind) -> void:
	var book := _book()
	var now: float = GameClock.time.total_hours
	if not book.seeded:
		DebtRules.seed(book, now)
	var id := mind.npc_id
	if now - float(_last_check.get(id, -INF)) < CHECK_EVERY:
		return
	_last_check[id] = now
	if mind.is_dead() or mind.is_asleep() or mind.is_knocked_out() or _w.law.is_jailed(id):
		return
	var broke := DebtRules.wants_to_borrow(mind) > 0
	if not broke and not book.involves(id):
		return
	var here: StringName = _w.npc_places.get(id, &"")
	var company := _company(id, here)
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	var player_here: bool = here != &"" and _w.player_place == here and player != null
	# quello che deve: salda con chi ha davanti
	for other: NpcMind in company:
		_pay(mind, other.agent, other)
	if player_here:
		_pay(mind, player, null)
	# quello che deve avere: lo ricorda a chi ha davanti
	for d in book.of_creditor(id):
		var present: bool = (d.debtor == AgentState.PLAYER_ID and player_here) or company.any(func(m: NpcMind) -> bool: return m.npc_id == d.debtor)
		if present and DebtRules.remind(d, mind.agent, _w.agents.get(d.debtor), now):
			_say_reminder(mind, d)
	# ...e con chi non paga da troppo perde la pazienza
	for d in DebtRules.lapse(book, mind, now):
		_defaulted(mind, d, here, company, player_here)
	if broke and not company.is_empty():
		_ask_loan(mind, company, now)


## Le menti di chi è nello stesso luogo di `id`, sveglio e in piedi.
func _company(id: StringName, here: StringName) -> Array[NpcMind]:
	var out: Array[NpcMind] = []
	if here == &"":
		return out
	for other_id: StringName in _w.npc_places:
		if other_id == id or _w.npc_places[other_id] != here:
			continue
		var other: NpcMind = _w.minds.get(other_id)
		if other != null and not other.is_asleep() and not other.is_knocked_out() and not other.is_dead():
			out.append(other)
	return out


## `debtor` salda quello che vuole e può a `creditor` (`creditor_mind` null = il giocatore).
func _pay(debtor: NpcMind, creditor: AgentState, creditor_mind: NpcMind) -> void:
	for ev: Dictionary in DebtRules.settle_up(_book(), debtor, creditor, GameClock.time.total_hours):
		var d: Debt = ev["debt"]
		var cash := Money.text(int(ev["paid"]))
		var listener: StringName = creditor.id if creditor_mind != null else Challenge.LISTENER_PLAYER
		var lines: Array[Dictionary] = [_line(debtor.npc_id, &"debito_saldo" if ev["closed"] else &"debito_rata", {"soldi": cash}, listener)]
		if creditor_mind != null:
			lines.append(_line(creditor.id, &"debito_grazie", {}, debtor.npc_id))
			if ev["closed"]:
				if ev["regained"]:
					DebtRules.made_good(creditor_mind, debtor.npc_id)
				_fact(debtor.npc_id, DebtRules.VERB_PAID_BACK, creditor.id, DebtRules.paid_back_weight(ev["late"]), [creditor.id])
		RumorBus.lines_spoken.emit(lines)
		debt_changed(d)


## `creditor` ricorda a chi glieli deve i soldi di `d`, e quello risponde (se è un abitante).
func _say_reminder(creditor: NpcMind, d: Debt) -> void:
	var names: Dictionary = RumorBus.names()
	var to_player := d.debtor == AgentState.PLAYER_ID
	var values := {"chi": MemoryText.name_of(d.debtor, names), "soldi": Money.text(DebtRules.claimed(d))}
	var listener: StringName = Challenge.LISTENER_PLAYER if to_player else d.debtor
	var says := &"debito_sollecito_tu" if to_player else (&"debito_sollecito_perso" if d.defaulted else &"debito_sollecito")
	var lines: Array[Dictionary] = [_line(creditor.npc_id, says, values, listener)]
	if not to_player:
		lines.append(_line(d.debtor, &"debito_mai" if DebtTerms.default().never_pays(d.debtor) else &"debito_scusa", {}, creditor.npc_id))
	RumorBus.lines_spoken.emit(lines)
	debt_changed(d)


## `creditor` ha finito la pazienza per `d`: niente più credito (già scritto nel
## registro), il torto diventa un ricordo suo e di chi è lì a sentire, e da lì gira.
func _defaulted(creditor: NpcMind, d: Debt, here: StringName, company: Array[NpcMind], player_here: bool) -> void:
	var saw: Array[StringName] = [creditor.npc_id]
	var present: bool = (d.debtor == AgentState.PLAYER_ID and player_here) or company.any(func(m: NpcMind) -> bool: return m.npc_id == d.debtor)
	if present:
		for other in company:
			if other.npc_id != d.debtor:
				saw.append(other.npc_id)
		var to_player := d.debtor == AgentState.PLAYER_ID
		var values := {"chi": MemoryText.name_of(d.debtor, RumorBus.names()), "soldi": Money.text(DebtRules.claimed(d))}
		RumorBus.lines_spoken.emit([_line(creditor.npc_id, &"debito_basta_tu" if to_player else &"debito_basta", values, Challenge.LISTENER_PLAYER if to_player else d.debtor)] as Array[Dictionary])
	var fact := RumorBus.make_fact(d.debtor, DebtRules.VERB_UNPAID, creditor.npc_id, here, DebtRules.unpaid_weight(d.amount))
	RumorBus.report(fact, saw)
	debt_changed(d)


## `mind` è a secco e chiede un prestito a chi è lì con lui (DebtRules.seek_loan).
func _ask_loan(mind: NpcMind, company: Array[NpcMind], now: float) -> void:
	var res := DebtRules.seek_loan(_book(), mind, company, now)
	if res.is_empty():
		return
	var lender: NpcMind = res["lender"]
	var amount := int(res["amount"])
	var names: Dictionary = RumorBus.names()
	var ask := {"chi": MemoryText.name_of(lender.npc_id, names), "soldi": Money.text(amount if amount > 0 else DebtRules.LOAN_ASK)}
	var lines: Array[Dictionary] = [_line(mind.npc_id, &"prestito_chiedi", ask, lender.npc_id)]
	if amount > 0:
		lines.append(_line(lender.npc_id, &"prestito_si", {"soldi": Money.text(amount)}, mind.npc_id))
		_fact(lender.npc_id, DebtRules.VERB_LENT, mind.npc_id, DebtRules.LENT_WEIGHT, [mind.npc_id])
		debt_changed(res["debt"])
	else:
		lines.append(_line(lender.npc_id, &"prestito_no", {}, mind.npc_id))
		mind.agent.add_mood(DebtRules.REMINDED_MOOD)
	RumorBus.lines_spoken.emit(lines)


## `dead_id` è morto (da WorldState.kill): i suoi debiti si chiudono, i suoi crediti
## passano al marito o alla moglie.
func on_death(dead_id: StringName) -> void:
	var dead: NpcMind = _w.dead_minds.get(dead_id, _w.minds.get(dead_id))
	var heir := DebtRules.heir_of(dead, _w.minds) if dead != null else &""
	DebtRules.on_death(_book(), dead_id, heir)
	_w.debts_changed.emit()


## Il giocatore ha saldato in tutto `d` con l'abitante `creditor_id` (dal dialogo):
## il fatto e, se si era giocato il credito, il torto che pesa meno.
func player_repaid(d: Debt, res: Dictionary) -> void:
	var creditor: NpcMind = _w.minds.get(d.creditor)
	if creditor != null and res.get("closed", false):
		if res.get("regained", false):
			DebtRules.made_good(creditor, AgentState.PLAYER_ID)
		_fact(AgentState.PLAYER_ID, DebtRules.VERB_PAID_BACK, d.creditor, DebtRules.paid_back_weight(res.get("late", false)), [d.creditor])
	debt_changed(d)


## Il giocatore ha prestato dei soldi all'abitante `borrower_id` (dal dialogo): se lo ricorda.
func player_lent(d: Debt) -> void:
	_fact(AgentState.PLAYER_ID, DebtRules.VERB_LENT, d.debtor, DebtRules.LENT_WEIGHT, [d.debtor])
	debt_changed(d)


## Qualcosa è cambiato in un debito: chi lo mostra (taccuino, F3) si aggiorna.
func debt_changed(_d: Debt) -> void:
	_w.debts_changed.emit()


func _fact(subject: StringName, verb: StringName, object: StringName, weight: float, witnesses: Array) -> void:
	var saw: Array[StringName] = []
	for w: StringName in witnesses:
		saw.append(w)
	var place: StringName = _w.npc_places.get(saw[0], &"") if not saw.is_empty() else &""
	RumorBus.report(RumorBus.make_fact(subject, verb, object, place, weight), saw)


func _line(who: StringName, situation: StringName, values: Dictionary, listener: StringName) -> Dictionary:
	var v := values.duplicate()
	v[Challenge.LISTENER] = listener
	return {"who": who, "situation": situation, "fallback": String(DebtRules.LINES[situation]), "values": v}
