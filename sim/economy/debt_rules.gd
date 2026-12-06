class_name DebtRules
extends RefCounted
## Le regole dei debiti e dei prestiti (logica pura; lo stato è nel DebtBook, i numeri
## dei quaderni in DebtTerms). Vedi docs/sistemi/oggetti_ed_economia.md, "Debiti e prestiti".
##
## - CREDITO: chi tiene un quaderno (la Pina, la Rosa) segna la roba a chi non può
##   pagare; chiunque può prestare soldi. Tutti e due vogliono una certa confidenza
##   (unlocked): poca per il conto, di più per un prestito. Fino a quanto, lo dice
##   credit_limit(): la stima, il carattere di chi fa credito, come si è comportato
##   l'altro in passato e quello che se ne dice in giro.
## - TEMPO: un debito ha una scadenza. Passata quella chi deve avere lo ricorda quando
##   incontra l'altro (remind), poi perde la pazienza (lapse): niente più credito, la
##   stima scende (ricordo `left_unpaid`) e la cosa gira per il paese come ogni voce.
## - RITORNO: chi è onesto salda appena può (repay_amount); il furbo solo quando
##   glielo ricordano; qualcuno mai (DebtTerms.never_pay). Chi salda si riprende il
##   credito, ma i precedenti restano scritti.
## I soldi passano sempre e solo da Money.pay() (R6). Qui niente fatti e niente
## battute: le funzioni restituiscono quello che è successo, e ci pensa WorldDebts
## (autoload/world_debts.gd) a farne ricordi (RumorBus.report) e parole.

## La confidenza (stima) che serve perché uno ti segni la roba sul quaderno, e quella,
## più alta, perché ti presti dei soldi. È una progressione: prima il conto, poi i soldi.
const TAB_CONFIDENCE := 8.0
const LOAN_CONFIDENCE := 25.0
## A questa stima fa credito "pieno" (1,5 volte la base); alla soglia ne fa la metà.
const FULL_ESTEEM := 60.0
const ESTEEM_MIN := 0.5
const ESTEEM_MAX := 1.5
## Quanta parte di quello che ha in tasca uno è disposto a prestare.
const LEND_SHARE := 0.25
## Sotto questa cifra non vale la pena chiedere né prestare.
const MIN_LOAN := 5
## I precedenti: ogni debito saldato in tempo allarga il credito (fino a PAID_MAX
## volte), ogni ritardo lo stringe, ogni debito mai rivisto lo dimezza.
const PAID_BONUS := 0.15
const PAID_MAX := 4
const LATE_MALUS := 0.2
const LOST_FACTOR := 0.5
## Uno di cui si dice in giro che non paga trova metà del credito anche da chi non
## ha mai avuto a che fare con lui.
const BAD_NAME := 0.5
## Giorni di pazienza dopo la scadenza, prima del carattere e della stima.
const PATIENCE_DAYS := 3.0
## Se in tutto questo tempo non l'ha nemmeno incontrato per dirglielo, aspetta ancora
## questi giorni e poi basta lo stesso.
const NO_SHOW_DAYS := 3.0
## Ore tra un sollecito e l'altro alla stessa persona (R10); a credito già perso, più rade.
const REMIND_EVERY := 20.0
const REMIND_EVERY_LOST := 72.0
## Quanto pesa un sollecito sull'umore di chi lo riceve e di chi lo deve fare.
const REMINDED_MOOD := -3.0
const REMINDING_MOOD := -1.5
## Sotto questa onestà (asse morality) uno paga solo quando glielo ricordano.
const SHIRKS := 35.0
## Da questa onestà in su si tiene in tasca solo l'indispensabile pur di saldare.
const HONEST := 60.0
const RESERVE := 10
const RESERVE_HONEST := 4
## Un prestito non torna prima di queste ore, e torna almeno a metà per volta.
const LOAN_HOLD_HOURS := 12.0
## La rata più piccola con cui si salda un conto.
const MIN_INSTALMENT := 3
## Sotto questi euro in tasca un abitante pensa a chiedere un prestito, e quanto chiede.
const BROKE := 5
const LOAN_ASK := 15
## Ore tra una richiesta di prestito e l'altra (R10).
const ASK_EVERY := 24.0
## Chi ha la moralità sotto questa, o è così impulsivo, si fa segnare anche il
## superfluo (un bicchiere); gli altri a credito prendono solo da mangiare.
const EXTRAS_MORALITY := 45.0
const EXTRAS_IMPULSIVITY := 65.0

## I verbi dei ricordi (giudicati in MindMemory.JUDGED, raccontati da MemoryText.VERBS;
## `left_unpaid` ha un grado in Offense.GRADES).
const VERB_UNPAID := &"left_unpaid"    ## {chi deve} non ha pagato {chi doveva avere}
const VERB_PAID_BACK := &"paid_back"   ## {chi doveva} ha saldato con {chi doveva avere}
const VERB_LENT := &"lent_money"       ## {chi presta} ha prestato dei soldi a {chi chiede}
const VERB_FORGAVE := &"forgave_debt"  ## {chi doveva avere} ha condonato il debito a {chi doveva}
## Quanto pesano: un debito non pagato pesa di più se è grosso.
const UNPAID_BASE := 10.0
const UNPAID_PER_EURO := 0.5
const UNPAID_MAX := 35.0
const PAID_BACK_WEIGHT := 10.0
const PAID_BACK_LATE_WEIGHT := 14.0
const LENT_WEIGHT := 16.0
const FORGAVE_WEIGHT := 22.0

## Perché no (why_not): le chiavi servono alle battute di rifiuto.
const NO_BOOK := &"niente_quaderno"   ## non tiene un quaderno
const NO_CONFIDENCE := &"confidenza"  ## non c'è ancora abbastanza confidenza
const NO_CREDIT := &"senza_credito"   ## l'ha già lasciato a secco una volta
const NO_GRUDGE := &"rancore"         ## gli è ostile
const NO_CHILD := &"bambino"          ## un bambino non fa credito
const NO_ROOM := &"troppo"            ## gli deve già troppo, o chiede troppo
const NO_MONEY := &"soldi"            ## non li ha nemmeno lui

## Le battute di ripiego (le varianti per abitante arriveranno nei frasari).
const LINES := {
	&"debito_sollecito": "[[{chi}, ci sono sempre quei {soldi}.|{chi}, quei {soldi}: quando me li <<dà|dai>>?|Non per fare i conti in tasca, {chi}, ma mi <<deve|devi>> {soldi}.]]",
	&"debito_sollecito_perso": "[[{chi}, i miei {soldi} li aspetto ancora.|Sempre {soldi}, {chi}. Non me li sono dimenticati.]]",
	&"debito_sollecito_tu": "[[Ci sono sempre quei {soldi}, eh.|Quei {soldi}: quando me li <<dà|dai>>?|Non per fare i conti in tasca, ma mi <<deve|devi>> {soldi}.]]",
	&"debito_basta_tu": "[[Basta. Da me a credito non <<prende|prendi>> più niente.|Ho finito la pazienza. Finché non vedo i {soldi}, niente.]]",
	&"debito_scusa": "[[Lo so, lo so. Appena posso.|La settimana prossima, parola.|Eh, è un momento così. Arrivano.]]",
	&"debito_mai": "[[Domani, capo. Domani sicuro.|Capo, lo sai che sono buono per pagare. Dammi tempo.]]",
	&"debito_saldo": "[[Ecco i {soldi} che <<Le|ti>> dovevo.|Tieni, {soldi}. Così siamo pari.|Prima che me ne dimentichi: {soldi}.]]",
	&"debito_rata": "[[Intanto <<prenda|prendi>> questi {soldi}. Il resto appena posso.|{soldi} per adesso. Il resto arriva.]]",
	&"debito_grazie": "[[Oh, bene. Segnato.|Era ora. Grazie.|A posto così.]]",
	&"debito_basta": "[[Basta. Da me a credito non <<prende|prendi>> più niente.|Ho finito la pazienza, {chi}. Finché non vedo i {soldi}, niente.]]",
	&"prestito_chiedi": "[[{chi}, non è che mi <<presta|presti>> {soldi}? Te li ridò presto.|Sono a secco, {chi}. Mi <<può|puoi>> allungare {soldi}?]]",
	&"prestito_si": "[[<<Tenga|Tieni>>. Ma me li <<ridà|ridai>>, eh.|Va bene. {soldi}, e non di più.]]",
	&"prestito_no": "[[No, guarda, non posso.|Mi spiace. Stavolta no.|Ho già i miei conti da far tornare.]]",
}


static func _terms(terms: DebtTerms) -> DebtTerms:
	return terms if terms != null else DebtTerms.default()


# --- Credito -------------------------------------------------------------------

## La confidenza (stima) che `mind` vuole per fare a qualcuno quel tipo di credito.
## Chi è generoso si accontenta di meno.
static func confidence_needed(mind: NpcMind, kind: StringName) -> float:
	var base := TAB_CONFIDENCE if kind == Debt.TAB else LOAN_CONFIDENCE
	return base - CharacterTraits.favour_ease(mind.personality)


## C'è abbastanza confidenza perché `mind` faccia quel credito a `who`? È la soglia
## che fa comparire "Segna sul conto" e "Mi presti…" nel dialogo: prima una, poi l'altra.
static func unlocked(mind: NpcMind, who: StringName, kind: StringName) -> bool:
	return mind.regard_for(who) >= confidence_needed(mind, kind)


## Perché `mind` non fa quel credito a `who` (&"" = lo fa: quanto, lo dice credit_limit).
static func why_not(mind: NpcMind, who: StringName, kind: StringName, book: DebtBook, terms: DebtTerms = null) -> StringName:
	var t := _terms(terms)
	if Childhood.is_child(mind):
		return NO_CHILD
	if kind == Debt.TAB and not t.is_keeper(mind.npc_id):
		return NO_BOOK
	if mind.hostility_toward(who) != Hostility.Level.NONE:
		return NO_GRUDGE
	if book != null and book.is_cut(mind.npc_id, who):
		return NO_CREDIT
	if not unlocked(mind, who, kind):
		return NO_CONFIDENCE
	return &""


## Fino a quanti euro `mind` lascia che `who` gli debba, per quel tipo di credito.
## Base (il quaderno, o una parte di quello che ha in tasca) per stima, carattere,
## precedenti e nomea. 0 se non gli fa credito per niente.
static func credit_limit(mind: NpcMind, who: StringName, kind: StringName, book: DebtBook, terms: DebtTerms = null) -> int:
	var t := _terms(terms)
	if why_not(mind, who, kind, book, t) != &"":
		return 0
	var base := float(t.keeper_limit(mind.npc_id))
	if kind == Debt.LOAN:
		base = minf(float(t.loan_cap), (mind.agent.money if mind.agent != null else 0) * LEND_SHARE)
	var f := esteem_factor(mind, who, kind) * character_factor(mind) * reputation_factor(mind, who)
	if book != null:
		f *= history_factor(book.record_of(mind.npc_id, who))
	return maxi(0, int(floor(base * f)))


## Quanto conta la stima: metà alla soglia della confidenza, una volta e mezza a FULL_ESTEEM.
static func esteem_factor(mind: NpcMind, who: StringName, kind: StringName) -> float:
	var from := confidence_needed(mind, kind)
	return clampf(remap(mind.regard_for(who), from, maxf(FULL_ESTEEM, from + 1.0), ESTEEM_MIN, ESTEEM_MAX), ESTEEM_MIN, ESTEEM_MAX)


## Quanto conta il carattere di chi fa credito: chi si fida segna di più, il tirchio meno.
static func character_factor(mind: NpcMind) -> float:
	var p := mind.personality
	if p == null:
		return 1.0
	return remap(clampf(p.get_axis(&"trust"), 0.0, 100.0), 0.0, 100.0, 0.7, 1.3) / Appraisal.greed(mind)


## Quanto contano i precedenti ({"paid", "late", "lost"} di DebtBook.record_of).
static func history_factor(record: Dictionary) -> float:
	var f := 1.0 + PAID_BONUS * mini(int(record.get("paid", 0)), PAID_MAX) - LATE_MALUS * int(record.get("late", 0))
	return maxf(0.1, f) * pow(LOST_FACTOR, int(record.get("lost", 0)))


## Quanto conta la nomea: se `mind` sa (visto o sentito, e ci crede) che `who` non ha
## pagato qualcun altro, si fida la metà.
static func reputation_factor(mind: NpcMind, who: StringName) -> float:
	for m: Memory in mind.memory.about(who):
		if m.verb == VERB_UNPAID and m.object != mind.npc_id and m.salience >= Offense.MIN_SALIENCE and m.reliability >= Offense.MIN_RELIABILITY:
			return BAD_NAME
	return 1.0


## Quanti euro di quel credito `who` può ancora chiedere a `mind` (il limite meno
## quello che gli deve già).
static func room(mind: NpcMind, who: StringName, kind: StringName, book: DebtBook, terms: DebtTerms = null) -> int:
	return maxi(0, credit_limit(mind, who, kind, book, terms) - (book.owed(who, mind.npc_id) if book != null else 0))


## `who` chiede a `mind` di segnargli `amount` euro: {"ok", "room", "why"}.
static func tab_offer(mind: NpcMind, who: StringName, amount: int, book: DebtBook, terms: DebtTerms = null) -> Dictionary:
	return _offer(mind, who, amount, Debt.TAB, book, terms)


## `who` chiede a `mind` un prestito di `amount` euro: {"ok", "room", "why"}. `room`
## è quanto gli darebbe al massimo (per rispondere "tanto no, ma dieci sì").
static func loan_offer(mind: NpcMind, who: StringName, amount: int, book: DebtBook, terms: DebtTerms = null) -> Dictionary:
	var out := _offer(mind, who, amount, Debt.LOAN, book, terms)
	if out["why"] == &"" or out["why"] == NO_ROOM:
		var cash := mind.agent.money if mind.agent != null else 0
		if cash < MIN_LOAN:
			return {"ok": false, "room": 0, "why": NO_MONEY}
		out["room"] = mini(int(out["room"]), cash)
		if int(out["room"]) < MIN_LOAN:
			return {"ok": false, "room": 0, "why": NO_ROOM}
		out["ok"] = amount > 0 and amount <= int(out["room"])
		out["why"] = &"" if out["ok"] else NO_ROOM
	return out


static func _offer(mind: NpcMind, who: StringName, amount: int, kind: StringName, book: DebtBook, terms: DebtTerms) -> Dictionary:
	var why := why_not(mind, who, kind, book, terms)
	if why != &"":
		return {"ok": false, "room": 0, "why": why}
	var left := room(mind, who, kind, book, terms)
	var ok := amount > 0 and amount <= left
	return {"ok": ok, "room": left, "why": &"" if ok else NO_ROOM}


## `mind` segna sul suo quaderno `amount` euro a `who` (se glieli segna: tab_offer).
## La roba la dà chi chiama; qui non si muovono soldi. Restituisce il debito, o null.
static func put_on_tab(book: DebtBook, mind: NpcMind, who: StringName, amount: int, what: String, now: float, terms: DebtTerms = null) -> Debt:
	if book == null or not tab_offer(mind, who, amount, book, terms)["ok"]:
		return null
	return book.open(who, mind.npc_id, amount, Debt.TAB, now, now + _terms(terms).tab_days * 24.0, what)


## `lender` presta `amount` euro a `borrower`: i soldi passano (Money.pay) e il
## prestito si segna. Non chiede il parere di nessuno: se chi presta è un abitante,
## prima si guarda loan_offer(). Restituisce il debito, o null se non li aveva.
static func lend(book: DebtBook, lender: AgentState, borrower: AgentState, amount: int, now: float, terms: DebtTerms = null, what: String = "") -> Debt:
	if book == null or lender == null or borrower == null or lender.id == borrower.id:
		return null
	if not Money.pay(lender, borrower, amount):
		return null
	return book.open(borrower.id, lender.id, amount, Debt.LOAN, now, now + _terms(terms).loan_days * 24.0, what)


# --- Ritorno -------------------------------------------------------------------

## `debtor` dà `amount` euro di `d` a `creditor` (null = chi doveva averli non c'è
## più: escono dal paese). Paga quello che ha, al massimo quello che deve.
## Restituisce {"paid", "closed", "late", "regained"}: `late` = era scaduto,
## `regained` = saldando si è ripreso il credito che aveva perso.
static func repay(book: DebtBook, d: Debt, debtor: AgentState, creditor: AgentState, amount: int, now: float) -> Dictionary:
	var out := {"paid": 0, "closed": false, "late": false, "regained": false}
	if book == null or d == null or debtor == null:
		return out
	var part := mini(mini(amount, d.amount), debtor.money)
	if part <= 0 or not Money.pay(debtor, creditor, part):
		return out
	out["paid"] = part
	out["late"] = d.defaulted or d.is_overdue(now)
	out["closed"] = book.pay_down(d, part, now)
	if out["closed"] and book.is_cut(d.creditor, d.debtor) and book.owed(d.debtor, d.creditor) == 0:
		book.restore(d.creditor, d.debtor)
		out["regained"] = true
	return out


## Quanti euro di `d` l'abitante `mind` (che li deve) darebbe adesso, potendo.
## Dipende da quanto è onesto: chi lo è molto salda tenendosi l'indispensabile, il
## furbo solo dopo un sollecito, e qualcuno mai.
static func repay_amount(mind: NpcMind, d: Debt, now: float, terms: DebtTerms = null) -> int:
	if mind.agent == null or _terms(terms).never_pays(mind.npc_id):
		return 0
	var honesty := mind.personality.get_axis(&"morality") if mind.personality != null else 50.0
	if honesty < SHIRKS and d.reminders == 0:
		return 0
	if d.kind == Debt.LOAN and now < d.since + LOAN_HOLD_HOURS:
		return 0
	var spare := mind.agent.money - (RESERVE_HONEST if honesty >= HONEST else RESERVE)
	var least := mini(d.amount, MIN_INSTALMENT) if d.kind == Debt.TAB else ceili(d.amount / 2.0)
	if spare < least:
		return 0
	return mini(spare, d.amount)


## L'abitante `debtor` ha davanti `creditor` (abitante o giocatore): salda quello che
## vuole e può di ogni debito che ha con lui. Restituisce un evento per pagamento:
## {"debt", "paid", "closed", "late", "regained"}.
static func settle_up(book: DebtBook, debtor: NpcMind, creditor: AgentState, now: float, terms: DebtTerms = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if book == null or creditor == null:
		return out
	for d in book.between(debtor.npc_id, creditor.id):
		var amount := repay_amount(debtor, d, now, terms)
		if amount <= 0:
			continue
		var res := repay(book, d, debtor.agent, creditor, amount, now)
		if int(res["paid"]) > 0:
			res["debt"] = d
			out.append(res)
	return out


# --- Solleciti e pazienza --------------------------------------------------------

## Giorni che `mind` aspetta dopo la scadenza prima di togliere il credito a `who`:
## di più a chi stima, di più se è gentile, di meno se è burbero o tirchio. Almeno uno.
static func patience_days(mind: NpcMind, who: StringName) -> float:
	var days := PATIENCE_DAYS + clampf(mind.regard_for(who) / 15.0, -2.0, 4.0)
	var p := mind.personality
	if p != null:
		if p.has_trait(&"gentile") or p.has_trait(&"generoso"):
			days += 2.0
		if p.has_trait(&"burbero"):
			days -= 1.0
	if Appraisal.greed(mind) > 1.1:
		days -= 1.0
	return maxf(1.0, days)


## È ora di ricordarglielo? Scaduto, e dall'ultima volta è passato abbastanza (R10).
static func should_remind(d: Debt, now: float) -> bool:
	if not d.is_overdue(now):
		return false
	var every := REMIND_EVERY_LOST if d.defaulted else REMIND_EVERY
	return d.last_reminder < 0.0 or now - d.last_reminder >= every


## Chi deve avere ricorda il debito `d` a chi deve (si sono incontrati). Pesa un po'
## sull'umore di tutti e due (`creditor` / `debtor` possono essere null). False se
## non era ancora ora, a meno di `force` (il giocatore che insiste).
static func remind(d: Debt, creditor: AgentState, debtor: AgentState, now: float, force := false) -> bool:
	if not force and not should_remind(d, now):
		return false
	d.reminders += 1
	d.last_reminder = now
	if creditor != null:
		creditor.add_mood(REMINDING_MOOD)
	if debtor != null:
		debtor.add_mood(REMINDED_MOOD)
	return true


## `mind` ha finito la pazienza per `d`? Scaduto da più giorni di quanti ne aspetta e
## già sollecitato; oppure, se non l'ha mai incontrato per dirglielo, NO_SHOW_DAYS dopo.
static func out_of_patience(mind: NpcMind, d: Debt, now: float) -> bool:
	if d.defaulted or not d.is_overdue(now):
		return false
	var patience := patience_days(mind, d.debtor)
	if d.reminders > 0:
		return d.days_overdue(now) >= patience
	return d.days_overdue(now) >= patience + NO_SHOW_DAYS


## I debiti verso `mind` per cui ha appena finito la pazienza: da adesso niente più
## credito a quelle persone (DebtBook.default_on). Chi chiama ne fa un fatto (fact_unpaid).
static func lapse(book: DebtBook, mind: NpcMind, now: float) -> Array[Debt]:
	var out: Array[Debt] = []
	if book == null:
		return out
	for d in book.of_creditor(mind.npc_id):
		if out_of_patience(mind, d, now):
			book.default_on(d, now)
			out.append(d)
	return out


## Chi doveva avere condona il debito `d` (lo cancella e non lo conta tra i soldi persi).
static func forgive(book: DebtBook, d: Debt) -> void:
	book.write_off(d, false)
	if book.owed(d.debtor, d.creditor) == 0:
		book.restore(d.creditor, d.debtor)


## Ha saldato dopo aver perso il credito: a `creditor` il vecchio torto pesa meno,
## come dopo delle scuse (MindMemory.accept_apology).
static func made_good(creditor: NpcMind, debtor: StringName) -> void:
	MindMemory.accept_apology(creditor, creditor.memory.find_by_key("%s|%s|%s" % [debtor, VERB_UNPAID, creditor.npc_id]))


# --- I fatti (li riporta WorldDebts con RumorBus.report) ---------------------------

## Quanto pesa, per chi doveva avere, un debito di `amount` euro non pagato (negativo).
static func unpaid_weight(amount: int) -> float:
	return -clampf(UNPAID_BASE + UNPAID_PER_EURO * amount, UNPAID_BASE, UNPAID_MAX)


## Quanto pesa, per chi doveva avere, vederseli tornare (di più se ormai non ci sperava).
static func paid_back_weight(late: bool) -> float:
	return PAID_BACK_LATE_WEIGHT if late else PAID_BACK_WEIGHT


# --- Chiedere un prestito (tra abitanti) ---------------------------------------------

## Quanti euro `mind` vorrebbe farsi prestare adesso (0 = non ne ha bisogno, o non
## lo chiederebbe: un bambino mai, un orgoglioso solo a tasche vuote).
static func wants_to_borrow(mind: NpcMind) -> int:
	if mind.agent == null or Childhood.is_child(mind) or mind.agent.money >= BROKE:
		return 0
	if mind.personality != null and mind.personality.has_trait(&"orgoglioso") and mind.agent.money > 0:
		return 0
	return LOAN_ASK


## `mind` è a secco e ha intorno `others` (menti di chi è lì con lui, svegli): chiede
## un prestito a quello che gliene farebbe di più, tra quelli che non gli stanno
## antipatici e a cui non deve già dei soldi. Una richiesta ogni ASK_EVERY ore (R10).
## Restituisce {} (non chiede), {"lender", "amount", "debt"} (glieli ha dati) o
## {"lender", "amount": 0} (gli ha detto di no).
static func seek_loan(book: DebtBook, mind: NpcMind, others: Array, now: float, terms: DebtTerms = null) -> Dictionary:
	var want := wants_to_borrow(mind)
	if book == null or want <= 0 or others.is_empty():
		return {}
	if now - float(book.asked.get(mind.npc_id, -INF)) < ASK_EVERY:
		return {}
	var best: NpcMind = null
	var best_room := -1
	for other: NpcMind in others:
		if other.npc_id == mind.npc_id or other.agent == null or Childhood.is_child(other):
			continue
		if mind.regard_for(other.npc_id) <= MindMemory.GRUDGE or book.owed(mind.npc_id, other.npc_id) > 0:
			continue
		var left := int(loan_offer(other, mind.npc_id, want, book, terms)["room"])
		if left > best_room:
			best_room = left
			best = other
	if best == null:
		return {}
	book.asked[mind.npc_id] = now
	var amount := mini(want, best_room)
	if amount < MIN_LOAN:
		return {"lender": best, "amount": 0}
	var d := lend(book, best.agent, mind.agent, amount, now, terms, "prestito")
	if d == null:
		return {"lender": best, "amount": 0}
	return {"lender": best, "amount": amount, "debt": d}


## Si fa segnare anche il superfluo (un bicchiere)? Chi ha pochi scrupoli o è molto
## impulsivo sì; gli altri a credito prendono solo quello che serve per vivere.
static func buys_extras_on_credit(mind: NpcMind) -> bool:
	var p := mind.personality
	if p == null:
		return false
	return p.get_axis(&"morality") < EXTRAS_MORALITY or p.get_axis(&"impulsivity") >= EXTRAS_IMPULSIVITY


# --- Morte, eredità, quaderno gonfiato, partenza -------------------------------------

## `dead` è morto: quello che doveva non lo rivedrà nessuno (soldi persi, ma non è una
## colpa: niente nei precedenti); quello che doveva avere passa a `heir` (il marito o
## la moglie), e se non c'è nessuno si cancella.
static func on_death(book: DebtBook, dead: StringName, heir: StringName = &"") -> void:
	for d in book.of_debtor(dead):
		book.write_off(d, false)
	for d in book.of_creditor(dead):
		if heir != &"" and heir != d.debtor:
			book.pass_on(d, heir)
		else:
			book.write_off(d, false)


## Chi eredita i crediti di `mind`: il marito o la moglie, se è tra `alive` (id -> qualsiasi).
static func heir_of(mind: NpcMind, alive: Dictionary) -> StringName:
	for id: Variant in mind.family:
		if mind.family[id] in Childhood.SPOUSES and alive.has(StringName(id)):
			return StringName(id)
	return &""


## Quanto chi deve avere DICE che gli si deve per `d`: chi gonfia il quaderno
## (DebtTerms.padding, il secondo quaderno della Pina) arrotonda in su.
static func claimed(d: Debt, terms: DebtTerms = null) -> int:
	var pad := _terms(terms).padding_of(d.creditor) if d.kind == Debt.TAB else 0.0
	return ceili(d.amount * (1.0 + pad)) if pad > 0.0 else d.amount


## Scrive i debiti che ci sono già quando la partita comincia (una volta sola).
static func seed(book: DebtBook, now: float, terms: DebtTerms = null) -> void:
	if book.seeded:
		return
	book.seeded = true
	var t := _terms(terms)
	for row: Dictionary in t.starting:
		var kind := StringName(String(row.get("kind", Debt.TAB)))
		var since := now - float(row.get("days_ago", 0)) * 24.0
		var days := int(row.get("days", t.tab_days if kind == Debt.TAB else t.loan_days))
		var d := book.open(StringName(String(row.get("debtor", ""))), StringName(String(row.get("creditor", ""))),
				int(row.get("amount", 0)), kind, since, since + days * 24.0, String(row.get("what", "")))
		if d != null and bool(row.get("defaulted", false)):
			d.reminders = 2
			d.last_reminder = since + days * 24.0
			book.default_on(d, d.last_reminder)
