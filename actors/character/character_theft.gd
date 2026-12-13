class_name CharacterTheft
extends RefCounted
## Le mosse di un Character che ruba dalle tasche di un NPC. Tolte da character.gd
## per tenerlo leggibile: il corpo le espone con steal_from() e caught_stealing().
## Le regole stanno in sim/perception/theft_rules.gd.

var _body: Character
## Gli euro presi con l'ultimo steal_money() (0 = niente).
var last_money: int = 0


func _init(body: Character) -> void:
	_body = body


## Prova a prendere `item` dalle tasche di `victim` (un NPC), di nascosto.
## Le regole sono in TheftRules (accovacciato, non visto, non "sa che sei in casa");
## se va bene l'oggetto passa con Inventory.transfer() (R6), se ti scopre il fatto
## diventa un ricordo suo e di chi ti sta vedendo (RumorBus.report()).
func steal_from(victim: Node, item: ItemInstance) -> TheftRules.Result:
	var mind: NpcMind = victim.get(&"mind") if victim != null else null
	if mind == null or mind.agent == null:
		return TheftRules.Result.NOT_THERE
	var result := TheftRules.attempt(mind, _body.character_id, _body.is_crouching, item, _body.game_hour(), WorldState.rng)
	if result == TheftRules.Result.OK:
		if not Inventory.transfer(item, mind.agent.inventory, _body.inventory, _body.character_id, _body.game_hour()):
			mind.stolen_items.erase(item.uid)
			return TheftRules.Result.NOT_THERE
		_body.picked_up.emit(item)
		if mind.is_knocked_out():
			_report_robbed_while_down(mind)
	elif result == TheftRules.Result.CAUGHT:
		_report_theft(victim, mind, item.item_id)
	return result


## Prova a prendere i soldi dalle tasche di `victim`, di nascosto (TheftRules). Se
## va bene passano tutti con Money.pay() (R6). Restituisce il risultato; gli euro
## presi sono in last_money.
func steal_money(victim: Node) -> TheftRules.Result:
	last_money = 0
	var mind: NpcMind = victim.get(&"mind") if victim != null else null
	if mind == null or mind.agent == null or _body.agent == null:
		return TheftRules.Result.NOT_THERE
	var amount := mind.agent.money
	var result := TheftRules.attempt_money(mind, _body.character_id, _body.is_crouching, _body.game_hour(), WorldState.rng)
	if result == TheftRules.Result.OK:
		if not Money.pay(mind.agent, _body.agent, amount):
			mind.stolen_items.erase(TheftRules.MONEY_KEY)
			return TheftRules.Result.NOT_THERE
		last_money = amount
		if mind.is_knocked_out():
			_report_robbed_while_down(mind)
	elif result == TheftRules.Result.CAUGHT:
		_report_theft(victim, mind, TheftRules.MONEY_ITEM)
	return result


## Ha appena preso `item` (da terra o da un contenitore): se è roba di un NPC, è un
## furto. Lo decide WorldState.report_item_taken() con le regole di HomeTheft.
func took(item: ItemInstance) -> void:
	var place := WorldState.place_at(_body.global_position, 6.0) if _body.is_inside_tree() else &""
	WorldState.report_item_taken(_body.character_id, item, place)


## Sorpreso con le mani nelle tasche di `victim` (anche senza aver preso niente).
func caught_stealing(victim: Node) -> void:
	var mind: NpcMind = victim.get(&"mind") if victim != null else null
	if mind == null:
		return
	TheftRules.caught(mind, _body.character_id)
	_report_theft(victim, mind, &"")


func _report_theft(victim: Node, mind: NpcMind, _item_id: StringName) -> void:
	var witnesses: Array[StringName] = [mind.npc_id]
	witnesses.append_array(TheftRules.bystanders(WorldState.minds.values(), mind, _body.character_id, GameClock.time.total_hours))
	var place: StringName = WorldState.npc_places.get(mind.npc_id, &"")
	var fact := RumorBus.make_fact(_body.character_id, &"stole_from", mind.npc_id, place, -60.0)
	# TODO(milestone 4): ricordare anche quale oggetto (Memory ha un solo "object").
	RumorBus.report(fact, witnesses)
	if victim.has_method("on_caught_stealing"):
		victim.on_caught_stealing(_body)


## Ha frugato nelle tasche di uno a terra: la vittima non se ne accorge, ma chi lo
## vede sì (come chi ti vede prendere roba d'altri, HomeTheft.seen_by_bystander()).
func _report_robbed_while_down(mind: NpcMind) -> void:
	var witnesses := TheftRules.bystanders(WorldState.minds.values(), mind, _body.character_id, GameClock.time.total_hours)
	if witnesses.is_empty():
		return
	for id in witnesses:
		HomeTheft.seen_by_bystander(WorldState.minds[id], _body.character_id, mind.npc_id)
	var place: StringName = WorldState.npc_places.get(mind.npc_id, &"")
	RumorBus.report(RumorBus.make_fact(_body.character_id, &"stole_from", mind.npc_id, place, -60.0), witnesses)
