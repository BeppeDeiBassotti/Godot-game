class_name Money
extends RefCounted
## I soldi: euro interi in AgentState.money (scelta dell'utente: un numero in tasca,
## niente monete come oggetti). Ogni passaggio di soldi passa da pay() (R6), così un
## domani borseggio, mestieri e salvataggio li vedono tutti nello stesso posto.


## `from` paga `amount` euro a `to` (null = spesi nel mondo, o trovati se `from` è
## null). False (e niente cambia) se non bastano o la cifra non ha senso.
static func pay(from: AgentState, to: AgentState, amount: int) -> bool:
	if amount <= 0 or (from == null and to == null):
		return false
	if from != null and from.money < amount:
		return false
	if from != null:
		from.money -= amount
		from.money_changed.emit(from.money)
	if to != null:
		to.money += amount
		to.money_changed.emit(to.money)
	return true


## Mette in tasca a `agent` i soldi di partenza del listino (una volta, alla registrazione).
static func give_start(agent: AgentState, prices: PriceList = null) -> void:
	var amount := Prices.starting_purse(agent.id, prices)
	if amount > 0:
		pay(null, agent, amount)


## "12 €", per i testi.
static func text(amount: int) -> String:
	return "%d €" % amount
