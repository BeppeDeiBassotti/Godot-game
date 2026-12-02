class_name Trade
extends RefCounted
## Chiude un affare (logica pura): sposta la cosa con Inventory.transfer() e i soldi
## con Money.pay(), le uniche porte (R6), e passa la proprietà a chi compra. Chi vende
## dà la cosa con le sue mani (`by` nella storia): per Challenge non è roba presa.

## Da questa onestà (asse morality) chi riceve in baratto più del prezzo dà il resto.
const HONEST := 60.0
## Un affare fatto mette un po' di buonumore a chi l'ha fatto.
const DEAL_MOOD := 2.0


## Chiude `d` tra `mind` e il giocatore `player`. `source` è dove sta la cosa
## dell'abitante (le sue tasche o un suo mobile). Restituisce {"ok", "change", "why"}:
## why = &"soldi" (non bastano), &"posto" (non entra), &"" se è andato.
static func close(d: Deal, mind: NpcMind, source: Inventory, player: AgentState, now: float) -> Dictionary:
	var out := {"ok": false, "change": 0, "why": &""}
	if d == null or not d.is_settled() or mind.agent == null or player == null:
		return out
	var npc := mind.agent
	if d.side == Deal.Side.BUY:
		var cash := maxi(d.settled - d.barter_value, 0)
		if player.money < cash:
			out["why"] = &"soldi"
			return out
		if not player.inventory.can_add(d.item) or (d.barter != null and not npc.inventory.can_add(d.barter)):
			out["why"] = &"posto"
			return out
		if d.barter != null:
			Inventory.transfer(d.barter, player.inventory, npc.inventory, player.id, now)
			d.barter.owner_id = mind.npc_id
		Inventory.transfer(d.item, source if source != null else npc.inventory, player.inventory, mind.npc_id, now)
		d.item.owner_id = player.id
		Money.pay(player, npc, cash)
		var extra := d.barter_value - d.settled
		if extra > 0 and mind.personality != null and mind.personality.get_axis(&"morality") >= HONEST:
			var change := mini(extra, npc.money)
			if Money.pay(npc, player, change):
				out["change"] = change
	else:
		if npc.money < d.settled:
			out["why"] = &"soldi"
			return out
		if not npc.inventory.can_add(d.item):
			out["why"] = &"posto"
			return out
		Inventory.transfer(d.item, player.inventory, npc.inventory, player.id, now)
		d.item.owner_id = mind.npc_id
		Money.pay(npc, player, d.settled)
	npc.add_mood(DEAL_MOOD)
	out["ok"] = true
	return out
