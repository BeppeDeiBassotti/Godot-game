class_name Deal
extends RefCounted
## Una trattativa su una cosa, tra il giocatore e un abitante (logica pura). Tiene il
## prezzo che dice adesso l'abitante, il suo ultimo prezzo (che non dice) e la
## pazienza: ogni offerta sotto il suo limite la consuma, un'offerta da ridere la
## consuma di più e quando finisce l'abitante lascia perdere. Il baratto è un'offerta
## come le altre: la cosa data in cambio vale quello che lui offrirebbe per comprarla
## (Appraisal.bid), più gli euro aggiunti.

enum Side {
	BUY,   ## il giocatore compra una cosa dell'abitante
	SELL,  ## il giocatore vende una cosa sua all'abitante
}
enum Answer { ACCEPT, COUNTER, INSULTED, WALK }

## Quanto può scendere (o salire) al massimo dal primo prezzo.
const MAX_GIVE := 0.35
## Un'offerta sotto questa parte del prezzo (o, vendendo, sopra il doppio) è da ridere.
const INSULT_BELOW := 0.5
const INSULT_ABOVE := 2.0

var side: Side
var item: ItemInstance
## Il prezzo che l'abitante dice adesso.
var price: int = 0
## Il suo ultimo prezzo: comprando non scende sotto, vendendo non sale sopra.
var limit: int = 0
var first_price: int = 0
var patience: int = 2
var rounds: int = 0
## Il prezzo dell'accordo (-1 finché non c'è).
var settled: int = -1
## Baratto (solo BUY): la cosa del giocatore data in cambio e quanto vale per lui.
var barter: ItemInstance
var barter_value: int = 0
var insults: int = 0


## Apre la trattativa: il prezzo chiesto o offerto lo dice Appraisal. Null se non c'è
## niente da trattare (non la vende, non la vuole, non ha soldi).
static func open(mind: NpcMind, p_side: int, p_item: ItemInstance, who: StringName) -> Deal:
	var d := Deal.new()
	d.side = p_side as Side
	d.item = p_item
	var give := give_room(mind, who)
	if p_side == Side.BUY:
		if not Appraisal.sells(mind, p_item):
			return null
		d.price = Appraisal.ask(mind, p_item, who)
		d.limit = maxi(1, ceili(float(d.price) * (1.0 - give)))
	else:
		d.price = Appraisal.bid(mind, p_item.definition, who)
		if d.price <= 0:
			return null
		var cash := mind.agent.money if mind.agent != null else d.price
		d.limit = mini(cash, maxi(d.price, floori(float(d.price) * (1.0 + give))))
	d.first_price = d.price
	d.patience = patience_of(mind)
	return d


## Quanto è disposto a cedere sul primo prezzo (0..MAX_GIVE): di più se è generoso o se
## stima chi ha davanti, di meno se tiene ai soldi o è calcolatore.
static func give_room(mind: NpcMind, who: StringName) -> float:
	var g := 0.15 + 0.1 * clampf(mind.regard_for(who), 0.0, 100.0) / 100.0
	var p := mind.personality
	if p != null:
		if p.has_trait(&"generoso"):
			g += 0.1
		if p.has_trait(&"calcolatore"):
			g -= 0.1
	g -= (Appraisal.greed(mind) - 1.0) * 0.5
	return clampf(g, 0.0, MAX_GIVE)


## Quante offerte sbagliate sopporta: chi è socievole di più, l'impulsivo di meno.
static func patience_of(mind: NpcMind) -> int:
	var p := mind.personality
	if p == null:
		return 2
	var n := 2 + roundi(p.get_axis(&"sociability") / 40.0)
	if p.get_axis(&"impulsivity") > 70.0:
		n -= 1
	return maxi(n, 1)


## Il giocatore offre `offer` euro (comprando: quanto paga, baratto compreso; vendendo:
## quanto chiede). Risponde e aggiorna il prezzo.
func respond(offer: int) -> Answer:
	if settled >= 0:
		return Answer.ACCEPT
	rounds += 1
	var good := offer >= price if side == Side.BUY else offer <= price
	if good:
		settled = price if side == Side.BUY else offer
		return Answer.ACCEPT
	var within := offer >= limit if side == Side.BUY else offer <= limit
	if within:
		if rounds == 1 and absi(price - offer) >= 2:
			price = ceili((offer + price) / 2.0) if side == Side.BUY else floori((offer + price) / 2.0)
			return Answer.COUNTER
		settled = offer
		return Answer.ACCEPT
	var silly := float(offer) < float(price) * INSULT_BELOW if side == Side.BUY else float(offer) > float(price) * INSULT_ABOVE
	patience -= 2 if silly else 1
	if silly:
		insults += 1
	if patience <= 0:
		return Answer.WALK
	# si muove di metà verso il suo limite, non di più
	price = roundi(price + (limit - price) * 0.5)
	return Answer.INSULTED if silly else Answer.COUNTER


## Quanti euro mancano, oltre al baratto, per arrivare al prezzo di adesso (BUY).
func cash_needed() -> int:
	return maxi(price - barter_value, 0)


func is_settled() -> bool:
	return settled >= 0
