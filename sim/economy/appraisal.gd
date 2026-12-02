class_name Appraisal
extends RefCounted
## Quanto vale una cosa PER UN ABITANTE (logica pura). Si parte dal prezzo del listino
## (Prices) e lo spostano tre cose: quanto gli serve (fame, un obiettivo fermo, roba che
## usa ogni giorno), il carattere (quanto tiene ai soldi, se è generoso o calcolatore)
## e chi ha davanti (a un amico fa lo sconto, a chi non sopporta alza il prezzo, con chi
## ce l'ha non tratta proprio). Nessuna regola per oggetto: un abitante nuovo o un
## oggetto nuovo funzionano da soli.

## Quanto ci guadagna chi vende: il prezzo chiesto è base × (1 + MARGIN), quello
## offerto per comprare base × (1 − MARGIN).
const MARGIN := 0.25
## Il cibo vale fino a tanto in più quando la fame è a zero.
const HUNGER_BONUS := 1.0
## Una cosa che gli manca per un obiettivo vale tanto di più (e la sua non la vende).
const GOAL_NEED := 2.0
## Roba che usa nelle sue giornate (Ownership.uses): la vuole un po' di più.
const USES_IT := 1.3
## Da quante ne ha in tasca, un'altra gli interessa meno.
const HAS_PLENTY := 3
const PLENTY := 0.6
## Una cosa che non gli piace (Personality.dislikes) vale la metà.
const DISLIKES := 0.5
## Sotto questo interesse non la compra.
const NO_INTEREST := 0.35
## Funghi velenosi e simili: nessuno in paese li compra.
const UNWANTED_TAGS: Array[StringName] = [&"velenoso", &"tossico", &"mortale", &"psicoattivo"]
## Sconto a chi stima al massimo, rincaro a chi stima al minimo.
const FRIEND_DISCOUNT := 0.2
const ENEMY_MARKUP := 0.4
## Quanto pesa l'affetto per la roba sua (Ownership.attachment) sul prezzo chiesto.
const ATTACHMENT_MARKUP := 0.5
## Il bisogno che il cibo soddisfa.
const HUNGER := &"fame"


## Quanto `mind` vuole una cosa di tipo `def` (1 = normale, 0 = per niente).
static func want(mind: NpcMind, def: ItemDefinition) -> float:
	if def == null:
		return 0.0
	for tag in UNWANTED_TAGS:
		if def.has_tag(tag):
			return 0.0
	var w := 1.0
	if def.has_tag(&"cibo") and mind.agent != null and mind.agent.needs.has(HUNGER):
		var hunger: float = (mind.agent.needs[HUNGER] as Need).value
		w += HUNGER_BONUS * clampf(1.0 - hunger / 100.0, 0.0, 1.0)
	if needed_for_goal(mind, def.id):
		w *= GOAL_NEED
	elif Ownership.uses(mind, def.id):
		w *= USES_IT
	if mind.agent != null and mind.agent.inventory.count(def.id) >= HAS_PLENTY:
		w *= PLENTY
	if mind.personality != null and mind.personality.dislikes.has(def.id):
		w *= DISLIKES
	return w


## Gli manca per un obiettivo aperto (il passo di adesso chiede quell'oggetto)?
static func needed_for_goal(mind: NpcMind, item_id: StringName) -> bool:
	for g in mind.goals.open_goals():
		var step := mind.goals.current_step(g)
		if step != null and step.needs_item == item_id:
			return true
	return false


## Quanto tiene ai soldi: 1 = normale, sopra = tirchio, sotto = di manica larga.
static func greed(mind: NpcMind) -> float:
	var p := mind.personality
	if p == null:
		return 1.0
	var g := remap(clampf(p.value_of(&"soldi"), 0.0, 100.0), 0.0, 100.0, 0.85, 1.2)
	if p.has_trait(&"generoso"):
		g *= 0.9
	if p.has_trait(&"calcolatore"):
		g *= 1.1
	return g


## Il prezzo come lo cambia la stima per `who`: sotto 1 = sconto, sopra = rincaro.
static func regard_factor(mind: NpcMind, who: StringName) -> float:
	var r := clampf(mind.regard_for(who), -100.0, 100.0)
	if r >= 0.0:
		return 1.0 - FRIEND_DISCOUNT * r / 100.0
	return 1.0 + ENEMY_MARKUP * -r / 100.0


## Tratta con `who`? No con chi ce l'ha (sotto MindMemory.GRUDGE) o con chi gli è ostile.
static func will_deal(mind: NpcMind, who: StringName) -> bool:
	return mind.regard_for(who) > MindMemory.GRUDGE and mind.hostility_toward(who) == Hostility.Level.NONE


## Venderebbe questa cosa sua? Solo roba sua o di nessuno, che si vende, che non gli
## serve per un obiettivo, e non l'ultimo boccone se ha fame.
static func sells(mind: NpcMind, item: ItemInstance) -> bool:
	var def := item.definition
	if not Prices.tradable(def) or (item.owner_id != mind.npc_id and item.owner_id != &""):
		return false
	if needed_for_goal(mind, def.id):
		return false
	if mind.agent != null and mind.agent.equipped_in(AgentState.SLOT_BACK) == item:
		return false
	if def.has_tag(&"cibo") and mind.agent != null and mind.agent.needs.has(HUNGER):
		var hunger: float = (mind.agent.needs[HUNGER] as Need).value
		if hunger < 40.0 and mind.agent.inventory.count(def.id) <= 1:
			return false
	return true


## Il prezzo che chiede a `buyer` per una cosa sua.
static func ask(mind: NpcMind, item: ItemInstance, buyer: StringName) -> int:
	var def := item.definition
	var price := float(Prices.base(def)) * (1.0 + MARGIN)
	price *= maxf(1.0, want(mind, def))  # se gli serve, la cede cara
	price *= 1.0 + ATTACHMENT_MARKUP * Ownership.attachment(mind, def) * (0.0 if Ownership.kind(def) == Ownership.Kind.ANONYMOUS else 1.0)
	price *= regard_factor(mind, buyer) * greed(mind)
	return maxi(1, roundi(price))


## Quanto offre a `seller` per una cosa di tipo `def` (0 = non la vuole). Non più di
## quello che ha in tasca, se `cash_only` (per il baratto la tasca non conta).
static func bid(mind: NpcMind, def: ItemDefinition, seller: StringName, cash_only := true) -> int:
	if not Prices.tradable(def):
		return 0
	var w := want(mind, def)
	if w < NO_INTEREST:
		return 0
	var price := float(Prices.base(def)) * (1.0 - MARGIN) * w
	price *= (2.0 - regard_factor(mind, seller)) / greed(mind)
	var value := maxi(1, floori(price))
	if not cash_only:
		return value
	var cash := mind.agent.money if mind.agent != null else 0
	return mini(value, cash) if cash > 0 else 0
