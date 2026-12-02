class_name Livelihood
extends RefCounted
## Spese e guadagni di tutti i giorni (economia E2, scheda 13): quello che costa
## un'azione (un bicchiere all'osteria va a Rosa, la spesa esce dal paese) e quello
## che rende un mestiere (Ottavio vende latte e formaggio, Ernesto la legna, Giulia
## lavora da remoto). Le cifre stanno nel listino (PriceList.action_costs,
## action_payees, wages): un mestiere nuovo è una riga lì, non codice. I soldi
## passano sempre da Money.pay() (R6).
##
## Chi non ha i soldi lascia stare quello che non gli serve per vivere; il mangiare
## (un pasto, la spesa) lo prende lo stesso, dà quello che ha e ci sta male.

## Umore perso quando deve dire "non ho abbastanza".
const BROKE_MOOD := -6.0
## I bisogni per cui un'azione è necessaria: senza soldi si fa lo stesso.
const ESSENTIAL_NEEDS: Array[StringName] = [&"fame", &"sete"]


## Quanto costa `action` a `mind` (0 se è gratis o se i soldi andrebbero a lui
## stesso: Rosa non si paga il pranzo da sola).
static func cost_of(action: NpcAction, mind: NpcMind, prices: PriceList = null) -> int:
	var list := prices if prices != null else Prices.list()
	if list == null or action == null:
		return 0
	if payee_of(action, list) == mind.npc_id:
		return 0
	# a un bambino il piatto lo offre l'oste, o lo pagano i suoi (scheda 14)
	if Childhood.is_child(mind):
		return 0
	# marito e moglie non si pagano tra loro (Gigi all'osteria di Rosa)
	if mind.family.get(payee_of(action, list), &"") in Childhood.SPOUSES:
		return 0
	return int(list.action_costs.get(action.id, 0))


## A chi vanno i soldi di `action` (&"" = escono dal paese).
static func payee_of(action: NpcAction, prices: PriceList = null) -> StringName:
	var list := prices if prices != null else Prices.list()
	if list == null or action == null:
		return &""
	return StringName(list.action_payees.get(action.id, &""))


## Chi incassa davvero quando `mind` paga `action`: chi è al banco nel posto dove la
## fa (`ctx.on_duty`; quello del listino se c'è anche lui, se no il primo adulto: Gigi
## quando Rosa non c'è), altrimenti quello del listino. Null = i soldi escono dal
## paese: nessuno a cui darli, o chi doveva averli è morto. Un morto non incassa mai.
static func receiver(action: NpcAction, mind: NpcMind, ctx: WorldContext, prices: PriceList = null) -> AgentState:
	if ctx == null or action == null:
		return null
	var choice := payee_of(action, prices)
	var place: StringName = mind.current_target if mind.current_target != &"" else action.target_place
	var keepers: Array = ctx.on_duty.get(place, [])
	if not keepers.has(choice):
		for id: StringName in keepers:
			if id != mind.npc_id and not Childhood.is_child_age(int(ctx.ages.get(id, 0))):
				choice = id
				break
	var agent: AgentState = ctx.agents.get(choice)
	return agent if agent != null and not agent.condition.is_dead() else null


## Quanto rende `action` a `mind`, ogni volta che la fa (il suo mestiere).
static func wage_of(action: NpcAction, mind: NpcMind, prices: PriceList = null) -> int:
	var list := prices if prices != null else Prices.list()
	if list == null or action == null:
		return 0
	var mine: Dictionary = list.wages.get(mind.npc_id, {})
	return int(mine.get(action.id, 0))


## Vero se l'azione serve per vivere: dà da mangiare o da bere, o riempie la dispensa.
static func is_essential(action: NpcAction) -> bool:
	if action.restocks_pantry > 0:
		return true
	for key: Variant in action.satisfies:
		if ESSENTIAL_NEEDS.has(StringName(key)) and float(action.satisfies[key]) > 0.0:
			return true
	return false


## Se la può fare con i soldi che ha (quello che serve per vivere sempre).
static func affordable(action: NpcAction, mind: NpcMind, prices: PriceList = null) -> bool:
	if mind.agent == null:
		return true
	var cost := cost_of(action, mind, prices)
	return cost <= 0 or mind.agent.money >= cost or is_essential(action)


## Paga e incassa all'inizio dell'azione. Restituisce {paid, earned, short}: short =
## quanto mancava (ha dato quello che aveva e ci sta male).
static func settle(action: NpcAction, mind: NpcMind, ctx: WorldContext, prices: PriceList = null) -> Dictionary:
	var out := {"paid": 0, "earned": 0, "short": 0}
	if mind.agent == null:
		return out
	var cost := cost_of(action, mind, prices)
	if cost > 0:
		var payee := receiver(action, mind, ctx, prices)
		var paid := mini(cost, mind.agent.money)
		if paid > 0 and Money.pay(mind.agent, payee, paid):
			out["paid"] = paid
		out["short"] = cost - int(out["paid"])
		if int(out["short"]) > 0:
			mind.agent.add_mood(BROKE_MOOD)
	var wage := wage_of(action, mind, prices)
	if wage > 0 and Money.pay(null, mind.agent, wage):
		out["earned"] = wage
	return out


## Il giocatore gli ha portato `def`, che gli mancava per un obiettivo: è un
## lavoretto, e lo paga quanto lo pagherebbe comprandolo (Appraisal.bid: il tirchio
## meno, chi ne ha bisogno di più), se ha i soldi e non ce l'ha con lui. Restituisce
## gli euro dati (0 = solo un grazie).
static func pay_for_errand(mind: NpcMind, def: ItemDefinition, player: AgentState) -> int:
	if mind.agent == null or player == null or def == null:
		return 0
	if not Appraisal.will_deal(mind, player.id):
		return 0
	var amount := mini(Appraisal.bid(mind, def, player.id), mind.agent.money)
	if amount > 0 and Money.pay(mind.agent, player, amount):
		return amount
	return 0
