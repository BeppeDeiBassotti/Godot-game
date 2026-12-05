class_name NpcTheft
extends RefCounted
## Un abitante che porta via qualcosa a un altro per dispetto (logica pura).
## Quando e perché lo decide SocialIntentions (Intention.SPITE: un rancore, pochi
## scrupoli e un tiro di dado al giorno); l'obiettivo `dispetto` lo porta a casa
## dell'altro; qui c'è solo il gesto: se in casa non c'è nessuno prende una cosa dai
## suoi mobili. Il furto poi passa dalla porta di tutti i furti, WorldState.report_item_taken()
## (HomeTheft): il padrone se ne accorge tornando a casa, e la cosa addosso al ladro è
## "roba d'altri" (Challenge). Vedi docs/schede/11_dialoghi.md, sezione 2d.

## Peso nella scelta di cosa prendere, per tag: i soldi e i ricordi fanno più male.
const WANTS := {&"soldi": 4.0, &"ricordo": 2.5}
## Le chiavi non si toccano (aprirebbero un altro discorso: le serrature).
const NEVER: Array[StringName] = [&"chiave"]
## Umore di chi l'ha fatta franca, e di chi ha fatto la strada per niente.
const MOOD_DONE := 4.0
const MOOD_NOTHING := -2.0


## Cosa prenderebbe `thief` tra le cose di `victim_id` in `stock` (i suoi mobili): una
## cosa sua, che gli sta addosso, scelta a caso con i pesi di WANTS. Restituisce
## [oggetto, mobile in cui sta], o un elenco vuoto se non c'è niente da prendere.
static func pick(thief: NpcMind, victim_id: StringName, stock: Array[Inventory], rng: RandomNumberGenerator) -> Array:
	var found: Array = []
	var weights: Array[float] = []
	var total := 0.0
	for inv: Inventory in stock:
		for item: ItemInstance in inv.items:
			if item.owner_id != victim_id or item.definition == null or not thief.agent.inventory.can_add(item):
				continue
			var w := 1.0
			var skip := false
			for tag: StringName in NEVER:
				skip = skip or item.definition.has_tag(tag)
			for tag: StringName in WANTS:
				if item.definition.has_tag(tag):
					w = maxf(w, float(WANTS[tag]))
			if skip:
				continue
			found.append([item, inv])
			weights.append(w)
			total += w
	if found.is_empty():
		return []
	var roll := rng.randf() * total
	for i in found.size():
		roll -= weights[i]
		if roll <= 0.0:
			return found[i]
	return found[-1]


## Il padrone è tra i muri di casa sua, anche in un'altra stanza o a un altro piano
## (Cuccurullo in caserma sotto la sua stanza): il dispetto non si fa, e chi l'ha in
## agenda non ci sale neanche. `home_building` = l'edificio della casa, `owner_building`
## = quello in cui sta il padrone adesso (BuildingZones; &"" = all'aperto).
static func owner_in_building(home_building: StringName, owner_building: StringName) -> bool:
	return home_building != &"" and home_building == owner_building


## `thief` è arrivato a casa di `victim` per il dispetto. `present`: chi c'è in casa ed è
## sveglio (lui escluso). Se c'è il padrone non se la sente e lascia perdere; altrimenti
## prende una cosa da `stock` (passa di mano qui), il rancore si sfoga e l'intenzione
## si chiude. Restituisce {} se non ha preso niente, altrimenti {"item", "seen_by"}:
## chi era lì l'ha visto (da passare a WorldState.report_item_taken).
static func carry_out(thief: NpcMind, victim: NpcMind, stock: Array[Inventory], present: Array[StringName], now: float, rng: RandomNumberGenerator) -> Dictionary:
	var day := int(now / 24.0) + 1
	SocialIntentions.done(thief, Intention.SPITE, victim.npc_id, day)
	thief.intentions.tempted.erase(victim.npc_id)
	var got := [] if present.has(victim.npc_id) else pick(thief, victim.npc_id, stock, rng)
	if got.is_empty():
		thief.agent.add_mood(MOOD_NOTHING)
		return {}
	var item: ItemInstance = got[0]
	if not Inventory.transfer(item, got[1], thief.agent.inventory, thief.npc_id, now):
		return {}
	MindMemory.vent(thief, victim.npc_id)
	thief.agent.add_mood(MOOD_DONE)
	return {"item": item, "seen_by": present.duplicate()}
