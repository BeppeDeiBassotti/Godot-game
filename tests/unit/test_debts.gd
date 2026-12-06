extends TestCase
## Debiti e prestiti (sim/economy/debt_book.gd, debt_rules.gd): il quaderno di chi
## tiene bottega, la confidenza che serve, i limiti secondo stima, carattere e
## precedenti, solleciti, credito perso, chi salda e chi no, eredità, salvataggio.

const ME := AgentState.PLAYER_ID
const DAY := 24.0

var book: DebtBook
var terms: DebtTerms
var ctx: WorldContext
var now := 3.0 * DAY + 10.0


func _init() -> void:
	book = DebtBook.new()
	terms = DebtTerms.new()
	terms.keepers = {&"pina": 30, &"rosa": 20}
	terms.never_pay = [&"bill"] as Array[StringName]
	terms.padding = {&"pina": 0.1}
	ctx = WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.day = 4
	ctx.hour = 10.0
	ctx.debts = book


func _mind(id: String, cash: int) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.agent.money = cash
	ctx.agents[m.npc_id] = m.agent
	ctx.minds[m.npc_id] = m
	return m


## Porta la stima di `mind` per `who` a `value` (senza ricordi di mezzo).
func _regard(mind: NpcMind, who: StringName, value: float) -> void:
	var r := mind.relationship_with(who)
	r.affection = value - (mind.regard_for(who) - r.affection)


func _action(m: NpcMind, id: StringName) -> NpcAction:
	for a in m.actions:
		if a.id == id:
			return a
	return null


# --- il registro -------------------------------------------------------------------

func test_a_tab_grows_and_keeps_its_first_due_date() -> void:
	var d := book.open(ME, &"pina", 5, Debt.TAB, now, now + 7 * DAY, "pane")
	var same := book.open(ME, &"pina", 3, Debt.TAB, now + DAY, now + 8 * DAY, "latte")
	assert_eq(same, d, "lo stesso conto")
	assert_eq(book.owed(ME, &"pina"), 8)
	assert_almost(d.due, now + 7 * DAY, 0.001, "la scadenza resta la prima")
	assert_eq(d.lines.size(), 2, "una riga del quaderno per volta")
	assert_eq(book.owed_by(ME), 8)
	assert_eq(book.owed_to(&"pina"), 8)
	assert_true(book.open(ME, ME, 5, Debt.TAB, now, now) == null, "non si deve a se stessi")
	assert_true(book.open(ME, &"pina", 0, Debt.TAB, now, now) == null)


func test_a_tab_and_a_loan_between_the_same_two_are_two_debts() -> void:
	book.open(ME, &"rosa", 5, Debt.TAB, now, now + DAY)
	book.open(ME, &"rosa", 10, Debt.LOAN, now, now + DAY)
	assert_eq(book.between(ME, &"rosa").size(), 2)
	assert_eq(book.owed(ME, &"rosa"), 15)


func test_paying_down_closes_and_goes_in_the_record() -> void:
	var d := book.open(ME, &"pina", 8, Debt.TAB, now, now + 7 * DAY)
	assert_false(book.pay_down(d, 3, now + DAY))
	assert_eq(d.amount, 5)
	assert_true(book.pay_down(d, 99, now + 2 * DAY), "non si paga più di quello che si deve")
	assert_eq(book.owed(ME, &"pina"), 0)
	assert_eq(book.record_of(&"pina", ME)["paid"], 1)
	var late := book.open(ME, &"pina", 4, Debt.TAB, now, now + DAY)
	book.pay_down(late, 4, now + 3 * DAY)
	assert_eq(book.record_of(&"pina", ME)["late"], 1, "saldato dopo la scadenza")


func test_the_book_survives_a_real_json_round_trip() -> void:
	var d := book.open(&"bill", &"rosa", 23, Debt.TAB, now - 40 * DAY, now - 33 * DAY, "bicchieri")
	d.reminders = 2
	d.last_reminder = now - 30 * DAY
	book.default_on(d, now - 30 * DAY)
	book.open(ME, &"don_livio", 10, Debt.LOAN, now, now + 5 * DAY)
	book.pay_down(book.open(ME, &"pina", 4, Debt.TAB, now, now + DAY), 4, now)
	book.asked[&"bill"] = now
	book.seeded = true
	var text := JSON.stringify(SaveCodec.plain(book.to_dict()))
	var back := DebtBook.new()
	back.load_dict(JSON.parse_string(text))
	assert_eq(JSON.stringify(SaveCodec.plain(back.to_dict())), text, "andata e ritorno identica")
	assert_eq(back.owed(&"bill", &"rosa"), 23)
	assert_true(back.is_cut(&"rosa", &"bill"))
	assert_true(back.find(&"bill", &"rosa", Debt.TAB).defaulted)
	assert_eq(back.record_of(&"pina", ME)["paid"], 1)
	assert_true(back.seeded)
	var next := back.open(ME, &"rosa", 1, Debt.TAB, now, now)
	assert_true(next.id > 2, "gli id non ripartono da capo")
	var empty := DebtBook.new()
	empty.load_dict({})
	assert_false(empty.seeded, "un salvataggio di prima dei debiti riparte dai debiti di inizio partita")


# --- la confidenza e il limite ----------------------------------------------------------

func test_credit_is_a_progression_first_the_tab_then_the_loan() -> void:
	var rosa := _mind("rosa", 150)
	_regard(rosa, ME, 0.0)
	assert_false(DebtRules.unlocked(rosa, ME, Debt.TAB), "a un forestiero non si segna niente")
	assert_eq(DebtRules.tab_offer(rosa, ME, 3, book, terms)["why"], DebtRules.NO_CONFIDENCE)
	_regard(rosa, ME, DebtRules.TAB_CONFIDENCE + 2.0)
	assert_true(DebtRules.unlocked(rosa, ME, Debt.TAB), "un po' di confidenza: il conto sì")
	assert_false(DebtRules.unlocked(rosa, ME, Debt.LOAN), "i soldi in prestito non ancora")
	assert_eq(DebtRules.loan_offer(rosa, ME, 10, book, terms)["why"], DebtRules.NO_CONFIDENCE)
	_regard(rosa, ME, DebtRules.LOAN_CONFIDENCE + 5.0)
	assert_true(DebtRules.unlocked(rosa, ME, Debt.LOAN))
	assert_true(DebtRules.loan_offer(rosa, ME, 10, book, terms)["ok"], "in confidenza presta")


func test_the_limit_follows_esteem() -> void:
	var pina := _mind("pina", 200)
	_regard(pina, ME, 10.0)
	var low := DebtRules.credit_limit(pina, ME, Debt.TAB, book, terms)
	_regard(pina, ME, 60.0)
	var high := DebtRules.credit_limit(pina, ME, Debt.TAB, book, terms)
	assert_true(low > 0, "sopra la soglia qualcosa segna")
	assert_true(high >= low * 2, "a chi stima segna molto di più (%d contro %d)" % [high, low])


func test_only_who_keeps_a_notebook_gives_a_tab_but_anyone_can_lend() -> void:
	var giulia := _mind("giulia", 120)
	_regard(giulia, ME, 50.0)
	assert_eq(DebtRules.why_not(giulia, ME, Debt.TAB, book, terms), DebtRules.NO_BOOK)
	assert_true(DebtRules.credit_limit(giulia, ME, Debt.LOAN, book, terms) > 0)
	var nino := _mind("nino", 15)
	_regard(nino, ME, 80.0)
	assert_eq(DebtRules.why_not(nino, ME, Debt.LOAN, book, terms), DebtRules.NO_CHILD, "un bambino non presta soldi")


func test_who_trusts_gives_more_than_the_stingy() -> void:
	var a := _mind("giulia", 100)
	var b := _mind("ines", 100)
	_regard(a, ME, 40.0)
	_regard(b, ME, 40.0)
	a.personality.set_axis(&"trust", 90.0)
	b.personality.set_axis(&"trust", 10.0)
	assert_true(DebtRules.character_factor(a) > DebtRules.character_factor(b))


func test_history_widens_or_halves_the_credit() -> void:
	assert_true(DebtRules.history_factor({"paid": 2}) > 1.0)
	assert_true(DebtRules.history_factor({"late": 1}) < 1.0)
	assert_almost(DebtRules.history_factor({"lost": 1}), 0.5)
	assert_almost(DebtRules.history_factor({"paid": 50}), 1.0 + DebtRules.PAID_BONUS * DebtRules.PAID_MAX, 0.001, "il bonus ha un tetto")


func test_a_bad_name_halves_the_credit_with_everybody() -> void:
	var pina := _mind("pina", 200)
	_regard(pina, ME, 40.0)
	var before := DebtRules.credit_limit(pina, ME, Debt.TAB, book, terms)
	var heard := Memory.new()
	heard.subject = ME
	heard.verb = DebtRules.VERB_UNPAID
	heard.object = &"rosa"
	heard.source = Memory.Source.HEARD
	heard.reliability = 0.8
	heard.game_time = now
	pina.memory.add(heard)
	_regard(pina, ME, 40.0)  # la voce abbassa anche la stima: qui si guarda solo la nomea
	var after := DebtRules.credit_limit(pina, ME, Debt.TAB, book, terms)
	assert_true(after <= before / 2.0 + 1.0 and after < before, "ha sentito che non paga: metà credito (%d → %d)" % [before, after])


func test_the_tab_stops_at_the_limit() -> void:
	var rosa := _mind("rosa", 150)
	_regard(rosa, ME, 30.0)
	var limit := DebtRules.credit_limit(rosa, ME, Debt.TAB, book, terms)
	assert_true(limit >= 6)
	assert_not_null(DebtRules.put_on_tab(book, rosa, ME, limit - 2, "pranzo", now, terms))
	assert_eq(DebtRules.room(rosa, ME, Debt.TAB, book, terms), 2)
	assert_true(DebtRules.put_on_tab(book, rosa, ME, 3, "bicchiere", now, terms) == null, "oltre il limite non segna")
	assert_eq(DebtRules.tab_offer(rosa, ME, 3, book, terms)["why"], DebtRules.NO_ROOM)
	assert_eq(book.owed(ME, &"rosa"), limit - 2)


func test_a_loan_moves_the_money_through_the_one_door() -> void:
	var livio := _mind("don_livio", 40)
	var me := AgentState.create(ME)
	_regard(livio, ME, 50.0)
	var offer := DebtRules.loan_offer(livio, ME, 8, book, terms)
	assert_true(offer["ok"], "8 euro a uno che stima li presta")
	assert_false(DebtRules.loan_offer(livio, ME, 30, book, terms)["ok"], "non presta più di una parte di quello che ha")
	var d := DebtRules.lend(book, livio.agent, me, 8, now, terms)
	assert_not_null(d)
	assert_eq(me.money, 8)
	assert_eq(livio.agent.money, 32)
	assert_almost(d.due, now + terms.loan_days * DAY)
	assert_true(DebtRules.lend(book, livio.agent, me, 500, now, terms) == null, "non può prestare quello che non ha")
	assert_eq(book.owed(ME, &"don_livio"), 8)


func test_a_broke_lender_says_he_has_none() -> void:
	var livio := _mind("don_livio", 2)
	_regard(livio, ME, 60.0)
	assert_eq(DebtRules.loan_offer(livio, ME, 5, book, terms)["why"], DebtRules.NO_MONEY)


# --- il ritorno --------------------------------------------------------------------------

func test_the_player_repays_and_closes() -> void:
	var rosa := _mind("rosa", 0)
	var me := AgentState.create(ME)
	me.money = 6
	var d := book.open(ME, &"rosa", 10, Debt.TAB, now, now + 7 * DAY)
	var res := DebtRules.repay(book, d, me, rosa.agent, 10, now + DAY)
	assert_eq(res["paid"], 6, "dà quello che ha")
	assert_false(res["closed"])
	assert_eq(rosa.agent.money, 6)
	me.money = 10
	res = DebtRules.repay(book, d, me, rosa.agent, 10, now + DAY)
	assert_eq(res["paid"], 4, "non più di quello che deve")
	assert_true(res["closed"])
	assert_eq(me.money, 6)


func test_an_honest_villager_settles_when_he_meets_the_creditor() -> void:
	var ernesto := _mind("ernesto", 30)
	var pina := _mind("pina", 0)
	book.open(&"ernesto", &"pina", 12, Debt.TAB, now, now + 7 * DAY)
	var events := DebtRules.settle_up(book, ernesto, pina.agent, now + DAY, terms)
	assert_eq(events.size(), 1)
	assert_true(events[0]["closed"])
	assert_eq(pina.agent.money, 12)
	assert_eq(book.owed(&"ernesto", &"pina"), 0)


func test_a_shirker_pays_only_after_a_reminder_and_bill_never() -> void:
	var gigi := _mind("gigi", 60)
	gigi.personality.set_axis(&"morality", 20.0)
	var rosa := _mind("rosa", 0)
	var d := book.open(&"gigi", &"pina", 10, Debt.TAB, now, now + DAY)
	assert_eq(DebtRules.repay_amount(gigi, d, now + 2 * DAY, terms), 0, "il furbo aspetta che glielo ricordino")
	assert_true(DebtRules.remind(d, null, gigi.agent, now + 2 * DAY))
	assert_eq(DebtRules.repay_amount(gigi, d, now + 2 * DAY, terms), 10)
	var bill := _mind("bill", 60)
	var b := book.open(&"bill", &"rosa", 5, Debt.TAB, now, now + DAY)
	DebtRules.remind(b, rosa.agent, bill.agent, now + 2 * DAY)
	assert_eq(DebtRules.repay_amount(bill, b, now + 2 * DAY, terms), 0, "Bill non paga mai")
	assert_true(DebtRules.settle_up(book, bill, rosa.agent, now + 2 * DAY, terms).is_empty())


func test_nobody_empties_his_pockets_and_a_loan_does_not_come_back_at_once() -> void:
	var toni := _mind("toni", 12)
	var d := book.open(&"toni", &"rosa", 9, Debt.TAB, now, now + 7 * DAY)
	assert_eq(DebtRules.repay_amount(toni, d, now, terms), 12 - DebtRules.RESERVE_HONEST, "si tiene l'indispensabile")
	toni.agent.money = 5
	assert_eq(DebtRules.repay_amount(toni, d, now, terms), 0, "con cinque euro in tasca non salda")
	toni.agent.money = 60
	var loan := book.open(&"toni", &"ernesto", 20, Debt.LOAN, now, now + 5 * DAY)
	assert_eq(DebtRules.repay_amount(toni, loan, now + 1.0, terms), 0, "appena avuto non lo ridà")
	assert_eq(DebtRules.repay_amount(toni, loan, now + DAY, terms), 20)


# --- solleciti e pazienza ---------------------------------------------------------------------

func test_reminders_start_after_the_due_date_and_not_every_tick() -> void:
	var rosa := _mind("rosa", 0)
	var me := AgentState.create(ME)
	var d := book.open(ME, &"rosa", 10, Debt.TAB, now, now + 7 * DAY)
	assert_false(DebtRules.remind(d, rosa.agent, me, now + DAY), "prima della scadenza non dice niente")
	assert_true(DebtRules.remind(d, rosa.agent, me, now + 8 * DAY))
	assert_true(me.mood_bonus < 0.0, "sentirselo ricordare non fa piacere")
	assert_false(DebtRules.remind(d, rosa.agent, me, now + 8 * DAY + 1.0), "non due volte nello stesso giorno")
	assert_true(DebtRules.remind(d, rosa.agent, me, now + 9 * DAY))
	assert_eq(d.reminders, 2)
	assert_true(DebtRules.remind(d, rosa.agent, me, now + 9 * DAY + 0.1, true), "il giocatore può insistere")


func test_after_the_reminders_patience_ends_and_credit_is_lost() -> void:
	var rosa := _mind("rosa", 0)
	_regard(rosa, ME, 20.0)
	var d := book.open(ME, &"rosa", 10, Debt.TAB, now, now + 7 * DAY)
	var patience := DebtRules.patience_days(rosa, ME)
	assert_true(DebtRules.lapse(book, rosa, now + 8 * DAY).is_empty(), "appena scaduto aspetta")
	DebtRules.remind(d, rosa.agent, null, now + 8 * DAY)
	assert_true(DebtRules.lapse(book, rosa, now + (7 + patience - 0.5) * DAY).is_empty())
	var lost := DebtRules.lapse(book, rosa, now + (7 + patience + 0.1) * DAY)
	assert_eq(lost.size(), 1)
	assert_true(d.defaulted)
	assert_true(book.is_cut(&"rosa", ME))
	assert_eq(DebtRules.tab_offer(rosa, ME, 1, book, terms)["why"], DebtRules.NO_CREDIT, "non gli segna più niente")
	assert_true(DebtRules.lapse(book, rosa, now + 30 * DAY).is_empty(), "il credito si perde una volta sola")


func test_without_ever_meeting_patience_lasts_a_few_days_more() -> void:
	var rosa := _mind("rosa", 0)
	_regard(rosa, ME, 20.0)
	var d := book.open(ME, &"rosa", 10, Debt.TAB, now, now + 7 * DAY)
	var patience := DebtRules.patience_days(rosa, ME)
	assert_false(DebtRules.out_of_patience(rosa, d, now + (7 + patience + 1) * DAY), "non gliel'ha ancora potuto dire")
	assert_true(DebtRules.out_of_patience(rosa, d, now + (7 + patience + DebtRules.NO_SHOW_DAYS + 0.1) * DAY))


func test_patience_follows_esteem_and_character() -> void:
	var rosa := _mind("rosa", 0)
	_regard(rosa, ME, 60.0)
	var friend := DebtRules.patience_days(rosa, ME)
	_regard(rosa, ME, -30.0)
	assert_true(friend > DebtRules.patience_days(rosa, ME), "a chi stima dà più tempo")
	assert_true(DebtRules.patience_days(rosa, ME) >= 1.0)
	var livio := _mind("don_livio", 0)
	_regard(livio, ME, 60.0)
	assert_true(DebtRules.patience_days(livio, ME) > friend, "il gentile aspetta più dell'ostessa che conta i soldi")


func test_paying_after_losing_credit_gets_it_back_but_the_record_stays() -> void:
	var rosa := _mind("rosa", 0)
	_regard(rosa, ME, 30.0)
	var me := AgentState.create(ME)
	me.money = 50
	var clean := DebtRules.credit_limit(rosa, ME, Debt.TAB, book, terms)
	var d := book.open(ME, &"rosa", 10, Debt.TAB, now, now + 7 * DAY)
	book.default_on(d, now + 12 * DAY)
	var res := DebtRules.repay(book, d, me, rosa.agent, 10, now + 13 * DAY)
	assert_true(res["closed"] and res["late"] and res["regained"])
	assert_false(book.is_cut(&"rosa", ME))
	var after := DebtRules.credit_limit(rosa, ME, Debt.TAB, book, terms)
	assert_true(after > 0 and after < clean, "gli rifà credito, ma meno di prima (%d contro %d)" % [after, clean])


func test_the_weight_of_an_unpaid_debt_grows_with_the_sum() -> void:
	assert_true(DebtRules.unpaid_weight(5) < 0.0)
	assert_true(DebtRules.unpaid_weight(40) < DebtRules.unpaid_weight(5))
	assert_almost(DebtRules.unpaid_weight(1000), -DebtRules.UNPAID_MAX)
	assert_true(MindMemory.JUDGED.has(DebtRules.VERB_UNPAID) and MindMemory.JUDGED.has(DebtRules.VERB_PAID_BACK))
	assert_true(MindMemory.JUDGED.has(DebtRules.VERB_LENT) and MindMemory.JUDGED.has(DebtRules.VERB_FORGAVE))
	assert_eq(Offense.GRADES[DebtRules.VERB_UNPAID], Offense.Grade.NUISANCE, "non pagare è una bravata, non un furto")
	for verb: StringName in [DebtRules.VERB_UNPAID, DebtRules.VERB_PAID_BACK, DebtRules.VERB_LENT, DebtRules.VERB_FORGAVE]:
		assert_true(MemoryText.VERBS.has(verb), "si può raccontare: %s" % verb)


func test_an_unpaid_debt_lowers_the_esteem_and_making_good_softens_it() -> void:
	var rosa := _mind("rosa", 0)
	var before := rosa.regard_for(ME)
	var fact := Memory.new()
	fact.subject = ME
	fact.verb = DebtRules.VERB_UNPAID
	fact.object = &"rosa"
	fact.emotional_weight = DebtRules.unpaid_weight(20)
	fact.game_time = now
	rosa.memory.add(fact)
	var angry := rosa.regard_for(ME)
	assert_true(angry < before - 3.0, "la stima scende (%.1f → %.1f)" % [before, angry])
	DebtRules.made_good(rosa, ME)
	assert_true(rosa.regard_for(ME) > angry, "saldato: il torto pesa meno")


# --- tra abitanti ---------------------------------------------------------------------------

func test_what_is_missing_for_a_meal_goes_on_the_notebook() -> void:
	var toni := _mind("toni", 3)
	var rosa := _mind("rosa", 0)
	_regard(rosa, &"toni", 30.0)
	var lunch := _action(toni, &"pranzo_osteria")
	if lunch == null:
		lunch = _action(_mind("ernesto", 3), &"pranzo_osteria")
		toni = ctx.minds[&"ernesto"]
		_regard(rosa, toni.npc_id, 30.0)
	assert_not_null(lunch)
	toni.current_target = lunch.target_place
	ctx.on_duty[lunch.target_place] = [&"rosa"] as Array[StringName]
	var mood := toni.agent.mood_bonus
	var out := Livelihood.settle(lunch, toni, ctx)
	var cost := Livelihood.cost_of(lunch, toni)
	assert_eq(out["paid"], 3, "dà quello che ha")
	assert_eq(out["tab"], cost - 3, "il resto lo segna la Rosa")
	assert_eq(out["short"], 0)
	assert_eq(book.owed(toni.npc_id, &"rosa"), cost - 3)
	assert_almost(toni.agent.mood_bonus, mood, 0.001, "segnato sul conto non ci sta male")
	assert_eq(rosa.agent.money, 3)


func test_without_credit_it_is_as_before() -> void:
	var bill := _mind("bill", 0)
	var rosa := _mind("rosa", 0)
	var d := book.open(&"bill", &"rosa", 23, Debt.TAB, now - 40 * DAY, now - 33 * DAY)
	book.default_on(d, now - 30 * DAY)
	var lunch := _action(_mind("ernesto", 0), &"pranzo_osteria")
	assert_not_null(lunch)
	bill.current_target = lunch.target_place
	ctx.on_duty[lunch.target_place] = [&"rosa"] as Array[StringName]
	var out := Livelihood.settle(lunch, bill, ctx)
	assert_eq(out["tab"], 0, "a Bill la Rosa non segna più niente")
	assert_true(int(out["short"]) > 0)
	assert_eq(book.owed(&"bill", &"rosa"), 23)
	assert_eq(rosa.agent.money, 0)


func test_only_the_careless_drink_on_credit() -> void:
	var ernesto := _mind("ernesto", 0)
	var rosa := _mind("rosa", 0)
	_regard(rosa, &"ernesto", 40.0)
	var drink := _action(ernesto, &"carte")
	assert_not_null(drink)
	assert_false(Livelihood.is_essential(drink), "una partita a carte non serve per vivere")
	ernesto.current_target = drink.target_place
	ctx.on_duty[drink.target_place] = [&"rosa"] as Array[StringName]
	assert_true(Livelihood.tab_room(drink, ernesto, ctx) >= Livelihood.cost_of(drink, ernesto), "il credito ci sarebbe")
	ernesto.personality.set_axis(&"morality", 80.0)
	ernesto.personality.set_axis(&"impulsivity", 20.0)
	assert_false(Livelihood.affordable(drink, ernesto, null, ctx), "chi è posato non beve a credito")
	ernesto.personality.set_axis(&"morality", 30.0)
	assert_true(Livelihood.affordable(drink, ernesto, null, ctx), "chi ha pochi scrupoli sì")
	assert_false(Livelihood.affordable(drink, ernesto), "senza registro dei debiti è come prima")


func test_a_broke_villager_asks_whoever_likes_him_best() -> void:
	var bill := _mind("bill", 1)
	var livio := _mind("don_livio", 40)
	var pina := _mind("pina", 200)
	_regard(livio, &"bill", 40.0)
	_regard(pina, &"bill", -10.0)
	_regard(bill, &"don_livio", 20.0)
	_regard(bill, &"pina", 0.0)
	var res := DebtRules.seek_loan(book, bill, [pina, livio], now, terms)
	assert_eq((res["lender"] as NpcMind).npc_id, &"don_livio")
	assert_true(int(res["amount"]) >= DebtRules.MIN_LOAN)
	assert_eq(bill.agent.money, 1 + int(res["amount"]))
	assert_eq(book.owed(&"bill", &"don_livio"), int(res["amount"]))
	bill.agent.money = 0
	assert_true(DebtRules.seek_loan(book, bill, [pina, livio], now + 2.0, terms).is_empty(), "non richiede subito (R10)")
	var again := DebtRules.seek_loan(book, bill, [pina, livio], now + 2 * DAY, terms)
	assert_eq(int(again.get("amount", -1)), 0, "a chi deve già non chiede, e la Pina dice di no")
	assert_eq((again["lender"] as NpcMind).npc_id, &"pina")


func test_who_has_money_or_pride_does_not_ask() -> void:
	var giulia := _mind("giulia", 50)
	assert_eq(DebtRules.wants_to_borrow(giulia), 0)
	giulia.agent.money = 2
	assert_eq(DebtRules.wants_to_borrow(giulia), DebtRules.LOAN_ASK)
	giulia.personality.traits.append(&"orgoglioso")
	assert_eq(DebtRules.wants_to_borrow(giulia), 0, "l'orgoglioso chiede solo a tasche vuote")
	giulia.agent.money = 0
	assert_eq(DebtRules.wants_to_borrow(giulia), DebtRules.LOAN_ASK)
	assert_eq(DebtRules.wants_to_borrow(_mind("nino", 0)), 0, "un bambino non chiede prestiti")


# --- morte, quaderno gonfiato, dati --------------------------------------------------------------

func test_the_dead_do_not_pay_and_the_spouse_inherits() -> void:
	var rosa := _mind("rosa", 0)
	var gigi := _mind("gigi", 0)
	book.open(ME, &"rosa", 10, Debt.TAB, now, now + DAY)
	book.open(&"rosa", &"pina", 300, Debt.LOAN, now, now + 90 * DAY)
	var heir := DebtRules.heir_of(rosa, ctx.minds)
	assert_eq(heir, gigi.npc_id, "il marito")
	DebtRules.on_death(book, &"rosa", heir)
	assert_eq(book.owed(ME, &"gigi"), 10, "il conto dell'osteria adesso si deve a Gigi")
	assert_eq(book.owed(ME, &"rosa"), 0)
	assert_eq(book.owed_to(&"pina"), 0, "quello che doveva la Rosa non lo rivede nessuno")
	assert_eq(book.record_of(&"pina", &"rosa")["lost"], 0, "morire non è una colpa")


func test_the_second_notebook_of_pina_rounds_up() -> void:
	var d := book.open(ME, &"pina", 20, Debt.TAB, now, now + DAY)
	assert_eq(DebtRules.claimed(d, terms), 22, "dieci per cento inventato")
	var honest := book.open(ME, &"rosa", 20, Debt.TAB, now, now + DAY)
	assert_eq(DebtRules.claimed(honest, terms), 20)
	var loan := book.open(ME, &"pina", 20, Debt.LOAN, now, now + DAY)
	assert_eq(DebtRules.claimed(loan, terms), 20, "sui prestiti non c'è quaderno da gonfiare")


func test_forgiving_cancels_without_blame() -> void:
	var d := book.open(&"bill", &"don_livio", 10, Debt.LOAN, now, now + DAY)
	book.default_on(d, now + 5 * DAY)
	DebtRules.forgive(book, d)
	assert_eq(book.owed(&"bill", &"don_livio"), 0)
	assert_false(book.is_cut(&"don_livio", &"bill"))
	assert_eq(book.record_of(&"don_livio", &"bill")["lost"], 0)


func test_the_starting_debts_of_the_village_are_sound() -> void:
	var real := DebtTerms.default()
	assert_true(real.is_keeper(&"pina") and real.is_keeper(&"rosa"), "i due quaderni")
	assert_true(real.never_pays(&"bill"))
	DebtRules.seed(book, now)
	assert_true(book.seeded)
	assert_eq(book.debts.size(), real.starting.size())
	for d: Debt in book.debts.values():
		for id: StringName in [d.debtor, d.creditor]:
			assert_true(ResourceLoader.exists("res://data/npcs/%s.tres" % id), "esiste: %s" % id)
		if d.kind == Debt.TAB:
			assert_true(real.is_keeper(d.creditor), "un conto si ha solo con chi tiene un quaderno")
	assert_true(book.is_cut(&"rosa", &"bill"), "Bill il credito all'osteria se l'è già giocato")
	var count := book.debts.size()
	DebtRules.seed(book, now)
	assert_eq(book.debts.size(), count, "una volta sola")
	assert_true(book.describe(now).contains("bill deve"))


func test_every_line_has_a_fallback_that_reads() -> void:
	for key: StringName in DebtRules.LINES:
		var text := LineGrammar.finish(LineGrammar.render(String(DebtRules.LINES[key]), _mind("rosa", 0), ctx.rng), {"chi": "Bill", "soldi": "12 €"})
		assert_false(text.contains("{") or text.contains("[[") or text.contains("<<"), "battuta finita: %s → %s" % [key, text])
