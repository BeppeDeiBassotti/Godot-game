class_name TradeTalk
extends RefCounted
## Comprare, vendere, barattare e contrattare con un abitante (logica pura, aiutante di
## DialogueSession). Non decide i prezzi: li dice Appraisal, la trattativa la tiene
## Deal e l'affare lo chiude Trade (con le porte di oggetti e soldi). Qui ci sono solo
## le righe del menu, le parole e i ricordi che un affare lascia.
## Situazioni di frasario facoltative `commercio_*`, con ripiego in LINES.

## Le operazioni di una riga DialogueOption.Kind.TRADE (in `trade_op`).
const OPEN_BUY := &"apri_compra"
const OPEN_SELL := &"apri_vendi"
const PICK := &"scegli"
const ACCEPT := &"accetta"
const OFFER := &"offri"
const OPEN_BARTER := &"baratto"
const BARTER := &"dai_in_cambio"
const DROP := &"lascia"
## Le righe che cambiano solo l'elenco non contano come turno per TalkEnd.
const BROWSING: Array[StringName] = [OPEN_BUY, OPEN_SELL, OPEN_BARTER]

const MAX_ITEMS := 7
## Le offerte già pronte nel menu, in parte del prezzo detto (comprando; vendendo il contrario).
const BUY_OFFERS: Array[float] = [0.8, 0.6]
const SELL_ASKS: Array[float] = [1.25, 1.5]
## Peso dei ricordi: un affare pulito, un'offerta da ridere.
const DEAL_MEMORY := 4.0
const LOWBALL_MEMORY := -5.0

const LINES := {
	&"commercio_vetrina": "<<Guardi|Guarda>> pure. Ecco quello che ho.",
	&"commercio_niente": "Oggi non ho niente da vendere.",
	&"commercio_mostra": "Sentiamo. Cosa <<ha|hai>>?",
	&"commercio_niente_tuo": "Ma non <<ha|hai>> niente da vendere, mi pare.",
	&"commercio_prezzo": "{oggetto}? Per <<lei|te>>, {prezzo}.",
	&"commercio_offre": "Per {oggetto} <<le|ti>> do {prezzo}. Non di più.",
	&"commercio_non_vende": "Quello non si vende.",
	&"commercio_non_compra": "E cosa me ne faccio? No, grazie.",
	&"commercio_mio": "Ma {oggetto} è ((mio|mia))! E <<vorrebbe|vorresti>> vendermel((o|a))?",
	&"commercio_rubato": "Questa è roba di {padrone}. Non la compro, e <<farebbe|faresti>> bene a rendergliela.",
	&"commercio_controfferta": "Facciamo {prezzo}, e non se ne parla più.",
	&"commercio_offesa": "{offerta}? Mi <<prende|prendi>> in giro? Il prezzo è {prezzo}.",
	&"commercio_basta": "Lasciamo stare, va'. Non ho tempo da perdere.",
	&"commercio_fatto": "Affare fatto.",
	&"commercio_fatto_resto": "Affare fatto. E questo è il resto: {resto}.",
	&"commercio_baratto": "{baratto} per {oggetto}? <<Ci aggiunga|Aggiungici>> {resto} e siamo pari.",
	&"commercio_no_soldi": "Non <<ha|hai>> abbastanza, mi pare.",
	&"commercio_senza_soldi": "Mi piacerebbe, ma adesso non ho soldi.",
	&"commercio_posto": "E dove <<la mette|la metti>>? Non <<ha|hai>> più posto.",
	&"commercio_rifiuta": "Con <<lei|te>> non faccio affari.",
	&"commercio_lascia": "Come <<vuole|vuoi>>.",
	&"commercio_cosa": "Di cosa <<parla|parli>>? <<Mi dica|Dimmi>> cosa <<vuole|vuoi>>.",
}


## Si può trattare adesso? Non con chi ce l'ha con te, né dopo che ha lasciato perdere.
static func willing(s: DialogueSession) -> bool:
	return not s.trade_closed and s.player_agent != null and Appraisal.will_deal(s.mind, AgentState.PLAYER_ID)


## La trattativa ha preso il dialogo (elenchi o offerta aperta).
static func active(s: DialogueSession) -> bool:
	return s.deal != null or s.trade_view >= 0 or s.bartering


## Le cose che vende: una per tipo, dalle sue tasche e dai suoi mobili qui.
## Ogni voce: {"item", "source"}.
static func for_sale(s: DialogueSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Array[StringName] = []
	var sources: Array[Inventory] = []
	if s.mind.agent != null:
		sources.append(s.mind.agent.inventory)
	sources.append_array(s.stock)
	for inv in sources:
		for item in inv.items:
			if item.definition == null or seen.has(item.item_id) or not Appraisal.sells(s.mind, item):
				continue
			seen.append(item.item_id)
			out.append({"item": item, "source": inv})
			if out.size() >= MAX_ITEMS:
				return out
	return out


## Le cose del giocatore che si possono offrire (vendere o dare in baratto): una per tipo.
static func offerable(s: DialogueSession, except: ItemInstance = null) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var seen: Array[StringName] = []
	if s.player_agent == null:
		return out
	for item in s.player_agent.inventory.items:
		if item == except or item.definition == null or seen.has(item.item_id) or not Prices.tradable(item.definition):
			continue
		if s.player_agent.equipped_in(AgentState.SLOT_BACK) == item:
			continue
		seen.append(item.item_id)
		out.append(item)
		if out.size() >= MAX_ITEMS:
			break
	return out


## Le righe nell'elenco principale. Al banco (CounterTalk) ci sono sempre tutte e due,
## in cima, anche con la vetrina vuota o le tasche vuote: è un negozio, si va lì per
## quello (regola dell'utente, 13/12/2026).
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.at_counter:
		out.append(_row(OPEN_BUY, "Vorrei comprare qualcosa…"))
		out.append(_row(OPEN_SELL, "Vorrei vendere delle mie cose…"))
		return out
	if not willing(s) or s.off_shift:
		return out  # chi tiene bottega fuori dal turno non commercia (CounterTalk)
	if not for_sale(s).is_empty():
		out.append(_row(OPEN_BUY, "Cosa <<vende|vendi>>?…"))
	if not offerable(s).is_empty():
		out.append(_row(OPEN_SELL, "<<Le|Ti>> vendo una cosa…"))
	return out


## Le righe mentre si tratta.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var money := s.player_agent.money if s.player_agent != null else 0
	var d := s.deal
	if d != null:
		if d.side == Deal.Side.BUY:
			var cash := d.cash_needed()
			if cash <= money:
				var label := "Affare fatto: %s." % Money.text(cash) if d.barter == null else ("Affare fatto." if cash == 0 else "Affare fatto: ci aggiungo %s." % Money.text(cash))
				out.append(_row(ACCEPT, label, d.price))
			for f in BUY_OFFERS:
				if s.at_counter:
					break  # al banco i prezzi sono quelli (CounterTalk)
				var total := roundi(d.price * f)
				if total >= 1 and total < d.price and total - d.barter_value >= 0 and total - d.barter_value <= money:
					out.append(_row(OFFER, "Facciamo %s?" % Money.text(total - d.barter_value) if d.barter == null else "Ci aggiungo %s." % Money.text(total - d.barter_value), total))
			if d.barter == null and not s.at_counter and not offerable(s, d.item).is_empty():
				out.append(_row(OPEN_BARTER, "<<Le|Ti>> do qualcosa in cambio…"))
		else:
			out.append(_row(ACCEPT, "Affare fatto: %s." % Money.text(d.price), d.price))
			for f in SELL_ASKS:
				if s.at_counter:
					break
				var asked := roundi(d.price * f)
				if asked > d.price:
					out.append(_row(OFFER, "Facciamo %s?" % Money.text(asked), asked))
		out.append(_row(DROP, "Lascia stare."))
		return out
	if s.bartering:
		for item in offerable(s, null):
			out.append(_row(BARTER, "…%s" % MushroomLore.shown_name(item.definition, s.knowledge).to_lower(), -1, item))
	elif s.trade_view == Deal.Side.BUY:
		for row in for_sale(s):
			var item: ItemInstance = row["item"]
			out.append(_row(PICK, "…%s (%s)" % [MushroomLore.shown_name(item.definition, s.knowledge).to_lower(), Money.text(Appraisal.ask(s.mind, item, AgentState.PLAYER_ID))], -1, item))
	elif s.trade_view == Deal.Side.SELL:
		for item in offerable(s):
			out.append(_row(PICK, "…%s" % MushroomLore.shown_name(item.definition, s.knowledge).to_lower(), -1, item))
	out.append(_row(DROP, "Lascia stare. (hai %s)" % Money.text(money)))
	return out


## Il giocatore ha scelto una riga del commercio. Restituisce la battuta dell'abitante.
static func choose(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if BROWSING.has(o.trade_op):
		s.turns = maxi(s.turns - 1, 0)  # guardare la merce non stanca (TalkEnd)
	match o.trade_op:
		OPEN_BUY:
			if not willing(s):
				return _say(s, &"commercio_rifiuta", ctx, rng)
			if for_sale(s).is_empty():
				return _say(s, &"commercio_niente", ctx, rng)
			s.trade_view = Deal.Side.BUY
			return _say(s, &"commercio_vetrina", ctx, rng)
		OPEN_SELL:
			if not willing(s):
				return _say(s, &"commercio_rifiuta", ctx, rng)
			if offerable(s).is_empty():
				return _say(s, &"commercio_niente_tuo", ctx, rng)
			s.trade_view = Deal.Side.SELL
			return _say(s, &"commercio_mostra", ctx, rng)
		PICK:
			return pick(s, o.item, s.trade_view, ctx, rng)
		ACCEPT, OFFER:
			return offer(s, o.amount, ctx, rng)
		OPEN_BARTER, BARTER when s.at_counter:
			return CounterTalk.no_barter(s, ctx, rng)  # al banco si paga in soldi
		OPEN_BARTER:
			s.bartering = true
			return _say(s, &"commercio_mostra", ctx, rng)
		BARTER:
			return barter(s, o.item, ctx, rng)
	_reset(s)
	return _say(s, &"commercio_lascia", ctx, rng)


## Apre la trattativa su `item`: il prezzo lo dice lui.
static func pick(s: DialogueSession, item: ItemInstance, side: int, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	s.trade_view = -1
	if not willing(s):
		s.trade_closed = true
		return _say(s, &"commercio_rifiuta", ctx, rng)
	var values := {"oggetto": MemoryText.that(item.display_name)}
	if side == Deal.Side.SELL and Challenge.is_foreign(item, AgentState.PLAYER_ID):
		if item.owner_id == mind.npc_id:
			# vuoi vendergli la sua roba: da qui chiede conto (ChallengeTalk)
			if Challenge.wants_to_ask(mind, AgentState.PLAYER_ID, item, ctx.day):
				s.challenge = Challenge.ask(mind, item, ctx.day)
			return _say(s, &"commercio_mio", ctx, rng, values)
		if Ownership.recognises(mind, item):
			values["padrone"] = MemoryText.name_of(item.owner_id, s.names)
			return _say(s, &"commercio_rubato", ctx, rng, values)
	var d := Deal.open(mind, side, item, AgentState.PLAYER_ID)
	if d == null:
		if side == Deal.Side.SELL:
			var poor := Appraisal.bid(mind, item.definition, AgentState.PLAYER_ID, false) > 0  # la vorrebbe, ma in tasca non ha abbastanza
			return _say(s, &"commercio_senza_soldi" if poor else &"commercio_non_compra", ctx, rng)
		return _say(s, &"commercio_non_vende", ctx, rng)
	s.deal = d
	s.deal_source = _source_of(s, item)
	values["prezzo"] = Money.text(d.price)
	return _say(s, &"commercio_prezzo" if side == Deal.Side.BUY else &"commercio_offre", ctx, rng, values)


## Il giocatore offre `amount` euro in tutto (comprando, baratto compreso; vendendo è
## quanto chiede). -1 = il prezzo che ha detto lui.
static func offer(s: DialogueSession, amount: int, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var d := s.deal
	if d == null:
		return _say(s, &"commercio_cosa", ctx, rng)
	if amount < 0:
		amount = d.price
	if d.side == Deal.Side.BUY and maxi(amount - d.barter_value, 0) > s.player_agent.money:
		return _say(s, &"commercio_no_soldi", ctx, rng)
	var values := {"oggetto": MemoryText.that(d.item.display_name), "offerta": Money.text(amount)}
	var insults_before := d.insults
	var answer := d.respond(amount)
	if d.insults > insults_before and insults_before == 0:
		s.remember(&"lowballed", LOWBALL_MEMORY)
	match answer:
		Deal.Answer.ACCEPT:
			return _close(s, ctx, rng)
		Deal.Answer.WALK:
			_reset(s)
			s.trade_closed = true
			return _say(s, &"commercio_basta", ctx, rng)
	values["prezzo"] = Money.text(d.price)
	values["resto"] = Money.text(d.cash_needed())
	values["baratto"] = MemoryText.that(d.barter.display_name) if d.barter != null else ""
	if d.barter != null and answer == Deal.Answer.COUNTER:
		return _say(s, &"commercio_baratto", ctx, rng, values)
	return _say(s, &"commercio_offesa" if answer == Deal.Answer.INSULTED else &"commercio_controfferta", ctx, rng, values)


## Il giocatore offre `item` in cambio: vale quello che lui pagherebbe per averlo.
static func barter(s: DialogueSession, item: ItemInstance, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.bartering = false
	var d := s.deal
	if d == null or item == null:
		return _say(s, &"commercio_cosa", ctx, rng)
	var value := Appraisal.bid(s.mind, item.definition, AgentState.PLAYER_ID, false)
	if value <= 0 or (Challenge.is_foreign(item, AgentState.PLAYER_ID) and Ownership.recognises(s.mind, item)):
		return _say(s, &"commercio_non_compra", ctx, rng)
	d.barter = item
	d.barter_value = value
	return offer(s, value, ctx, rng)


## Una frase scritta che parla di comprare, vendere o di una cifra (FreeTalk la manda qui).
static func say_text(s: DialogueSession, c: Claim, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if c.act == PhraseActs.OFFER and s.deal != null:
		if s.at_counter and c.amount != s.deal.price:
			return CounterTalk.fixed_price(s, ctx, rng)  # al banco non si tratta
		var words := " %s " % KeywordReader.normalise(c.text)
		if c.amount < 0 and (words.contains("sconto") or words.contains("troppo car") or words.contains("costa troppo")):
			return offer(s, roundi(s.deal.price * BUY_OFFERS[0]) if s.deal.side == Deal.Side.BUY else roundi(s.deal.price * SELL_ASKS[0]), ctx, rng)
		var total := c.amount
		if total >= 0 and s.deal.side == Deal.Side.BUY:
			total += s.deal.barter_value  # "ci aggiungo 3 euro"
		return offer(s, total, ctx, rng)
	if s.off_shift:
		return CounterTalk.off_shift_line(s, ctx, rng)
	if not willing(s):
		return _say(s, &"commercio_rifiuta", ctx, rng)
	var side: int = Deal.Side.SELL if c.act == PhraseActs.SELL else Deal.Side.BUY
	var named := _named(s, c.text, side)
	if named != null:
		_reset(s)
		var line := pick(s, named, side, ctx, rng)
		# "te la do per 3 euro" con la cosa nominata: la cifra è già un'offerta
		if c.amount >= 0 and s.deal != null:
			return line + " " + offer(s, c.amount, ctx, rng)
		return line
	if c.act == PhraseActs.OFFER:
		return _say(s, &"commercio_cosa", ctx, rng)
	_reset(s)
	s.trade_view = side
	if side == Deal.Side.BUY:
		return _say(s, &"commercio_vetrina" if not for_sale(s).is_empty() else &"commercio_niente", ctx, rng)
	return _say(s, &"commercio_mostra", ctx, rng)


## La cosa nominata nella frase: tra quelle che vende lui (comprando) o che hai tu.
static func _named(s: DialogueSession, text: String, side: int) -> ItemInstance:
	var t := " %s " % KeywordReader.normalise(text)
	var candidates: Array[ItemInstance] = []
	if side == Deal.Side.BUY:
		for row in for_sale(s):
			candidates.append(row["item"])
	else:
		candidates = offerable(s)
	for item in candidates:
		if mentions(t, item.display_name):
			return item
	return null


## La frase (già normalizzata, con spazi ai lati) nomina `name`? Basta la radice delle
## parole lunghe: "castagne" vale per "Castagna", "porcini" per "Porcino".
static func mentions(t: String, name: String) -> bool:
	for word in KeywordReader.normalise(name).split(" ", false):
		if word.length() < 4:
			continue
		if not t.contains(" " + word.left(word.length() - 1)):
			return false
		return true
	return false


static func _close(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var d := s.deal
	var res := Trade.close(d, s.mind, s.deal_source, s.player_agent, ctx.total_hours())
	_reset(s)
	if not res["ok"]:
		return _say(s, &"commercio_no_soldi" if res["why"] == &"soldi" else &"commercio_posto", ctx, rng)
	if d.insults == 0:
		s.remember(&"traded_with", DEAL_MEMORY, d.item.item_id)
	var line := _say(s, &"commercio_fatto_resto", ctx, rng, {"resto": Money.text(int(res["change"]))}) if int(res["change"]) > 0 else _say(s, &"commercio_fatto", ctx, rng)
	if s.at_counter:
		# al banco: "Desidera altro?" e di nuovo la merce (CounterTalk)
		var more := CounterTalk.anything_else(s, d.side, ctx, rng)
		if more != "":
			line += " " + more
	return line


static func _reset(s: DialogueSession) -> void:
	s.deal = null
	s.deal_source = null
	s.trade_view = -1
	s.bartering = false


static func _source_of(s: DialogueSession, item: ItemInstance) -> Inventory:
	for inv in s.stock:
		if inv.has(item):
			return inv
	return s.mind.agent.inventory if s.mind.agent != null else null


static func _row(op: StringName, label: String, amount := -1, item: ItemInstance = null) -> DialogueOption:
	var o := DialogueOption.make(DialogueOption.Kind.TRADE, label)
	o.trade_op = op
	o.amount = amount
	o.item = item
	return o


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	var v := values.duplicate()
	v[Challenge.LISTENER] = Challenge.LISTENER_PLAYER
	for key: String in ["oggetto", "prezzo", "offerta", "resto", "baratto", "padrone"]:
		if not v.has(key):
			v[key] = ""
	return s.say_or(situation, ctx, rng, LINES[situation], v)
